param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [string]$MainCircuit = "main",

    # Format: Label:Width:Direction, for example A:8:input or RESULT:8:output.
    [string[]]$RequiredPins = @(),

    # Library ids to forbid, for example 3 for Arithmetic.
    [string[]]$ForbiddenLibs = @(),

    # Component names to forbid, for example Adder or Subtractor.
    [string[]]$ForbiddenNames = @(),

    [int]$MaxMainComponents = 0,
    [switch]$NoDuplicateLocations,
    [switch]$NoFinalHalt
)

$ErrorActionPreference = "Stop"
$errors = New-Object System.Collections.Generic.List[string]

function Expand-List {
    param([string[]]$Values)

    $expanded = New-Object System.Collections.Generic.List[string]
    foreach ($value in $Values) {
        foreach ($part in ([string]$value -split ",")) {
            $clean = $part.Trim().Trim('"').Trim("'")
            if (-not [string]::IsNullOrWhiteSpace($clean)) {
                $expanded.Add($clean)
            }
        }
    }
    return @($expanded)
}

function Get-XmlAttr {
    param(
        [System.Xml.XmlNode]$Node,
        [string]$Name,
        [string]$Default = $null
    )

    if ($null -ne $Node.Attributes -and $null -ne $Node.Attributes[$Name]) {
        return [string]$Node.Attributes[$Name].Value
    }
    return $Default
}

function Get-DirectElements {
    param(
        [System.Xml.XmlNode]$Node,
        [string]$ElementName
    )

    return @($Node.ChildNodes | Where-Object {
        $_.NodeType -eq [System.Xml.XmlNodeType]::Element -and $_.LocalName -eq $ElementName
    })
}

function Get-Setting {
    param(
        [System.Xml.XmlNode]$Comp,
        [string]$Name,
        [string]$Default = $null
    )

    foreach ($child in (Get-DirectElements $Comp "a")) {
        if ((Get-XmlAttr $child "name") -eq $Name) {
            return (Get-XmlAttr $child "val" $Default)
        }
    }
    return $Default
}

function Get-CircuitByName {
    param(
        [System.Xml.XmlNode]$Project,
        [string]$Name
    )

    foreach ($circuit in (Get-DirectElements $Project "circuit")) {
        if ((Get-XmlAttr $circuit "name") -eq $Name) {
            return $circuit
        }
    }
    return $null
}

$RequiredPins = @(Expand-List $RequiredPins)
$ForbiddenLibs = @(Expand-List $ForbiddenLibs)
$ForbiddenNames = @(Expand-List $ForbiddenNames)

try {
    $fullPath = (Resolve-Path -LiteralPath $Path).Path
} catch {
    throw "Circuit file not found: $Path"
}

$doc = New-Object System.Xml.XmlDocument
$doc.PreserveWhitespace = $true
$doc.Load($fullPath)
$project = $doc.DocumentElement

if ($null -eq $project -or $project.LocalName -ne "project") {
    $errors.Add("Root element is not <project>.")
} elseif ((Get-XmlAttr $project "source") -ne "2.7.1") {
    $errors.Add("Expected Logisim source 2.7.1, found '$((Get-XmlAttr $project "source"))'.")
}

$main = Get-CircuitByName $project $MainCircuit
if ($null -eq $main) {
    $errors.Add("Missing main circuit '$MainCircuit'.")
}

foreach ($libId in $ForbiddenLibs) {
    foreach ($lib in (Get-DirectElements $project "lib")) {
        if ((Get-XmlAttr $lib "name") -eq $libId) {
            $errors.Add("Forbidden library id '$libId' appears in project header.")
        }
        if ($libId -eq "3" -and (Get-XmlAttr $lib "desc") -eq "#Arithmetic") {
            $errors.Add("Forbidden Arithmetic library desc appears in project header.")
        }
    }

    foreach ($circuit in (Get-DirectElements $project "circuit")) {
        foreach ($comp in (Get-DirectElements $circuit "comp")) {
            if ((Get-XmlAttr $comp "lib") -eq $libId) {
                $errors.Add("Forbidden library id '$libId' used by component '$((Get-XmlAttr $comp "name"))' in circuit '$((Get-XmlAttr $circuit "name"))' at $((Get-XmlAttr $comp "loc")).")
            }
        }
    }
}

