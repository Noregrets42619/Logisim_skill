param(
    [Parameter(Mandatory = $true)]
    [string]$RepoUrl,

    [string]$Branch = "",

    [string]$JarPathInRepo = "tools/logisim-generic-2.7.1.jar",

    [string]$OutFile = "tools/logisim-generic-2.7.1.jar",

    [string]$ExpectedSha256 = "",

    [switch]$AcceptDownload
)

$ErrorActionPreference = "Stop"

if (-not $AcceptDownload) {
    throw "Refusing to fetch Logisim automatically. Re-run only after user consent with -AcceptDownload and a user-specified -RepoUrl."
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "git is not available on PATH. Ask the user to install git or provide the Logisim JAR manually."
}

function Test-JarMagic {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        return $false
    }

    $stream = [System.IO.File]::OpenRead((Resolve-Path -LiteralPath $Path))
    try {
        if ($stream.Length -lt 4) {
            return $false
        }

        $bytes = New-Object byte[] 4
        [void]$stream.Read($bytes, 0, 4)
        return ($bytes[0] -eq 0x50 -and $bytes[1] -eq 0x4B)
    }
    finally {
        $stream.Dispose()
    }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("logisim-fetch-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot | Out-Null

try {
    $cloneArgs = @("clone", "--depth", "1")
    if ($Branch) {
        $cloneArgs += @("--branch", $Branch)
    }
    $cloneArgs += @($RepoUrl, $tempRoot)

    & git @cloneArgs
    if ($LASTEXITCODE -ne 0) {
        throw "git clone failed for $RepoUrl"
    }

    $sourceJar = Join-Path $tempRoot $JarPathInRepo
    if (-not (Test-Path -LiteralPath $sourceJar)) {
        throw "JAR not found in repository at $JarPathInRepo"
    }

    if (-not (Test-JarMagic -Path $sourceJar)) {
        throw "Fetched file is not a valid JAR/ZIP: $JarPathInRepo"
    }

    if ($ExpectedSha256) {
        $actual = (Get-FileHash -LiteralPath $sourceJar -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -ne $ExpectedSha256.ToLowerInvariant()) {
            throw "SHA256 mismatch. Expected $ExpectedSha256 but got $actual"
        }
    }

    $outDir = Split-Path -Parent $OutFile
    if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
        New-Item -ItemType Directory -Path $outDir | Out-Null
    }

    Copy-Item -LiteralPath $sourceJar -Destination $OutFile -Force
    Write-Host "Fetched Logisim JAR to $OutFile"
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
