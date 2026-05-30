---
name: logisim-simulation
description: Generate, repair, lay out, integrate, and validate Logisim 2.7.1 simulation projects and .circ files. Use when Codex needs to create digital logic simulations from scratch, modify existing Logisim circuits, build readable diagrams for arbitrary components such as registers, counters, RAM, ROM, ALUs, controllers, buses, decoders, or CPUs, add on-canvas Text explanations, use Logisim component port coordinates, run command-line -tty validation, or package multiple circuits into one Logisim project.
---

# Logisim Simulation

## Core Workflow

1. Inspect the workspace before editing. Look for existing `.circ` files, `scripts/`, `tools/logisim-generic-2.7.1.jar`, `data/logisim27-components.json`, project docs, and user-provided reference images or PDFs.
2. If the workspace lacks helper scripts, install this skill's bundled toolkit with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-dir>\scripts\install-toolkit.ps1 -Destination <workspace>
```

3. Create or edit Logisim `source="2.7.1"` XML directly. Prefer deterministic generation scripts for nontrivial circuits.
4. Keep clean deliverables separate from test harnesses. Clean circuits should expose user-operated inputs and meaningful outputs. Harness circuits may add fixed stimuli, `halt`, counters, and comparators for automated validation.
5. Run Logisim CLI validation after meaningful changes:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 check
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 run path\to\circuit.circ
```

6. If validation uses multiple circuits, generate harness copies under a report or test directory and keep the final `.circ` project clean.

## Design Rules

- Route each wire one or two grid steps away from a component before turning.
- Do not run wires through component bodies, input/output pin boxes, labels, or explanatory text.
- Input and output Pins occupy visual width; separate them vertically and horizontally enough for labels and values.
- Use real input Pins for values the user should operate manually. Do not replace them with constants.
- Leave enable-like pins floating when Logisim defaults already provide the intended enabled/inactive behavior.
- Use constants only for true fixed design values, such as an increment value or a fixed comparison constant inside a test harness.
- Add on-canvas Text notes for complex designs so another user can understand key signals by opening the circuit.
- Use Base library Text components: `<comp lib="6" name="Text" ...>`.
- Avoid git setup or publishing actions. If upload, repository initialization, remotes, commits, or pushes are requested or implied, explain the required git steps and wait for user confirmation.

## References

- Read `references/logisim27-circ.md` when authoring `.circ` XML or wiring components.
- Read `references/validation.md` when setting up command-line checks, harnesses, or Java/Logisim troubleshooting.
- Use `assets/toolkit/data/logisim27-components.json` or `scripts/component-port.ps1` for source-derived component port offsets.

## Toolkit

The bundled toolkit under `assets/toolkit` contains:

- `scripts/logisim27.ps1`: generic Logisim 2.7.1 check/run/integrate wrapper.
- `scripts/download-logisim.ps1`: downloader for the Logisim JAR when a workspace does not already have it.
- `scripts/component-port.ps1`: component port coordinate helper.
- `scripts/generate-integrated-project.ps1`: combines generated circuits into one project.
- `data/logisim27-components.json`: Logisim 2.7.1 port anchors and offsets.
- `templates/and_gate.circ`: minimal compatible `.circ` template.

The toolkit does not bundle the Logisim JAR. Use the workspace's existing `tools/` folder or run the downloader.
