param(
    [Parameter(Position = 0)]
    [string]$Command = "help",

    [Parameter(Position = 1)]
    [string]$Path = "",

    [string]$Jar = ".\tools\logisim-generic-2.7.1.jar"
)

$ErrorActionPreference = "Stop"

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

function Assert-LogisimJar {
    param([string]$JarPath)

    if (-not (Test-Path -LiteralPath $JarPath)) {
        throw "Missing Logisim JAR: $JarPath. Ask the user for an existing Logisim 2.7.1 JAR path, or ask permission to download the validation runtime with scripts\acquire-logisim-runtime.ps1. If the user has a preferred Git source, use scripts\acquire-logisim-from-git.ps1 instead."
    }

    if (-not (Test-JarMagic -Path $JarPath)) {
        $item = Get-Item -LiteralPath $JarPath
        throw "Invalid JAR: $JarPath ($($item.Length) bytes). Replace it with a real Logisim 2.7.1 JAR."
    }
}

function Get-LogisimClassPath {
    param([string]$JarPath)

    $parts = @($JarPath)
    if (Test-Path -LiteralPath ".\tools\deps-jars") {
        $depJars = Get-ChildItem -LiteralPath ".\tools\deps-jars" -Filter "*.jar" | Sort-Object Name
        foreach ($dep in $depJars) {
            $parts += $dep.FullName
        }
    }

    return ($parts -join [System.IO.Path]::PathSeparator)
}

function Invoke-Logisim {
    param(
        [string]$JarPath,
        [string]$CircuitPath
    )

    Assert-LogisimJar -JarPath $JarPath

    if (-not (Test-Path -LiteralPath $CircuitPath)) {
        throw "Missing circuit: $CircuitPath"
    }

    $classpath = Get-LogisimClassPath -JarPath $JarPath
    & java -cp $classpath com.cburch.logisim.Main $CircuitPath -tty table,halt,stats
    exit $LASTEXITCODE
}

switch ($Command) {
    "check" {
        Assert-LogisimJar -JarPath $Jar
        $classpath = Get-LogisimClassPath -JarPath $Jar
        & java -cp $classpath com.cburch.logisim.Main -version
        exit $LASTEXITCODE
    }

    "run" {
        if (-not $Path) {
            throw "Missing circuit path."
        }
        Invoke-Logisim -JarPath $Jar -CircuitPath $Path
    }

    "integrate" {
        if (-not $Path) {
            $Path = "new\integrated.circ"
        }
        & powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\generate-integrated-project.ps1" -OutFile $Path
        exit $LASTEXITCODE
    }

    default {
        Write-Host "Usage:"
        Write-Host "  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 check"
        Write-Host "  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 run path\to\circuit.circ"
        Write-Host "  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 integrate new\project.circ"
        Write-Host ""
        Write-Host "Options:"
        Write-Host "  -Jar tools\logisim-generic-2.7.1.jar"
    }
}
