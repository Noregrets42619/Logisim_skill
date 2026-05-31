---
name: logisim-simulation
description: Generate, repair, lay out, integrate, package, and validate Logisim 2.7.1 simulation projects and .circ files. Use when Codex needs to create digital logic simulations from scratch, modify existing Logisim circuits, fix overlapping Pins/Tunnels/labels/value boxes, build readable hierarchical diagrams for arbitrary components such as registers, counters, RAM, ROM, ALUs, controllers, buses, decoders, or CPUs, use multi-bit Pins and Splitters for N-bit buses, add subcircuit appearance blocks, add on-canvas Text explanations, use Logisim component port coordinates, run command-line -tty validation, or package multiple circuits into one Logisim project.
---

# Logisim Simulation

## Core Workflow

1. Inspect the workspace before editing. Look for existing `.circ` files, `scripts/`, `tools/logisim-generic-2.7.1.jar`, `data/logisim27-components.json`, project docs, and user-provided reference images or PDFs.
2. If the workspace lacks helper scripts, install this skill's bundled toolkit with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-dir>\scripts\install-toolkit.ps1 -Destination <workspace>
```

3. Create or edit Logisim `source="2.7.1"` XML directly. Prefer deterministic generation scripts for nontrivial circuits.
4. For complex or repeated logic, design the circuit hierarchy before placing gates. Keep the top level as a clean user-facing interface and move implementation detail into subcircuits with custom appearances.
5. Keep clean deliverables separate from test harnesses. Clean circuits should expose user-operated inputs and meaningful outputs. Harness circuits may add fixed stimuli, `halt`, counters, and comparators for automated validation.
6. Before CLI validation, check whether `tools/logisim-generic-2.7.1.jar` exists. If it is missing, stop and ask the user whether they have a local Logisim JAR path, want to download the validation runtime from the built-in sources, or want to fetch a specified version from a specified Git repository. Do not fetch or download Logisim without explicit user consent.
7. Run Logisim CLI validation after meaningful changes:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 check
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\logisim27.ps1 run path\to\circuit.circ
```

8. If validation uses multiple circuits, generate harness copies under a report or test directory and keep the final `.circ` project clean.

## Complex Circuit Packaging / Hierarchical Deliverables

- For nontrivial N-bit datapaths, repeated bit-slices, ALUs, register files, controllers, or bus-heavy designs, default to a clean top-level circuit plus internal subcircuits.
- The top-level circuit should show only the user-operated interface, a small number of explanatory Text notes, and one or a few compact subcircuit instances.
- Implementation detail belongs inside subcircuits. Use subcircuits such as `CORE`, `BitSlice`, `RegisterCell`, or `Controller` instead of laying every gate, Tunnel, and bit wire on `main`.
- For N-bit buses, default to native multi-bit Pins and Splitters/Joiners. If the user says "8-bit input/output", use width `8` Pins on the top level; do not expose `A0..A7`, `B0..B7`, or `R0..R7` at the top unless explicitly requested.
- Give reusable subcircuits custom appearances with `<appear>`, `<circ-port>`, and `<circ-anchor>` so parent circuits display compact blocks rather than expanded internals.
- When the user forbids a Logisim component family, make the structural constraint explicit in validation; for example, a basic-gates ALU must not include Arithmetic library components or hidden Adder/Subtractor blocks.

## Design Rules

- Route each wire one or two grid steps away from a component before turning.
- Do not run wires through component bodies, input/output pin boxes, labels, or explanatory text.
- Treat Pins, Tunnels, Probes, and Text labels as boxes, not points. A visible input/output Pin generally occupies at least two grid positions; multi-bit value boxes and named labels need more clearance.
- Do not stack visible Pins/Tunnels/labels at one-grid pitch. Use at least two grid positions for tiny 1-bit labels, and three to four grid positions for multi-bit Pins, value displays, or labels longer than a few characters.
- For bus Pins wider than 1 bit, especially width greater than 2 bits, reserve extra width for the displayed value and keep neighboring visible items at least three grid positions away vertically.
- For each local module or sub-block, place inputs on the left facing right (`facing="east"`) by default, and outputs on the right facing left (`facing="west"`) by default. If a port is above or below a block, still face it toward the logic it drives.
- Use real input Pins for values the user should operate manually. Do not replace them with constants.
- Leave enable-like pins floating when Logisim defaults already provide the intended enabled/inactive behavior.
- Use constants only for true design constants, default test stimuli inside a harness, or values the user explicitly asks to fix. Do not use constants for functional inputs that a user may need to exercise.
- In ALUs/adders/subtractors, operands, operation selects, carry-in, borrow-in, carry/borrow chain inputs, compare inputs, and result-select inputs must be input Pins or driven by previous logic unless the user explicitly requests a fixed demonstration case.
- Enable/clear/select pins are not all the same: leave default-enabled pins floating only when Logisim's documented default matches the design; expose meaningful control signals as Pins; use a constant only when the value is a true part of the circuit specification.
- Add on-canvas Text notes for complex designs so another user can understand key signals by opening the circuit.
- Use Base library Text components: `<comp lib="6" name="Text" ...>`.
- Never download Logisim or any JAR without user consent. Missing validation runtime is a user decision point, not an implicit setup step.
- Avoid git setup or publishing actions. If upload, repository initialization, remotes, commits, or pushes are requested or implied, explain the required git steps and wait for user confirmation.

## References

- Read `references/logisim27-circ.md` when authoring `.circ` XML or wiring components.
- Read `references/hierarchical-deliverables.md` before building complex circuits, N-bit datapaths, repeated bit-slices, or any deliverable expected to look like a compact module.
- Read `references/validation.md` when setting up command-line checks, harnesses, or Java/Logisim troubleshooting.
- Use `assets/toolkit/data/logisim27-components.json` or `scripts/component-port.ps1` for source-derived component port offsets.

## Toolkit

The bundled toolkit under `assets/toolkit` contains:

- `scripts/logisim27.ps1`: generic Logisim 2.7.1 check/run/integrate wrapper.
- `scripts/acquire-logisim-runtime.ps1`: consent-gated downloader for the Logisim 2.7.1 validation runtime, using Debian package extraction first and SourceForge as fallback.
- `scripts/acquire-logisim-from-git.ps1`: consent-gated helper for fetching a user-approved Logisim JAR from a user-specified Git repository.
- `scripts/check-circ-structure.ps1`: structural checks for clean top-level Pins, forbidden components/libraries, duplicate coordinates, and final-artifact `halt` leakage.
- `scripts/component-port.ps1`: component port coordinate helper.
- `scripts/generate-integrated-project.ps1`: combines generated circuits into one project.
- `data/logisim27-components.json`: Logisim 2.7.1 port anchors and offsets.
- `templates/and_gate.circ`: minimal compatible `.circ` template.

The toolkit does not bundle the Logisim JAR. Use the workspace's existing `tools/` folder, a user-provided JAR path, user-approved runtime download, or a user-approved Git source.
