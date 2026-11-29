# Micro Chiptune

![Micro Chiptune cover featuring a green square wave on an oscilloscope](cover.png)

Micro Chiptune is a single-voice square-wave synthesizer for a Tiny Tapeout SKY130 micro tile. It plays eight notes from C4 to C5 using a **64 kHz** clock. A programmable divider sets the pitch. A second counter varies the divider while a note is playing to produce vibrato, an arpeggio, or a descending laser sweep.

## Play your first note

1. Apply a 64 kHz clock, set `ui_in` to zero, and hold `rst_n` low for at least three rising clock edges.
2. Release reset and set `ui_in` to **0x85** to play a steady A4.
3. Probe `uo_out[1]` with an oscilloscope. You should see a **438.36 Hz** square wave. The audio output on `uo_out[0]` carries the same signal.
4. Clear bit 7 to mute the output. Set it again to retrigger the note.

| Input | Control |
| --- | --- |
| `ui_in[2:0]` | Selects C4, D4, E4, F4, G4, A4, B4, or C5, in order from `000` to `111`. |
| `ui_in[4:3]` | Selects the effect. `00` = steady tone, `01` = vibrato, `10` = arpeggio, `11` = laser sweep. |
| `ui_in[6:5]` | Sets the effect speed from `00` (slowest) to `11` (fastest). Each step doubles the rate. |
| `ui_in[7]` | Active-high gate. Hold high to play. Pull low and then high to retrigger. |

## Seven-second audio demo

| Time | Sound |
| --- | --- |
| 0.00–1.00 s | Steady C4 |
| 1.25–2.75 s | A4 with vibrato |
| 3.00–5.00 s | C4–G4–C5–G4 arpeggio |
| 5.25–6.25 s | Slow laser sweep with C4 selected |
| 6.375–6.875 s | Fast laser sweep with G4 selected |

To generate `Micro_Chiptune_Demo.wav`, run the following command with Python 3 and Icarus Verilog installed. The script samples `uo_out[0]` in simulation and removes the DC component for playback.

```sh
python3 tools/render_demo.py
```

## Verification

Run the tests with Icarus Verilog, GNU Make, and Python 3.

```sh
python3 -m venv .venv
. .venv/bin/activate
pip install -r test/requirements.txt
cd test
make
python -m cocotb_tools.check_results results.xml
```

The tests measure pulse widths at the output pins for all eight notes and check each effect at all four speeds with C4 selected. They also exercise reset, mute, retriggering, and control changes during playback. The same tests passed on the RTL and the synthesized netlist using functional models derived from Liberty. The netlist simulation excludes interconnect delays.

## Synthesis and physical design

Preliminary synthesis with Yosys 0.71 and the `sky130_fd_sc_hd` library at the typical process corner, 25 °C, and 1.8 V produced **203 standard cells**, including **42 flip-flops**. Their combined area before placement and routing was **1,833.008 µm²**.

The GDS, precheck, and test workflows follow the configuration used by the XY Spirograph project for the same shuttle. Physical closure and the Tiny Tapeout micro tile precheck are pending.

To reproduce the area estimate, save the [SKY130 HD timing library](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/blob/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib) as `sky130hd.lib` in the project root and run `yosys -s tools/area.ys` from that directory.

See the [hardware guide](docs/info.md) for wiring and the [top-level Verilog module](src/project.v) for the implementation.
