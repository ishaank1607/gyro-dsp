# gyro-dsp

A real-time vibration spectrum analyzer for a Basys 3 FPGA. A custom I2C master reads an MPU6500 IMU directly. The samples are conditioned, transformed with a 256-point fixed-point FFT, averaged over 16 frames, and shown live over VGA and UART. Everything is written in SystemVerilog and checked against a bit-accurate Python model.

Goal: Learn fixed-point DSP and hardware verification by building the full chain, from the sensor interface to the display, and proving that every block matches a golden model.

Pipeline: MPU6500 → I2C master → conditioning (DC removal, Hann window) → 256-point radix-2 FFT → power → 16-frame Welch average → UART packets and VGA spectrum

Status: Running on hardware with live MPU6500 data. A still sensor shows a flat noise floor, and a vibrating source (a phone's haptic motor, a game controller's rumble motor) shows as a single focused peak. Next: apply the same pipeline to an RTL-SDR dongle.

## Demo

Resting sensor. The spectrum is a flat noise floor of about 20 dB across 0 to 500 Hz. The teal bars are the current frame and the white line is the 16-frame average.

![Spectrum with the sensor at rest](docs/figures/IMG_5077.jpg)

Full setup. The MPU6500 on a breadboard is wired to Pmod JA of the Basys 3, and the spectrum is displayed over VGA.

<img src="docs/figures/IMG_5078.jpg" alt="Basys 3, MPU6500 and VGA monitor" width="400">

Phone vibration. While the phone's haptic motor runs, the averaged trace rises to a sharp peak at about 150 Hz, the frequency these motors are built to buzz at.

<img src="docs/figures/IMG_5079.jpg" alt="Spectrum peak at 150 Hz from a phone vibrating" width="600">

## How it works

| Block | Function |
|---|---|
| `i2c_master`, `mpu_reader` | 400 kHz I2C byte engine and a sequencer that configures the MPU6500, checks WHO_AM_I, and polls the data-ready flag so every sample is read exactly once |
| `conditioning` | Removes the frame mean, applies a Hann window (Q1.15) with saturation and rounding |
| `fft_core`, `fft_ctrl`, `butterfly`, `twiddle_rom`, `tdp_ram` | Radix-2 decimation-in-time FFT. One pipelined butterfly, two ping-pong block RAM banks, a bit-reversed load, and a controller that generates all addresses |
| `power_calc` | re² + im² for bins 0 to 128 |
| `welch_acc` | Accumulates 16 frames per bin and outputs the rounded average |
| `packetizer`, `uart_tx` | Sends the averaged spectrum to a PC at 115200 baud |
| `spectrum_display`, `vga_ctrl`, `log_scale`, `axis_overlay` | 640x480 VGA display on a log scale (frequency in Hz, power in dB) |
| `sample_replay` | Replays stored samples at 1 kHz in place of the sensor, for testing without hardware |

Number formats: 16-bit samples, Q1.15 window and twiddle factors, 18-bit FFT data (2 guard bits, scaled by 1/2 per stage), 36-bit power, 40-bit accumulators.

## Verification

The Python model in `model/` is the reference. It runs the same chain at the same bit widths and exports the test vectors. Each block has a self-checking testbench that compares the RTL against those vectors bit for bit.

- Conditioning, butterfly, twiddle ROM, FFT controller, FFT core, power, Welch accumulator and packetizer each have their own testbench.
- A full-chain test feeds 16 raw frames in and checks all 129 averaged output bins against the model. There are no mismatches.
- The testbenches were checked with mutation tests: deliberately breaking the RTL and confirming that the test fails.
- The MPU6500 reader is tested against a behavioral model of the sensor.
- The VGA output is rendered to an image in simulation.

## Hardware

- Board: Basys 3 (Artix-7 xc7a35t), 100 MHz clock.
- Sensor: MPU6500 on Pmod JA. SCL on JA1, SDA on JA2, with 2 kΩ pull-ups to 3.3 V.
- Switches: `sw[2:0]` select the axis (accelerometer X, Y, Z, then gyroscope X, Y, Z). `sw[3]` selects live sensor or stored replay.
- LEDs: LED0 is on when WHO_AM_I matches, LED1 blinks as samples arrive, LED2 is on if the sensor does not acknowledge.
- Reset: the center button.
- UART packet: `A5 5A`, a sequence number, then 129 bins of 5 bytes each.

## Running it

Simulation: add the files in `rtl/` and a testbench from `tb/` to a Vivado project. Test vectors are in `tb/vectors/` and `rtl/mem/`. Regenerate them with `python model/export.py` from the repository root (and the other `model/export_*.py` scripts).

Hardware: set `board_top` as the top module, add `constraints/basys3.xdc`, then implement and program the board.

PC side: `python model/receive_uart.py COM4` plots the averaged spectrum live (needs `pyserial` and `matplotlib`).

## Known limitations

- The frequency axis assumes a sample rate of exactly 1 kHz. The MPU6500 uses its own internal clock, which can be a few percent off, so peaks can be slightly displaced.
- The accelerometer filter rolls off gradually above about 200 Hz, so fast shocks can alias into the display range.
- Conditioning ignores incoming samples for the 256 clocks it spends outputting a frame. This does not matter at a 1 kHz sample rate.
- The FFT assumes real input, so only bins 0 to 128 are computed and displayed.

## Next steps

Apply the same infrastructure to an RTL-SDR dongle. The plan is to capture I/Q samples, load them into block RAM, and add a digital mixer, decimating filters and an FM demodulator in RTL. The FFT core will need a complex input path and a full 256-bin output for this.

## Repository layout

- `model/`: Python golden model and vector export scripts
- `rtl/`: SystemVerilog source and ROM contents
- `tb/`: testbenches and test vectors
- `constraints/`: Basys 3 pin and clock constraints
- `docs/`: figures from the Python experiments
- `firmware/`: ESP32 baseline that reads the same sensor and graphs it on an OLED
