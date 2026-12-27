param(
    [Parameter(Mandatory=$true)]
    [string]$TaskId,
    [string]$Summary = "completed task"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$ParentDir = Split-Path $RepoRoot -Parent
$BranchName = "feat/$TaskId"
$WtPath = Join-Path $ParentDir "vaiwu-story-wt-$TaskId"

Push-Location $RepoRoot
try {
    Write-Host "=== Проверка ветки и worktree для $BranchName ===" -ForegroundColor Cyan
    git rev-parse --verify "$BranchName" *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Ветка $BranchName не найдена. Мёрж отменён."
        exit 1
    }
    if (-not (Test-Path $WtPath)) {
        Write-Error "Worktree $WtPath не найден! Обязательный Quality Gate нельзя пропускать — создайте worktree или проверьте путь."
        exit 1
    }

    Write-Host "=== Запуск Quality Gate в $WtPath ===" -ForegroundColor Cyan
    powershell -ExecutionPolicy Bypass -File (Join-Path $WtPath "scripts\verify.ps1")
    if ($LASTEXITCODE -ne 0) {
        Write-Error "verify.ps1 не пройден в $WtPath (код $LASTEXITCODE)! Мёрж отменён."
        exit 1
    }

    git checkout main
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Не удалось переключиться на main (код $LASTEXITCODE)."
        exit 1
    }

    git merge --no-ff $BranchName -m "Merge ${BranchName}: $Summary"
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Конфликт или ошибка при мёрже $BranchName в main (код $LASTEXITCODE). Разрешите конфликт или выполните 'git merge --abort'. Worktree и ветка сохранены."
        exit 1
    }

    Write-Host "=== Повторная проверка Quality Gate на итоговом main ===" -ForegroundColor Cyan
    powershell -ExecutionPolicy Bypass -File (Join-Path $RepoRoot "scripts\verify.ps1")
    if ($LASTEXITCODE -ne 0) {
        Write-Error "verify.ps1 не пройден на итоговом main (код $LASTEXITCODE)! Исправьте до push."
        exit 1
    }

    git worktree remove $WtPath
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Ветка влита, но не удалось удалить worktree $WtPath (код $LASTEXITCODE)."
        exit 1
    }

    git branch -d $BranchName
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Ветка влита, но не удалось удалить локальную ветку $BranchName (код $LASTEXITCODE)."
        exit 1
    }

    Write-Host "[OK] Ветка $BranchName проверена, влита в main и worktree удалён." -ForegroundColor Green
    Write-Host "Не забудьте обновить статус задачи $TaskId на DONE в TASKS.md и выполнить: git push origin main" -ForegroundColor Yellow
}
finally {
    Pop-Location
}
