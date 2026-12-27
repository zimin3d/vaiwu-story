param(
    [Parameter(Mandatory=$true)]
    [string]$TaskId,
    [string]$BaseBranch = "main"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$ParentDir = Split-Path $RepoRoot -Parent
$BranchName = "feat/$TaskId"
$WtPath = Join-Path $ParentDir "vaiwu-story-wt-$TaskId"

Push-Location $RepoRoot
try {
    Write-Host "=== Создание изолированного worktree для $TaskId ===" -ForegroundColor Cyan
    git fetch origin
    if (Test-Path $WtPath) {
        Write-Error "Папка worktree уже существует: $WtPath"
        exit 1
    }
    git worktree add -b $BranchName $WtPath $BaseBranch
    Write-Host "[OK] Готово! Рабочая папка: $WtPath (ветка $BranchName)" -ForegroundColor Green
    Write-Host "Дальше запустите OpenCode в папке: $WtPath" -ForegroundColor Yellow
}
finally {
    Pop-Location
}
