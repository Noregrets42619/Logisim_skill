# Logisim 2.7.1 Circuit Authoring

## Project Header

Use Logisim 2.7.1 compatible XML. Include the libraries actually used. For Text notes, the Base library must be present.

```xml
<project source="2.7.1" version="1.0">
  <lib desc="#Wiring" name="0"/>
  <lib desc="#Gates" name="1"/>
  <lib desc="#Plexers" name="2"/>
  <lib desc="#Arithmetic" name="3"/>
  <lib desc="#Memory" name="4"/>
  <lib desc="#I/O" name="5"/>
  <lib desc="#Base" name="6">
    <tool name="Text Tool">
      <a name="text" val=""/>
      <a name="font" val="SansSerif plain 12"/>
      <a name="halign" val="center"/>
      <a name="valign" val="base"/>
    </tool>
  </lib>
  <main name="main"/>
  <circuit name="main">
```

## Common XML Snippets

Input Pin:

```xml
<comp lib="0" loc="(120,180)" name="Pin">
  <a name="tristate" val="false"/>
  <a name="width" val="4"/>
  <a name="label" val="input_name"/>
  <a name="labelloc" val="west"/>
</comp>
```

Output Pin:

```xml
<comp lib="0" loc="(520,180)" name="Pin">
  <a name="facing" val="west"/>
  <a name="output" val="true"/>
  <a name="width" val="4"/>
  <a name="label" val="output_name"/>
  <a name="labelloc" val="east"/>
</comp>
```

On-canvas Text:

```xml
<comp lib="6" loc="(260,70)" name="Text">
  <a name="text" val="Explain the signal or datapath here."/>
  <a name="font" val="SansSerif plain 12"/>
  <a name="halign" val="left"/>
  <a name="valign" val="base"/>
</comp>
```

Wire:

```xml
<wire from="(120,180)" to="(220,180)"/>
```

## Port Anchors

Use `data/logisim27-components.json` or:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\component-port.ps1 RAM 500 220
```

Important offsets:

- ROM/RAM `loc` is DATA. ADDR is `(-140,0)`, CS is `(-90,+40)`.
- Register `loc` is Q. D is `(-30,0)`, CLK is `(-20,+20)`, CLR is `(-10,+20)`, EN is `(-30,+10)`.
- Counter `loc` is Q. D is `(-30,0)`, CLK is `(-20,+20)`, LOAD is `(-30,-10)`, COUNT is `(-30,+10)`.
- Adder `loc` is OUT. IN0 is `(-40,-10)`, IN1 is `(-40,+10)`, C_IN is `(-20,-20)`.
- Comparator `loc` is EQ. IN0 is `(-40,-10)`, IN1 is `(-40,+10)`, GT/EQ/LT are `(0,-10)/(0,0)/(0,+10)`.
- 2-input Multiplexer `loc` is OUT. IN0 is `(-30,-10)`, IN1 is `(-30,+10)`, SELECT is `(-20,+20)`, ENABLE is `(-10,+20)`.

## Layout Heuristics

- Put user inputs on the left or below, outputs on the right or separated lanes.
- Leave open space around wide data buses and multi-bit Pin value boxes.
- Move outputs to a different lane instead of letting labels overlap a RAM/ROM data display.
- Route control feedback above or below the datapath and drop into ports with short vertical stubs.
- Cross wires only in open space.
