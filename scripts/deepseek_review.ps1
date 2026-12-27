param(
    [string]$BaseBranch = "main",
    [string]$TargetRef = "HEAD",
    [string]$TaskId = "",
    [switch]$Commit,
    [string]$Model = "deepseek-reasoner",
    [int]$MaxChars = 65000,
    [string]$OutFile = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
Push-Location $RepoRoot

try {
    $ApiKey = $env:DEEPSEEK_API_KEY
    if (-not $ApiKey -and (Test-Path ".env")) {
        foreach ($line in Get-Content ".env" -Encoding UTF8) {
            if ($line -match '^\s*DEEPSEEK_API_KEY\s*=\s*(.+?)\s*$') {
                $ApiKey = $Matches[1].Trim('"', "'")
                break
            }
        }
    }
    if (-not $ApiKey) {
        Write-Error "Не задан DEEPSEEK_API_KEY! Задайте переменную окружения или добавьте DEEPSEEK_API_KEY=sk-... в .env"
        exit 1
    }

    # Проверка существования git-ссылок
    git rev-parse --verify "$TargetRef" *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Ссылка TargetRef '$TargetRef' не найдена в git."
        exit 1
    }

    $DiffText = ""
    $DiffStat = ""
    if ($Commit) {
        $DiffText = (git show "$TargetRef" --stat --patch -- . ":(exclude)assets/*" | Out-String)
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Не удалось получить git show для '$TargetRef' (код $LASTEXITCODE)."
            exit 1
        }
    }
    else {
        git rev-parse --verify "$BaseBranch" *> $null
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Базовая ветка '$BaseBranch' не найдена в git."
            exit 1
        }
        # Используем 3-точечный diff от merge-base, чтобы не захватывать чужие коммиты из main
        $DiffStat = (git diff "$BaseBranch...$TargetRef" --stat -- . ":(exclude)assets/*" | Out-String)
        $DiffText = (git diff "$BaseBranch...$TargetRef" -- . ":(exclude)assets/*" | Out-String)
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Ошибка выполнения git diff $BaseBranch...$TargetRef (код $LASTEXITCODE)."
            exit 1
        }
    }

    if ([string]::IsNullOrWhiteSpace($DiffText)) {
        Write-Error "Diff пуст для '$BaseBranch...$TargetRef'. Укажите ветку с изменениями или флаг -Commit для ревью одного коммита."
        exit 1
    }

    if ($DiffText.Length -gt $MaxChars) {
        Write-Host $DiffStat -ForegroundColor Yellow
        Write-Error "Diff слишком большой ($($DiffText.Length) символов > лимит $MaxChars). Разбейте PR на меньшие части или явно увеличьте -MaxChars (частичное ревью запрещено)."
        exit 1
    }

    $AgentsRules = if (Test-Path "AGENTS.md") { Get-Content "AGENTS.md" -Raw -Encoding UTF8 } else { "" }

    # Извлечь реальное описание задачи и DoD из TASKS.md, если передан -TaskId
    $TaskSection = ""
    if ($TaskId) {
        if (-not (Test-Path "TASKS.md")) {
            Write-Error "Файл TASKS.md не найден, невозможно проверить DoD задачи $TaskId."
            exit 1
        }
        $TasksLines = Get-Content "TASKS.md" -Encoding UTF8
        $EscId = [regex]::Escape($TaskId)
        $MatchedLines = New-Object System.Collections.Generic.List[string]
        $Capturing = $false
        foreach ($ln in $TasksLines) {
            if ($ln -match "^\s*\|.*$EscId\b" -or $ln -match "^\s*[-*#].*\b$EscId\b") {
                $Capturing = $true
                $MatchedLines.Add($ln)
                if ($ln -match "^\s*\|") { $Capturing = $false }
                continue
            }
            if ($Capturing) {
                if ($ln -match "^\s*(#{1,4}\s|\|\s*T-\d+|[-*]\s+\*\*T-\d+)") {
                    $Capturing = $false
                }
                else {
                    $MatchedLines.Add($ln)
                }
            }
        }
        if ($MatchedLines.Count -eq 0) {
            Write-Error "Задача '$TaskId' не найдена в TASKS.md."
            exit 1
        }
        $TaskSection = ($MatchedLines -join "`r`n")
    }

    $SystemPrompt = @"
