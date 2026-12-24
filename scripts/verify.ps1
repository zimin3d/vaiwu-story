#Requires -Version 5.1
param(
    [switch]$CheckCI,
    [switch]$SkipExport
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host '=== [1/3] Статический анализ, ассеты и кодировки (check_project.py) ===' -ForegroundColor Cyan
$py = Get-Command python -ErrorAction SilentlyContinue
if (-not $py) { $py = Get-Command python3 -ErrorAction SilentlyContinue }
if (-not $py) {
    Write-Error 'Python не найден в PATH. Установите Python 3 для запуска Quality Gate.'
    exit 1
}
& $py.Source (Join-Path $Root 'scripts\check_project.py')
if ($LASTEXITCODE -ne 0) {
    Write-Error 'Статическая проверка провалена.'
    exit $LASTEXITCODE
}

Write-Host '=== [2/3] Проверка и тесты Godot 4.3 ===' -ForegroundColor Cyan
$godotBin = $env:GODOT_BIN
if (-not $godotBin) {
    $g = Get-Command godot -ErrorAction SilentlyContinue
    if (-not $g) { $g = Get-Command godot4 -ErrorAction SilentlyContinue }
    if ($g) { $godotBin = $g.Source }
}

if ($godotBin) {
    Write-Host "Найден Godot: $godotBin"
    & $godotBin --headless --import --quit
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    & $godotBin --headless --check-only --script 'res://scripts/game_state.gd'
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    & $godotBin --headless --check-only --script 'res://scripts/character_api_client.gd'
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    & $godotBin --headless --script 'res://tests/run_tests.gd'
    if ($LASTEXITCODE -ne 0) {
        Write-Error 'Headless-тесты Godot провалены!'
        exit $LASTEXITCODE
    }

    if (-not $SkipExport) {
        New-Item -ItemType Directory -Force -Path (Join-Path $Root 'build') | Out-Null
        & $godotBin --headless --export-debug 'Android' 'build/vaiwu-story.apk'
        if ($LASTEXITCODE -ne 0) {
            Write-Error 'Экспорт Android APK провален!'
            exit $LASTEXITCODE
        }
    }
    Write-Host '[OK] Локальные проверки и тесты Godot прошли.' -ForegroundColor Green
} else {
    Write-Host '[INFO] Локальный Godot CLI не установлен — тесты и экспорт APK выполняются в GitHub Actions CI.' -ForegroundColor Yellow
}

Write-Host '=== [3/3] Проверка статуса GitHub Actions CI ===' -ForegroundColor Cyan
if ($CheckCI) {
    $gh = Get-Command gh -ErrorAction SilentlyContinue
    if (-not $gh) {
        Write-Error 'GitHub CLI (gh) не найден для -CheckCI.'
        exit 1
    }
    $branch = (git rev-parse --abbrev-ref HEAD).Trim()
    $runId = (gh run list --repo zimin3d/vaiwu-story --branch $branch --workflow 'Build Vaiwu Story APK' --limit 1 --json databaseId -q '.[0].databaseId')
    if (-not $runId) {
        Write-Error "Не найден запуск CI для ветки $branch. Сначала сделайте git push."
        exit 1
    }
    Write-Host "Ожидание CI run #$runId (ветка $branch)..."
    gh run watch $runId --repo zimin3d/vaiwu-story --exit-status
    if ($LASTEXITCODE -ne 0) {
        Write-Error "CI run #$runId провалился!"
        exit $LASTEXITCODE
    }
    Write-Host "[OK] CI run #$runId (Godot tests + APK build) прошёл на 100%." -ForegroundColor Green
} else {
    Write-Host '[INFO] Для проверки удалённого CI запустите: powershell -ExecutionPolicy Bypass -File scripts/verify.ps1 -CheckCI' -ForegroundColor DarkGray
}

Write-Host '=== QUALITY GATE PASSED ===' -ForegroundColor Green
exit 0
