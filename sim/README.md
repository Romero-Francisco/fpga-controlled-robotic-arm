# Simulation

Both testbenches run with [GHDL](https://github.com/ghdl/ghdl) (VHDL-2008). The design runs at 100 MHz, so each 20 ms PWM period is two million clock cycles: expect each run to take a few minutes.

From this folder:

```
ghdl -a --std=08 ../rtl/brazo.vhd tb_brazo.vhd tb_waveforms.vhd
```

## Pulse-width check

```
ghdl -e --std=08 tb_brazo
ghdl -r --std=08 tb_brazo
```

`tb_brazo` presses the buttons and reports the measured pulse widths:

| Step | Expected pulse |
|---|---|
| Reset, servo 1 | 1500 µs |
| Servo 1 after 200 ms of `btnU` | 1600 µs |
| Servo 4 after 100 ms of `btnD` | 1450 µs |
| Servo 2, untouched | 1500 µs |
| Servos 1 and 4 after `btnC` | 1500 µs |

## Waveform figures

```
ghdl -e --std=08 tb_waveforms
ghdl -r --std=08 tb_waveforms --stop-time=470ms
python3 plot_waveforms.py
```

`tb_waveforms` logs every edge of the servo outputs and `btnU` to `edges.txt`, and `plot_waveforms.py` (Matplotlib) writes the two figures in `../images/`.