Ты — независимый старший код-ревьюер (DeepSeek Harness) проекта Vaiwu Story (Godot 4.3, GDScript, Android).
Проверь предоставленный git diff против правил AGENTS.md и критериев готовности (DoD) задачи из TASKS.md (если указана).
Ищи ТОЛЬКО реальные проблемы:
1. Логические баги, краши, софтлоки, гонки и утечки узлов.
2. Крайние случаи (null, пустые массивы/словари, деление на 0, выход за границы).
3. Проблемы UI/верстки на Android (16:9 и 16:10), просадки FPS и баги типизации GDScript 4.3.
4. Нарушения безопасности, правил AGENTS.md или невыполненный DoD задачи.
СТРОГИЙ ФОРМАТ ОТВЕТА:
- Первая строка ответа ОБЯЗАНА быть строго одним словом: APPROVE или REQUEST_CHANGES.
- Со второй строки — короткий список замечаний в формате: file:line — проблема — как исправить.
Не переписывай код целиком и не предлагай косметику без пользы.
"@

    $UserPrompt = @"
=== ЗАДАЧА И DoD ($TaskId) ===
$TaskSection

=== AGENTS.md ===
$AgentsRules

=== GIT DIFF ===
$DiffText
"@

    $BodyObj = @{
        model = $Model
        messages = @(
            @{ role = "system"; content = $SystemPrompt },
            @{ role = "user";   content = $UserPrompt }
        )
        temperature = 0.2
    }
    $BodyJson = $BodyObj | ConvertTo-Json -Depth 6 -Compress

    Write-Host "=== Отправка diff ($($DiffText.Length) символов) в DeepSeek ($Model)... ===" -ForegroundColor Cyan
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $Resp = Invoke-RestMethod -Uri "https://api.deepseek.com/chat/completions" `
        -Method Post `
        -Headers @{ "Authorization" = "Bearer $ApiKey"; "Content-Type" = "application/json; charset=utf-8" } `
        -Body ([System.Text.Encoding]::UTF8.GetBytes($BodyJson)) `
        -TimeoutSec 180

    if ($null -eq $Resp -or $null -eq $Resp.choices -or $Resp.choices.Count -eq 0) {
        Write-Error "Пустой или некорректный ответ DeepSeek API."
        exit 3
    }
    $ReviewText = [string]$Resp.choices[0].message.content
    if ([string]::IsNullOrWhiteSpace($ReviewText)) {
        Write-Error "Модель вернула пустой текст ревью."
        exit 3
    }

    if (-not $OutFile) {
        New-Item -ItemType Directory -Force -Path "reviews" | Out-Null
        $Stamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $Tag = if ($TaskId) { $TaskId } else { "diff" }
        $OutFile = "reviews\review_${Tag}_${Stamp}.md"
    }
    $Header = "# DeepSeek Harness Review ($Model)`r`n- Base: $BaseBranch -> Target: $TargetRef`r`n- Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`n`r`n"
    [System.IO.File]::WriteAllText((Join-Path $RepoRoot $OutFile), $Header + $ReviewText, (New-Object System.Text.UTF8Encoding $true))

    Write-Host "`n================ РЕВЬЮ DEEPSEEK ================" -ForegroundColor Green
    Write-Host $ReviewText
    Write-Host "================================================" -ForegroundColor Green
    Write-Host "[OK] Отчёт сохранён: $OutFile" -ForegroundColor Cyan

    # Строгий fail-closed разбор первой непустой строки вердикта
    $FirstLine = ($ReviewText -split "\r?\n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -First 1)
    if ($FirstLine -match '^\s*\*{0,2}(APPROVE|REQUEST_CHANGES)\*{0,2}\b') {
        $Verdict = $Matches[1].ToUpperInvariant()
        if ($Verdict -eq "APPROVE") {
            exit 0
        }
        exit 2
    }
    Write-Error "Не удалось распознать вердикт (APPROVE / REQUEST_CHANGES) в первой строке ответа: '$FirstLine'"
    exit 3
}
finally {
    Pop-Location
}
