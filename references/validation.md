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

If the JAR is missing:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\download-logisim.ps1
```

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
