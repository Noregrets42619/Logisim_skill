param(
    [string]$InputDir = "examples",
    [string]$OutFile = "new\integrated.circ",
    [string]$MainCircuit = ""
)

$ErrorActionPreference = "Stop"

$files = @(Get-ChildItem -LiteralPath $InputDir -Filter "*.circ" | Sort-Object Name)
if ($files.Count -eq 0) {
    throw "No .circ files found in $InputDir"
}

function Load-XmlDocument {
    param([string]$Path)

    $doc = New-Object System.Xml.XmlDocument
    $doc.PreserveWhitespace = $true
    $doc.Load((Resolve-Path -LiteralPath $Path))
    return $doc
}

function Get-CircuitNameForFile {
    param(
        [System.IO.FileInfo]$File,
        [System.Xml.XmlElement]$Circuit
    )

    $name = $Circuit.GetAttribute("name")
    if ($name -and $name -ne "main") {
        return $name
    }

    return ([System.IO.Path]::GetFileNameWithoutExtension($File.Name) -replace "[^A-Za-z0-9_]", "_")
}

function Set-CircuitName {
    param(
        [System.Xml.XmlElement]$Circuit,
        [string]$Name
    )

    $Circuit.SetAttribute("name", $Name)
    $label = $Circuit.SelectSingleNode("a[@name='circuit']")
    if ($label) {
        $label.SetAttribute("val", $Name)
    }
}

$base = Load-XmlDocument -Path $files[0].FullName
$project = $base.DocumentElement
$main = $project.SelectSingleNode("main")
if (-not $main) {
    $main = $base.CreateElement("main")
    $project.InsertBefore($main, $project.FirstChild) | Out-Null
}

foreach ($node in @($project.SelectNodes("circuit"))) {
    $project.RemoveChild($node) | Out-Null
}

$usedNames = New-Object "System.Collections.Generic.HashSet[string]"
$firstName = ""
foreach ($file in $files) {
    $doc = Load-XmlDocument -Path $file.FullName
    $circuit = $doc.DocumentElement.SelectSingleNode("circuit")
    if (-not $circuit) {
        throw "Missing circuit in $($file.FullName)"
    }

    $name = Get-CircuitNameForFile -File $file -Circuit $circuit
    $baseName = $name
    $suffix = 2
    while (-not $usedNames.Add($name)) {
        $name = "{0}_{1}" -f $baseName, $suffix
        $suffix += 1
    }

    if (-not $firstName) {
        $firstName = $name
    }

    Set-CircuitName -Circuit $circuit -Name $name
    $project.AppendChild($base.CreateWhitespace("`r`n  ")) | Out-Null
    $project.AppendChild($base.ImportNode($circuit, $true)) | Out-Null
}
$project.AppendChild($base.CreateWhitespace("`r`n")) | Out-Null

if ($MainCircuit -and $usedNames.Contains($MainCircuit)) {
    $main.SetAttribute("name", $MainCircuit)
}
else {
    $main.SetAttribute("name", $firstName)
}

$dir = Split-Path -Parent $OutFile
if ($dir -and -not (Test-Path -LiteralPath $dir)) {
    New-Item -ItemType Directory -Path $dir | Out-Null
}

$outFullPath = $OutFile
if (-not [System.IO.Path]::IsPathRooted($outFullPath)) {
    $outFullPath = Join-Path (Get-Location) $outFullPath
}

$settings = New-Object System.Xml.XmlWriterSettings
$settings.Indent = $true
$settings.Encoding = New-Object System.Text.UTF8Encoding($false)
$settings.NewLineChars = "`r`n"

$writer = [System.Xml.XmlWriter]::Create($outFullPath, $settings)
try {
    $base.Save($writer)
}
finally {
    $writer.Dispose()
}

Write-Host "Wrote $OutFile"