foreach ($forbiddenName in $ForbiddenNames) {
    foreach ($circuit in (Get-DirectElements $project "circuit")) {
        foreach ($comp in (Get-DirectElements $circuit "comp")) {
            if ((Get-XmlAttr $comp "name") -eq $forbiddenName) {
                $errors.Add("Forbidden component '$forbiddenName' in circuit '$((Get-XmlAttr $circuit "name"))' at $((Get-XmlAttr $comp "loc")).")
            }
        }
    }
}

if ($null -ne $main) {
    $mainComponents = @(Get-DirectElements $main "comp")
    if ($MaxMainComponents -gt 0 -and $mainComponents.Count -gt $MaxMainComponents) {
        $errors.Add("Main circuit '$MainCircuit' has $($mainComponents.Count) components; max allowed is $MaxMainComponents.")
    }

    foreach ($pinSpec in $RequiredPins) {
        $parts = $pinSpec -split ":", 3
        if ($parts.Count -ne 3) {
            $errors.Add("Invalid RequiredPins entry '$pinSpec'. Use Label:Width:Direction.")
            continue
        }

        $label = $parts[0]
        $expectedWidth = 0
        if (-not [int]::TryParse($parts[1], [ref]$expectedWidth)) {
            $errors.Add("Invalid width in RequiredPins entry '$pinSpec'.")
            continue
        }
        $direction = $parts[2].ToLowerInvariant()

        $matches = @($mainComponents | Where-Object {
            (Get-XmlAttr $_ "name") -eq "Pin" -and (Get-Setting $_ "label") -eq $label
        })

        if ($matches.Count -eq 0) {
            $errors.Add("Missing required top-level Pin '$label'.")
            continue
        }
        if ($matches.Count -gt 1) {
            $errors.Add("Top-level Pin '$label' appears $($matches.Count) times.")
        }

        foreach ($pin in $matches) {
            $actualWidth = [int](Get-Setting $pin "width" "1")
            $isOutput = (Get-Setting $pin "output" "false") -eq "true"
            $actualDirection = if ($isOutput) { "output" } else { "input" }

            if ($actualWidth -ne $expectedWidth) {
                $errors.Add("Pin '$label' width is $actualWidth; expected $expectedWidth.")
            }
            if ($direction -ne $actualDirection) {
                $errors.Add("Pin '$label' direction is $actualDirection; expected $direction.")
            }
        }
    }
}

if ($NoDuplicateLocations) {
    foreach ($circuit in (Get-DirectElements $project "circuit")) {
        $seen = @{}
        foreach ($comp in (Get-DirectElements $circuit "comp")) {
            $loc = Get-XmlAttr $comp "loc"
            if ([string]::IsNullOrWhiteSpace($loc)) {
                continue
            }

            if ($seen.ContainsKey($loc)) {
                $errors.Add("Duplicate component location $loc in circuit '$((Get-XmlAttr $circuit "name"))'.")
            } else {
                $seen[$loc] = $true
            }
        }
    }
}

if ($NoFinalHalt) {
    foreach ($circuit in (Get-DirectElements $project "circuit")) {
        foreach ($comp in (Get-DirectElements $circuit "comp")) {
            if ((Get-XmlAttr $comp "name") -ne "Pin") {
                continue
            }
            $label = Get-Setting $comp "label"
            if ($null -ne $label -and $label.ToLowerInvariant() -eq "halt") {
                $errors.Add("Final artifact contains validation-only halt Pin in circuit '$((Get-XmlAttr $circuit "name"))' at $((Get-XmlAttr $comp "loc")).")
            }
        }
    }
}

if ($errors.Count -gt 0) {
    foreach ($message in $errors) {
        Write-Host "ERROR: $message"
    }
    exit 1
}

Write-Host "PASS: structure checks passed for $fullPath"
