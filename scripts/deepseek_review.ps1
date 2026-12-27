param(
    [string]$BaseBranch = "main",
    [string]$TargetRef = "HEAD",
    [string]$TaskId = "",
    [string]$Model = "deepseek-reasoner",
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

    $DiffText = (git diff "$BaseBranch..$TargetRef" -- . ":(exclude)assets/*" | Out-String)
    if ([string]::IsNullOrWhiteSpace($DiffText)) {
        Write-Host "[INFO] Diff $BaseBranch..$TargetRef пуст — берём последний коммит ($TargetRef)." -ForegroundColor Yellow
        $DiffText = (git show $TargetRef --stat --patch -- . ":(exclude)assets/*" | Out-String)
    }
    if ($DiffText.Length -gt 65000) {
        $DiffText = $DiffText.Substring(0, 65000) + "`n... [DIFF TRUNCATED AT 65KB]"
    }

    $AgentsRules = if (Test-Path "AGENTS.md") { Get-Content "AGENTS.md" -Raw -Encoding UTF8 } else { "" }
    $TaskHint = if ($TaskId) { "Проверяемая задача из TASKS.md: $TaskId." } else { "" }

    $SystemPrompt = @"
Ты — независимый старший код-ревьюер (DeepSeek Harness) проекта Vaiwu Story (Godot 4.3, GDScript, Android).
Твоя задача: проверить предоставленный git diff против правил проекта (AGENTS.md).
Ищи ТОЛЬКО реальные проблемы:
1. Логические баги, краши, софтлоки, гонки и утечки узлов.
2. Крайние случаи (null, пустые массивы/словари, деление на 0, выход за границы).
3. Проблемы UI/верстки на Android (16:9 и 16:10), просадки FPS и баги типизации GDScript 4.3.
4. Нарушения безопасности или правил AGENTS.md.
Формат ответа (на русском, кратко и по делу):
- Сначала вердикт: **APPROVE** или **REQUEST_CHANGES**.
- Затем список замечаний в формате: file:line — проблема — как исправить.
Не переписывай код целиком и не предлагай косметику без пользы.
"@

    $UserPrompt = @"
$TaskHint

=== AGENTS.md ===
$AgentsRules

=== GIT DIFF ($BaseBranch..$TargetRef) ===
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

    $ReviewText = $Resp.choices[0].message.content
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

    if ($ReviewText -match "REQUEST_CHANGES") {
        exit 2
    }
    exit 0
}
finally {
    Pop-Location
}
