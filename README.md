# FPGA-Controlled Robotic Arm

Four-servo robotic arm (EEZYbotARM MK1) controlled from a Digilent Basys 3 (Artix-7) with a single VHDL design. Final project for *Programación 4 (FPGAs)*, Electronics and Control Systems Engineering, Universidad Aeronáutica en Querétaro (UNAQ), November 2026.

![Robotic arm connected to the interface stage](images/robotic_arm.png)

Demo video: https://youtu.be/gMjcZL63qWg

## AI Disclosure:

Artificial Intelligence agents were used for the version control and managment of the files for the repository. No LLM was used for the development of the project.

## Overview

- Four independent 50 Hz PWM outputs with 10 µs resolution (about 0.9° per step), generated in parallel in hardware.
- Each joint (base, shoulder, elbow, gripper) is selected with two switches and moved with the board buttons.
- Built-in speed limiter: the position changes one step every 20 ms (about 45°/s), so the arm never jumps to a distant position.
- Per-joint travel limits, plus a calibration mode that opens the full 0.5–2.5 ms range to measure the mechanical stops.
- The seven-segment display shows the selected servo and its position.
- A 74LS244 buffer, powered from an external 5 V supply, isolates the FPGA from the motors.

## Architecture

![System block diagram](images/block_diagram.png)

The Basys 3 is powered over USB and only drives 3.3 V signals. The servos and the buffer run from an external 5 V supply. All grounds meet at a single point, so the motor current returns to its supply without flowing through the board.

![74LS244 interface](images/interface_schematic.png)

- Group 1 of the 74LS244 drives the servos; group 2 is disabled (`2OE` tied to 5 V) and its inputs are grounded.
- The 1 kΩ pull-downs keep the inputs low while the FPGA is not configured. A TTL-LS input sources current when low, so a 10 kΩ pull-down would leave about 2 V on the pin, which the buffer reads as high.
- Full schematic, including the servo supply, in [`hardware/schematic.pdf`](hardware/schematic.pdf). Bill of materials in [`hardware/bom.csv`](hardware/bom.csv).

## Controls

| Control | Function |
|---|---|
| `sw1 sw0` | Servo select: `00` base, `01` shoulder, `10` elbow, `11` gripper |
| `btnU` / `btnD` | Increase / decrease the selected servo position, one step every 20 ms |
| `btnC` | Return all four servos to the rest position |
| `sw15` | Calibration mode: ignores the per-joint limits (decimal point on) |
| Display | Servo number and position in 10 µs units (`1 150` = base at 1.5 ms) |

## Digital design

![Design blocks](images/rtl_blocks.png)

The whole design is in [`rtl/brazo.vhd`](rtl/brazo.vhd) and is built from basic blocks:

| Block | Use in the design |
|---|---|
| Counters | Clock divider (100 MHz → 10 µs tick), 20 ms PWM period, display scan |
| Comparators | One per servo for the PWM (`frame < pos(i)`), plus the travel limits |
| Adder / subtractor | Position ±1 and binary-to-decimal conversion by repeated subtraction |
| Multiplexers | Servo selection, normal or calibration limits, display digit |

The PWM core is one comparator per servo, unrolled by synthesis into four parallel comparators:

```vhdl
for i in 0 to 3 loop
  if frame < pos(i) then servo(i) <= '1'; else servo(i) <= '0'; end if;
end loop;
```

The calibration constants are at the top of the architecture (units of 10 µs):

```vhdl
--                       base  hombro codo  pinza
constant MIN  : arr := (  60,   60,   60,   60);
constant MAX  : arr := ( 240,  240,  240,  240);
constant HOME : arr := ( 150,  150,  150,  150);
```

## FPGA resources

Implemented with Vivado 2017.2 on the XC7A35T-1CPG236C ([full reports](vivado/reports/)).

| Resource | Used | Available | Utilization |
|---|---|---|---|
| Slice LUTs | 104 | 20,800 | 0.50 % |
| Slice registers | 77 | 41,600 | 0.19 % |
| Slices | 42 | 8,150 | 0.52 % |
| Block RAM / DSP | 0 / 0 | 50 / 90 | 0 % |
| Bonded IOB | 23 | 106 | 21.7 % |

All timing constraints are met at 100 MHz: worst setup slack +3.999 ns, worst hold slack +0.214 ns.

## Verification

The design was simulated in the Vivado simulator and with GHDL before running it on the board.

![PWM outputs during one period](images/sim_pwm_period.png)

All four outputs produce 1.5 ms pulses every 20 ms at the rest position.

![Pulse width while btnU is held](images/sim_button_step.png)

While `btnU` is held, the pulse width of servo 0 grows by 10 µs per period; when released, it holds its value.

To reproduce the simulations, see [`sim/README.md`](sim/README.md).

On the hardware, the system was brought up in stages: the display alone, one servo without the arm, all four servos, and finally the assembled arm, with the joint limits measured from the supply current.

## Building and programming

Recreate the Vivado project and generate the bitstream (from the repository root):

```
vivado -mode batch -source vivado/create_project.tcl
```

Or program the board directly with the included bitstream, using Vivado Hardware Manager or [openFPGALoader](https://github.com/trabucayre/openFPGALoader):

```
openFPGALoader -b basys3 bitstream/brazo.bit
```

Power-up order: program the FPGA first, then switch on the servo supply.

## Repository layout

```
rtl/          VHDL source
constraints/  Basys 3 pin constraints
sim/          GHDL testbenches and plotting script
vivado/       Project script and implementation reports
bitstream/    Prebuilt bitstream for the Basys 3
hardware/     Interface schematic and bill of materials
docs/         Report, slides and poster (Spanish)
images/       Figures used in this README
```

## Documents

The original course deliverables, in Spanish:

- [Report](docs/reporte.pdf)
- [Slides](docs/presentacion.pdf)
- [Poster](docs/poster.pdf)

## Authors

- Francisco Rafael Romero Manjarrez
- Leonardo Franco García

## Credits

The arm is the [EEZYbotARM MK1](https://www.thingiverse.com/thing:1015238) by Carlo Franciscone.

## License

The code in this repository is released under the MIT License. See [LICENSE](LICENSE).
