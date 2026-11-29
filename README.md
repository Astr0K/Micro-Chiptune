# Micro Chiptune

Sintetizador monofónico de onda cuadrada para un micro tile de Tiny Tapeout SKY130. Un divisor programable genera ocho notas de la escala de do mayor. Un segundo contador modifica el divisor mientras tocas para producir vibrato, arpegio o un barrido láser. El reloj nominal es de **64 kHz**.

## Primera nota

Aplica el reloj, deja las entradas en cero y mantén `rst_n` en cero al menos tres flancos ascendentes. Libera el reset y escribe **0x85** en `ui_in`. Eso activa La4 en modo fijo. En `uo_out[1]` debes ver una onda cuadrada de **438.36 Hz**. La salida de audio `uo_out[0]` entrega la misma señal. Baja el bit 7 para silenciarla.

| Entrada | Función |
| --- | --- |
| `ui_in[2:0]` | Nota. De 000 a 111 se eligen Do4, Re4, Mi4, Fa4, Sol4, La4, Si4 y Do5. |
| `ui_in[4:3]` | 00 fijo, 01 vibrato, 10 arpegio, 11 láser. |
| `ui_in[6:5]` | 00 lento a 11 rápido. Cada incremento duplica la velocidad del efecto. |
| `ui_in[7]` | Gate. Sube para tocar y baja para silenciar o volver a disparar. |

## Demo de siete segundos

| Tiempo | Sonido |
| --- | --- |
| 0.00–1.00 s | Do4 fijo |
| 1.25–2.75 s | La4 con vibrato |
| 3.00–5.00 s | Arpegio de Do, Sol, Do agudo, Sol |
| 5.25–6.25 s | Láser lento sobre Do |
| 6.375–6.875 s | Láser rápido sobre Sol |

El WAV se toma de `uo_out[0]` en simulación y se elimina la componente de continua para escucharlo. Puedes regenerarlo con Python 3 e Icarus Verilog.

```sh
python3 tools/render_demo.py
```

## Verificación

Para correr las pruebas con Icarus Verilog, GNU Make y Python 3:

```sh
python3 -m venv .venv
. .venv/bin/activate
pip install -r test/requirements.txt
cd test
make
python -m cocotb_tools.check_results results.xml
```

Las pruebas miden la duración de los pulsos desde los pines, comprueban las ocho notas y recorren las cuatro velocidades de cada efecto sobre Do4. También prueban el reset, el silencio, el redisparo y los cambios de controles durante la reproducción.

Las mismas pruebas pasaron en el RTL y en la netlist sintetizada con modelos funcionales derivados de Liberty, sin retardos de interconexión.

La síntesis preliminar con Yosys 0.71 y celdas `sky130_fd_sc_hd` a TT, 25 °C y 1.8 V produjo **203 celdas**, incluidos **42 flip-flops**, con **1833.008 µm²** de área de celdas. La medición precede a colocación y ruteo. Los workflows de GDS, precheck y pruebas están configurados como en el proyecto XY Spirograph del mismo shuttle. El cierre físico y el precheck del micro tile quedan pendientes.

La guía de hardware en inglés está en [docs/info.md](docs/info.md). El módulo superior está en [src/project.v](src/project.v).

Para reproducir la estimación de área, coloca la biblioteca de temporización [sky130hd.lib](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/blob/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib) en la raíz del proyecto con el nombre `sky130hd.lib`. Desde esa carpeta ejecuta `yosys -s tools/area.ys`.
