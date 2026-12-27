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
    Write-Host "=== Проверка Quality Gate перед мёржем $BranchName ===" -ForegroundColor Cyan
    if (Test-Path $WtPath) {
        powershell -ExecutionPolicy Bypass -File (Join-Path $WtPath "scripts\verify.ps1")
        if ($LASTEXITCODE -ne 0) {
            Write-Error "verify.ps1 не пройден в $WtPath! Мёрж отменён."
            exit 1
        }
    }

    git checkout main
    git merge --no-ff $BranchName -m "Merge ${BranchName}: $Summary"

    if (Test-Path $WtPath) {
        git worktree remove $WtPath
    }
    git branch -d $BranchName
    Write-Host "[OK] Ветка $BranchName влита в main и worktree удалён." -ForegroundColor Green
    Write-Host "Теперь проверьте verify.ps1 и сделайте: git push origin main" -ForegroundColor Yellow
}
finally {
    Pop-Location
}
