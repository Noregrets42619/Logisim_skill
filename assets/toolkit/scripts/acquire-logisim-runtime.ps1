param(
    [string]$OutFile = "tools\logisim-generic-2.7.1.jar",
    [ValidateSet("All", "Debian", "SourceForge")]
    [string]$Source = "All",
    [string]$ExpectedSha256 = "",
    [switch]$AcceptDownload
)

$ErrorActionPreference = "Stop"

if (-not $AcceptDownload) {
    throw "Refusing to download Logisim automatically. Re-run only after user consent with -AcceptDownload."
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

function Assert-ExpectedHash {
    param([string]$Path)

    if (-not $ExpectedSha256) {
        return
    }

    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $ExpectedSha256.ToLowerInvariant()) {
        throw "SHA256 mismatch. Expected $ExpectedSha256 but got $actual"
    }
}

function Invoke-Download {
    param(
        [string]$Url,
        [string]$Target
    )

    Write-Host "Trying: $Url"

    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
        & curl.exe -L -A "Mozilla/5.0" -o $Target $Url
        if ($LASTEXITCODE -ne 0) {
            throw "curl failed with exit code $LASTEXITCODE"
        }
    }
    else {
        Invoke-WebRequest -Uri $Url -OutFile $Target -MaximumRedirection 10 -Headers @{
            "User-Agent" = "Mozilla/5.0"
        }
    }
}

function Expand-DebianPackage {
    param(
        [string]$DebFile,
        [string]$TargetJar
    )

    $workDir = Join-Path (Split-Path -Parent $DebFile) "deb-download-extract"
    $arDir = Join-Path $workDir "ar"
    $rootDir = Join-Path $workDir "root"

    New-Item -ItemType Directory -Force -Path $arDir, $rootDir | Out-Null
    tar -xf $DebFile -C $arDir
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to unpack Debian package ar archive"
    }

    $dataTar = Join-Path $arDir "data.tar.xz"
    if (-not (Test-Path -LiteralPath $dataTar)) {
        throw "Debian package does not contain data.tar.xz"
    }

    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        tar -xf $dataTar -C $rootDir 2>$null
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    $jar = Join-Path $rootDir "usr\share\logisim\logisim.jar"
    if (-not (Test-Path -LiteralPath $jar)) {
        throw "Could not find usr/share/logisim/logisim.jar in Debian package"
    }

    Copy-Item -LiteralPath $jar -Destination $TargetJar -Force
}

function Extract-JarsFromDebianPackage {
    param(
        [string]$DebFile,
        [string]$JarDir
    )

    $base = [System.IO.Path]::GetFileNameWithoutExtension($DebFile)
    $workDir = Join-Path (Split-Path -Parent $DebFile) ("extract-" + $base)
    $arDir = Join-Path $workDir "ar"
    $rootDir = Join-Path $workDir "root"

    New-Item -ItemType Directory -Force -Path $arDir, $rootDir, $JarDir | Out-Null
    tar -xf $DebFile -C $arDir
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to unpack $DebFile"
    }

    $dataTar = Join-Path $arDir "data.tar.xz"
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        tar -xf $dataTar -C $rootDir 2>$null
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    Get-ChildItem -Recurse $rootDir -Filter "*.jar" | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $JarDir $_.Name) -Force
    }
}

function Install-DebianRuntimeDeps {
    param([string]$BaseDir)

    $depsDir = Join-Path $BaseDir "deps"
    $jarsDir = Join-Path $BaseDir "deps-jars"
    New-Item -ItemType Directory -Force -Path $depsDir, $jarsDir | Out-Null

    $deps = @(
        @{
            Name = "libfontchooser-java.deb"
            Url = "https://ftp.debian.org/debian/pool/main/f/fontchooser/libfontchooser-java_1.0.0-3_all.deb"
        },
        @{
            Name = "libcolorpicker-java.deb"
            Url = "https://ftp.debian.org/debian/pool/main/c/colorpicker/libcolorpicker-java_1.0.0-3_all.deb"
        },
        @{
            Name = "javahelp2.deb"
            Url = "https://ftp.debian.org/debian/pool/main/j/javahelp2/javahelp2_2.0.05.ds1-10_all.deb"
        }
    )

    foreach ($dep in $deps) {
        $debPath = Join-Path $depsDir $dep.Name
        Invoke-Download -Url $dep.Url -Target $debPath
        Extract-JarsFromDebianPackage -DebFile $debPath -JarDir $jarsDir
    }

    $jarCount = @(Get-ChildItem -LiteralPath $jarsDir -Filter "*.jar").Count
    if ($jarCount -eq 0) {
        throw "No runtime dependency JARs were extracted"
    }

    Write-Host "Installed $jarCount runtime dependency JARs in $jarsDir"
}

$targetDir = Split-Path -Parent $OutFile
if ($targetDir -and -not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir | Out-Null
}

$lastError = $null

if ($Source -eq "All" -or $Source -eq "Debian") {
    try {
        $debUrl = "https://ftp.debian.org/debian/pool/main/l/logisim/logisim_2.7.1~dfsg-4_all.deb"
        $debFile = Join-Path $targetDir "logisim_2.7.1-dfsg-4_all.deb"
        Invoke-Download -Url $debUrl -Target $debFile
        Expand-DebianPackage -DebFile $debFile -TargetJar $OutFile
        if (Test-JarMagic -Path $OutFile) {
            Assert-ExpectedHash -Path $OutFile
            Install-DebianRuntimeDeps -BaseDir $targetDir
            $item = Get-Item -LiteralPath $OutFile
            Write-Host "Extracted valid Logisim JAR from Debian package: $($item.FullName) ($($item.Length) bytes)"
            exit 0
        }
    }
    catch {
        $lastError = $_
        Write-Warning "Debian package route failed: $($_.Exception.Message)"
        if ($Source -eq "Debian") {
            throw
        }
    }
}

if ($Source -eq "All" -or $Source -eq "SourceForge") {
    $urls = @(
        "https://sourceforge.net/projects/circuit/files/2.7.x/2.7.1/logisim-generic-2.7.1.jar/download",
        "https://downloads.sourceforge.net/project/circuit/2.7.x/2.7.1/logisim-generic-2.7.1.jar",
        "https://cfhcable.dl.sourceforge.net/project/circuit/2.7.x/2.7.1/logisim-generic-2.7.1.jar",
        "https://phoenixnap.dl.sourceforge.net/project/circuit/2.7.x/2.7.1/logisim-generic-2.7.1.jar",
        "https://netix.dl.sourceforge.net/project/circuit/2.7.x/2.7.1/logisim-generic-2.7.1.jar"
    )

    foreach ($url in $urls) {
        try {
            Invoke-Download -Url $url -Target $OutFile
            if (Test-JarMagic -Path $OutFile) {
                Assert-ExpectedHash -Path $OutFile
                $item = Get-Item -LiteralPath $OutFile
                Write-Host "Downloaded valid Logisim JAR: $($item.FullName) ($($item.Length) bytes)"
                exit 0
            }

            $length = 0
            if (Test-Path -LiteralPath $OutFile) {
                $length = (Get-Item -LiteralPath $OutFile).Length
            }
            Write-Warning "Downloaded file is not a JAR. Length: $length bytes"
        }
        catch {
            $lastError = $_
            Write-Warning $_.Exception.Message
        }
    }
}

throw "Failed to acquire a valid Logisim 2.7.1 JAR. Last error: $lastError"
