# 3 · RTL walkthrough

| File | Role | Goes on the FPGA? |
|---|---|---|
| `rtl/beam_ctrl.v` | Controller core: one increment in, 16 phase words and 16 amplitude codes out | yes, in every build |
| `rtl/uart_top.v` | Verification harness: four cores (B = 3, 4, 5, 6) behind a UART | yes, for the 2904-vector board test |
| `rtl/uart_top1.v` | One core of resolution B behind the same UART | yes, for the resource table (Table III) |
| `rtl/beam_top.v` | Demo: button → 7-beam ROM → core → SPI-style serial frame | yes, for the demo build |
| `rtl/uart_rx.v`, `rtl/uart_tx.v` | 8N1 UART, 115 200 baud at 27 MHz (DIV = 234) | yes, inside the harnesses |

## 3.1 `beam_ctrl.v` in seven steps

**1. Parameters.** `N = 4` elements per axis, `F = 16` accumulator bits, `B` = output resolution. One source file covers all four builds.

**2. Phase in turns.** One full turn (360°) is 2¹⁶ = 65 536 counts, so wrapping modulo 2π is just 16-bit overflow and needs no logic.

**3. The input.** For principal-plane steering:

```
inc_x = round(2^16 · d/λ0 · sin θ0)  mod 2^16      (two's complement)
inc_y = 0
```

For +30°: 65 536 × 0.47368 × 0.5 = 15 521.6 → **15 521 = 0x3CA1**. For −30° the input is the two's-complement pattern 50 015 = 0xC35F.

**4. Accumulate.** For element (row n, column m):

```verilog
wire [F-1:0] acc = -(m*inc_x + n*inc_y);   // m, n are generate constants -> shift/add, no multiplier
```

**5. Round half up to B bits.**

```verilog
localparam integer SH   = F - B;                         // low bits dropped
localparam [F-1:0] HALF = {{(F-1){1'b0}},1'b1} << (SH-1); // half an output step
wire [F-1:0] rnd = acc + HALF;
assign phase_nxt[(n*N+m)*B +: B] = rnd[F-1 -: B];          // keep the top B bits
```

| B | SH | HALF | one output step |
|---|---:|---:|---|
| 3 | 13 | 4096 | 8192 counts = 45° |
| 4 | 12 | 2048 | 4096 counts = 22.5° |
| 5 | 11 | 1024 | 2048 counts = 11.25° |
| 6 | 10 | 512 | 1024 counts = 5.625° |

**6. Amplitude class.** It depends on position only: `(m is an edge) + (n is an edge)` gives 0 (centre, weight 1.0), 1 (edge, 0.8) or 2 (corner, 0.5). With `amp_mode = 0` every code is 0 (uniform).

**7. Register.** One clock after `load`, `phase_bus`, `amp_bus` and `valid` update. The whole datapath is combinational between the input and these registers.

### Trace: +30°, inc_x = 15 521

| column m | acc = −m·15521 mod 65536 | 4-bit code | 6-bit code | 6-bit phase |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 0 | 0° |
| 1 | 50 015 | 12 (= −90°) | 49 | 275.6° = −84.4° |
| 2 | 34 494 | 8 (= −180°) | 34 | 191.3° = −168.8° |
| 3 | 18 973 | 5 (= −247.5°) | 19 | 106.9° = −253.1° |

The 4-bit row is exactly the MATLAB column phases in the [theory example](01_theory.md#worked-example-θ₀--30-4-bits).

## 3.2 Output bus layout

Element k = n·4 + m, so element 0 is the bottom-left corner and element 15 is the top-right corner.

```
phase_bus[k*B +: B]   B-bit phase code of element k     (16·B bits: 48 at B=3 … 96 at B=6)
amp_bus  [k*2 +: 2]   2-bit amplitude class of element k (32 bits)
```

## 3.3 Golden-vector format

`vectors/golden_B<B>.hex` has one line per test vector, 726 lines per file:

```
inc_x inc_y amp_mode phase_bus                amp_bus
3CA1  0000  1        ...                      96414196
```

Each file covers 121 angles (−60…60°) × 3 planes (φ = 0°, 45°, 90°) × 2 amplitude modes, so the hardware test also exercises `inc_y ≠ 0`. `phase_bus` is written with a fixed width of 4·B hex digits. The same lines are produced by `matlab/export_golden_vectors.m` and `python/gen_golden.py`.

> **The golden model is integer, not `round()`.** `rtl_model.m` performs exactly the same add-half-and-truncate as the RTL. "Bit-exact" means both sides do the same operation. Agreement with *ideal* rounding is checked separately by `acc_width_study.m`: 0 / 1056 mismatches at 16 bits.

## 3.4 `uart_top.v`: the board test harness

```
PC → FPGA  5 bytes : {000, amp_mode, 0, B[2:0]}, inc_x[15:8], inc_x[7:0], inc_y[15:8], inc_y[7:0]
FPGA → PC 16 bytes : {phase_bus zero-extended to 96 bits, amp_bus[31:0]}, most significant byte first
```

The reply is exactly columns 4 and 5 of the golden file, so the PC compares them directly. A three-state machine handles the exchange (`S_RX → S_WAIT → S_TX`). If a command is only half received, it is dropped after 10 ms of silence, so a stray byte cannot desynchronize the test. The six LEDs count answered vectors.

`uart_top1.v` is the same harness with **one** core. It is the build used for Table III, because its inputs arrive at run time and synthesis cannot pre-compute anything.

## 3.5 `beam_top.v`: demo wrapper

`beams.hex` holds the 7 hardware commands (0°, ±30°, ±45°, ±60°, taper on) as 33-bit words `{amp_mode, inc_x, inc_y}`. Pressing S1 advances the index, which the LEDs display. The core computes the beam and a shifter sends 16 × (2 + B) bits, element 15 first, with `sclk = clk/2` and a `le` latch pulse at the end. This is the format of a typical beamformer-IC load.

The +30° frame at B = 6, captured by `sim/tb_top.v`:

```
93627180 53223140 53223140 93627180
 └ 0x93 = 10|010011 → corner (0.5), code 19     0x62 = 01|100010 → edge (0.8), code 34 …
```

> `beam_top` is **not** used for resource numbers. Its ROM inputs let synthesis fold constants and shrink the core.

## 3.6 Measured cost (Gowin EDA, GW1NR-LV9QN88PC6/I5)

Core only (`u_ctrl` inside `uart_top1`). f<sub>max</sub> is for the whole build.

| B | LUT | ALU | Logic cells | Utilization | Registers | BSRAM / DSP | f<sub>max</sub> |
|---|---:|---:|---:|---:|---:|---:|---:|
| 3 | 96 | 154 | 250 | 2.9% | 47 | 0 / 0 | 67.5 MHz |
| 4 | 126 | 154 | 280 | 3.2% | 62 | 0 / 0 | 66.6 MHz |
| 5 | 147 | 154 | 301 | 3.5% | 77 | 0 / 0 | 66.8 MHz |
| 6 | 144 | 154 | 298 | 3.4% | 92 | 0 / 0 | 51.5 MHz |

* **ALU is constant (154).** The adders are always F = 16 bits wide, whatever B is.
* **Registers = 15B + 2.** There are 16 phase words of B bits, but element (0,0) is always 0 and is optimized away, which leaves 15B. The amplitude bits collapse to `amp_mode`, and `valid` adds one more register.
