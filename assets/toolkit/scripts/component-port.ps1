param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Component,

    [Parameter(Mandatory = $true, Position = 1)]
    [int]$X,

    [Parameter(Mandatory = $true, Position = 2)]
    [int]$Y,

    [string]$DataFile = "data\logisim27-components.json"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $DataFile)) {
    throw "Missing component data file: $DataFile"
}

$db = Get-Content -LiteralPath $DataFile -Raw | ConvertFrom-Json
$entry = $db.components.$Component
if (-not $entry) {
    throw "Unknown component: $Component"
}

Write-Host "$Component loc=($X,$Y), anchor=$($entry.locAnchor)"

$entry.ports.PSObject.Properties | ForEach-Object {
    $name = $_.Name
    $port = $_.Value
    $px = $X + [int]$port.dx
    $py = $Y + [int]$port.dy
    "{0,-6} ({1,4},{2,4})  {3}" -f $name, $px, $py, $port.type
}
