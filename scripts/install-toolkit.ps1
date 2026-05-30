param(
    [string]$Destination = (Get-Location).Path,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$skillRoot = Split-Path -Parent $PSScriptRoot
$toolkitRoot = Join-Path $skillRoot "assets\toolkit"
if (-not (Test-Path -LiteralPath $toolkitRoot)) {
    throw "Missing bundled toolkit: $toolkitRoot"
}

$destRoot = [System.IO.Path]::GetFullPath($Destination)
if (-not (Test-Path -LiteralPath $destRoot)) {
    New-Item -ItemType Directory -Path $destRoot | Out-Null
}

$copied = 0
$skipped = 0
foreach ($item in Get-ChildItem -LiteralPath $toolkitRoot -Recurse -File) {
    $relative = $item.FullName.Substring($toolkitRoot.Length).TrimStart('\', '/')
    $target = Join-Path $destRoot $relative
    $targetDir = Split-Path -Parent $target
    if (-not (Test-Path -LiteralPath $targetDir)) {
        New-Item -ItemType Directory -Path $targetDir | Out-Null
    }

    if ((Test-Path -LiteralPath $target) -and -not $Force) {
        Write-Host "Skipped existing $relative"
        $skipped += 1
        continue
    }

    Copy-Item -LiteralPath $item.FullName -Destination $target -Force:$Force
    Write-Host "Copied $relative"
    $copied += 1
}

Write-Host "Toolkit install complete. Copied=$copied Skipped=$skipped Destination=$destRoot"
