# Logisim Validation

## Clean Circuit And Harness Pattern

Keep two artifacts when possible:

- Clean circuit: intended for the user to open and operate. It should not contain validation-only counters, `halt` outputs, or hidden fixed stimuli unless they are part of the actual design.
- Harness circuit: generated copy used for CLI validation. It may include a clock source, stimulus constants, comparators, counters, and a `halt` pin so Logisim exits.

Run harnesses with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 run path\to\harness.circ
```

Expected successful output usually contains table rows followed by:

```text
halted due to halt pin
```

## Java And JAR Setup

Check the JAR:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 check
```

If `java` is not on PATH on Windows, prepend the known runtime or ask the user where Java is installed:

```powershell
$env:PATH='C:\Program Files\ADS2024_Update2_jre64\bin;' + $env:PATH
```

If the JAR is missing, stop and ask the user for one of these choices:

- provide an existing local Logisim 2.7.1 JAR path for `-Jar`;
- place the JAR at `tools\logisim-generic-2.7.1.jar`;
- approve downloading the validation runtime from the built-in sources;
- approve fetching a specified JAR from a specified Git repository.

Do not download or fetch Logisim unless the user explicitly approves the action. If using Git, the user must also specify the repository source.

After approval, the default runtime downloader can use:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\acquire-logisim-runtime.ps1 -OutFile tools\logisim-generic-2.7.1.jar -AcceptDownload
```

This downloader tries the Debian `logisim_2.7.1~dfsg-4_all.deb` package first, extracts `usr/share/logisim/logisim.jar`, and installs Debian Java runtime dependency JARs into `tools\deps-jars`. If Debian fails and `-Source All` is used, it falls back to SourceForge Logisim 2.7.1 JAR URLs.

If the user provides a checksum, pass it with `-ExpectedSha256`.

After approval, a Git-backed fetch can use:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\acquire-logisim-from-git.ps1 -RepoUrl <user-approved-repo-url> -JarPathInRepo tools/logisim-generic-2.7.1.jar -OutFile tools/logisim-generic-2.7.1.jar -AcceptDownload
```

The Git helper requires a user-specified `-RepoUrl` and `-AcceptDownload`; it never chooses a repository by itself.

## Structural Checks

For packaged deliverables, run structural checks before or after Logisim CLI validation. These
checks catch common failures that Logisim can still load, such as an oversized `main`, missing
multi-bit Pins, forbidden hidden components, duplicate component coordinates, and validation-only
`halt` Pins left in the final artifact.

Example for a clean 8-bit basic-gates ALU:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check-circ-structure.ps1 `
  -Path path\to\alu.circ `
  -MainCircuit main `
  -RequiredPins A:8:input,B:8:input,OP:2:input,F_IN:1:input,RESULT:8:output,F_OUT:1:output `
  -ForbiddenLibs 3 `
  -ForbiddenNames Adder,Subtractor `
  -MaxMainComponents 12 `
  -NoDuplicateLocations `
  -NoFinalHalt
```

Use `-NoFinalHalt` only on final deliverables. Harness files may include `halt` so `-tty` runs can
terminate.

## Timeouts

If a CLI run hangs:

1. Check whether the circuit has a reachable `halt` condition.
2. Check whether a manual input Pin accidentally touches the clock or another control net.
3. Check whether Text components use `lib="6"` rather than Wiring library ids.
4. Stop only Java processes related to the active workspace, not arbitrary system Java processes.

Example cleanup pattern:

```powershell
Get-CimInstance Win32_Process -Filter "Name='java.exe'" |
  Where-Object { $_.CommandLine -like '*\examples\*' -or $_.CommandLine -like '*\reports\*' -or $_.CommandLine -like '*\new\*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Integration

To combine multiple generated `.circ` files into one Logisim project:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\generate-integrated-project.ps1 -OutFile new\integrated.circ
```

Use any output name that matches the requested project.
