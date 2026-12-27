param(
    [Parameter(Mandatory=$true)]
    [string]$TaskId,
    [string]$BaseBranch = "main",
    [switch]$Offline
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$ParentDir = Split-Path $RepoRoot -Parent
$BranchName = "feat/$TaskId"
$WtPath = Join-Path $ParentDir "vaiwu-story-wt-$TaskId"

Push-Location $RepoRoot
try {
    Write-Host "=== Создание изолированного worktree для $TaskId ===" -ForegroundColor Cyan
    if (Test-Path $WtPath) {
        Write-Error "Папка worktree уже существует: $WtPath"
        exit 1
    }

    $StartRef = $BaseBranch
    if (-not $Offline) {
        git fetch origin
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Не удалось выполнить git fetch origin (код $LASTEXITCODE). Для локального режима укажите -Offline."
            exit 1
        }
        git rev-parse --verify "origin/$BaseBranch" *> $null
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Удалённая ветка origin/$BaseBranch не найдена."
            exit 1
        }
        $StartRef = "origin/$BaseBranch"
    }
    else {
        git rev-parse --verify "$BaseBranch" *> $null
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Локальная ветка $BaseBranch не найдена."
            exit 1
        }
    }

    git worktree add -b $BranchName $WtPath $StartRef
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Не удалось создать worktree $WtPath от $StartRef (код $LASTEXITCODE)."
        exit 1
    }

    Write-Host "[OK] Готово! Рабочая папка: $WtPath (ветка $BranchName от $StartRef)" -ForegroundColor Green
    Write-Host "Дальше запустите OpenCode в папке: $WtPath" -ForegroundColor Yellow
}
finally {
    Pop-Location
}
