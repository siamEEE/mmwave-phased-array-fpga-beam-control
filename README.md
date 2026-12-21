<div align="center">

# Finite-Resolution Beam Control for a 4×4 mmWave Phased Array

**Small-aperture phase-quantization effects, a column-aware error model, and a bit-exact FPGA controller on a Tang Nano 9K**

[![verify](https://github.com/siamEEE/mmwave-phased-array-fpga-beam-control/actions/workflows/verify.yml/badge.svg)](https://github.com/siamEEE/mmwave-phased-array-fpga-beam-control/actions/workflows/verify.yml)
![MATLAB | Octave](https://img.shields.io/badge/MATLAB%20%7C%20Octave-analysis-0076A8)
![Verilog](https://img.shields.io/badge/Verilog-RTL-555555)
![FPGA](https://img.shields.io/badge/FPGA-GW1NR--9%20(Tang%20Nano%209K)-2E7D32)
![Conference](https://img.shields.io/badge/ICREST-2027-6A4CE2)
![License: MIT](https://img.shields.io/badge/license-MIT-lightgrey)

<img src="docs/images/beam_steering.gif" width="820" alt="Tapered 4x4 array pattern steered from 0 to 65 degrees with continuous, 3-bit and 6-bit phase control, next to the pointing error of every command">

*The beam steered from 0° to 65°. Continuous phase is compared with 3-bit and 6-bit control, and the right panel shows the pointing error of every command.*

</div>

---

This repository holds the code and data behind the ICREST 2027 paper
**"Finite-Resolution Beam Control for a 4×4 Millimeter-Wave Phased Array: Small-Aperture Quantization Effects and FPGA Implementation."**
It has three parts:

| Part | What it contains | How it is checked |
|---|---|---|
| **Analysis** (`matlab/`) | Array-factor model, 66-command scan, 3–6-bit quantization, column-aware error model (Eq. 6), taper study | `check_paper_numbers.m` recomputes **110 published numbers** and fails if any differs |
| **Hardware** (`rtl/`) | Parameterized beam-controller core, board wrapper, UART test harness for the GW1NR-9 | **2904 / 2904** golden vectors bit-exact in Icarus Verilog, through the UART harness, and on the board |
| **Glue** (`vectors/`, `host/`, `python/`) | Golden vectors produced by MATLAB, a host replay script, and a NumPy mirror of the model | MATLAB and Python write **byte-identical** vector files |

Every number in the paper can be regenerated from this repository with free tools (GNU Octave, Icarus Verilog, Python). The [verify workflow](.github/workflows/verify.yml) runs all of it on every push.

## Key results

| Quantity | 3 bit | 4 bit | 5 bit | 6 bit |
|---|:-:|:-:|:-:|:-:|
| Phase step | 45° | 22.5° | 11.25° | 5.625° |
| Mean \|pointing error\| over 66 commands | 1.47° | 0.76° | 0.41° | 0.21° |
| Max \|pointing error\| | 3.78° | 2.46° | 1.20° | 0.56° |
| Commands that get **worse** with one more bit | – | 12 (18%) | 13 (20%) | 15 (23%) |
| Mean quantization-error power, Eq. (6) model | −19.62 dB | −25.64 dB | −31.66 dB | −37.68 dB |
| Mean quantization-error power, computed† | −19.74 dB | −25.63 dB | −31.73 dB | −37.31 dB |
| Taper sidelobe advantage retained | 68% | 86% | 89% | 94% |
| FPGA logic cells (GW1NR-9) | 250 (2.9%) | 280 (3.2%) | 301 (3.5%) | 298 (3.4%) |
| f<sub>max</sub> | 67.5 MHz | 66.6 MHz | 66.8 MHz | 51.5 MHz |
| Verification vectors matched (RTL sim + board) | 726/726 | 726/726 | 726/726 | 726/726 |

<sub>† Published values. This repository recomputes −19.73, −25.62, −31.73 and −37.32 dB. The difference of at most 0.01 dB most likely comes from the angular averaging grid. `check_paper_numbers.m` shows both values side by side. Every other number matches to the printed precision.</sub>

Three findings stand out:

1. **Adding a bit does not always help.** The beam direction depends on the *linear part* of only four column errors, not on their size. For 18–23% of commands, one extra bit gives a larger pointing error.
2. **The textbook sidelobe pedestal is about 5 dB too optimistic here.** It assumes 16 independent errors, but in principal-plane steering the four elements of a column share one error. The column-aware form (Eq. 6) predicts the computed error power within 0.4 dB.
3. **The controller is cheap.** It needs no multipliers, no DSP blocks and no block RAM. Going from 3 to 6 bits costs 15 flip-flops per extra bit.

<table>
<tr>
<td width="50%"><img src="docs/images/pointing_error.png" alt="Quantized column-2 phase and pointing-error magnitude over the scan"><br><sub><b>Quantized phase and pointing error over the 0–65° scan</b> (paper Fig. 4)</sub></td>
<td width="50%"><img src="docs/images/error_power.png" alt="Error power: 16-element pedestal, column-aware model, computed mean, largest lobe"><br><sub><b>Column-aware model vs. the 16-element pedestal</b> (paper Eq. 6)</sub></td>
</tr>
<tr>
<td><img src="docs/images/taper_advantage.png" alt="Mean and worst-case taper advantage"><br><sub><b>Sidelobe benefit of the three-state taper under quantization</b> (paper Fig. 6)</sub></td>
<td><img src="docs/images/nonmonotonic.png" alt="Number of commands whose pointing error increases with one more bit"><br><sub><b>Non-monotonic commands between neighbouring resolutions</b> (paper Table II)</sub></td>
</tr>
<tr>
<td><img src="docs/images/array_taper.png" width="88%" alt="4x4 array indexing and three-state amplitude taper"><br><sub><b>Array indexing and amplitude states</b> (paper Fig. 1)</sub></td>
<td><img src="docs/images/broadside_cuts.png" alt="Broadside cuts for uniform and tapered excitation"><br><sub><b>Broadside reference patterns</b> (paper Fig. 3)</sub></td>
</tr>
</table>

## How it fits together

```mermaid
flowchart LR
    subgraph A["Analysis (MATLAB / Octave)"]
        P[pa_params.m<br/>d = 5.35 mm, f0 = 26.543 GHz] --> M[paa_analysis.m<br/>array factor, 66 commands, B = 3..6]
        M --> C[check_paper_numbers.m<br/>110 items vs. the paper]
        P --> G[export_golden_vectors.m<br/>bit-exact integer model]
    end
    G -->|golden_B3..B6.hex<br/>726 vectors each| T1
    G --> T2
    G --> HV
    subgraph H["Hardware (Verilog)"]
        CORE[beam_ctrl.v<br/>16-bit accumulator<br/>round-half-up to B bits]
        T1[tb_beam_ctrl.v<br/>Icarus] --> CORE
        T2[tb_uart_top.v<br/>Icarus] --> U[uart_top.v<br/>4 controllers + UART] --> CORE
    end
    HV[host/hw_verify.py] -->|115200 baud| BOARD[Tang Nano 9K<br/>GW1NR-9, 27 MHz]
    BOARD -->|16-byte readback| HV
```

```mermaid
flowchart LR
    I["inc_x (signed 16-bit turns)<br/>= round(2^16 · d/λ · sin θ0)"] --> ACC["acc = −(m · inc_x + n · inc_y)<br/>mod 2^16  (free 2π wrap)"]
    ACC --> R["+ 2^(15−B)<br/>(half an output step)"]
    R --> TOP["keep top B bits<br/>= phase code"]
    POS["row / column index"] --> AMP["2-bit amplitude class<br/>0 centre · 1 edge · 2 corner"]
    TOP --> REG["output registers<br/>16 × B phase + 16 × 2 amp"]
    AMP --> REG
```

## Quick start

Everything below runs on Linux, macOS or WSL with free tools.

```bash
git clone https://github.com/siamEEE/mmwave-phased-array-fpga-beam-control
cd mmwave-phased-array-fpga-beam-control

# tools (Ubuntu/Debian; see docs/02 for Windows and macOS)
sudo apt-get install -y iverilog octave python3-pip
pip install -r python/requirements.txt -r host/requirements.txt

make sim       # RTL: 4 x 726 vectors, board wrapper frames, both UART harnesses   (~20 s)
make check     # analysis: 110 paper numbers, PASS/FAIL each                      (~2 min)
make mock      # host script against a software FPGA (no board needed)
```

In MATLAB, the whole analysis is one command:

```matlab
>> cd matlab
>> run_all        % checks every number, writes results/, vectors/ and the figures
```

Expected tail of `make sim`:

```
B=3: 726 vectors, 0 mismatches -> PASS (bit-exact)
B=4: 726 vectors, 0 mismatches -> PASS (bit-exact)
B=5: 726 vectors, 0 mismatches -> PASS (bit-exact)
B=6: 726 vectors, 0 mismatches -> PASS (bit-exact)
2904 vectors over UART, 0 mismatches -> PASS
```

## Step-by-step guides

| # | Guide | You will |
|---|---|---|
| 1 | [Theory and model](docs/01_theory.md) | follow Eqs. (1)–(6) with the worked 30° example |
| 2 | [Reproduce the analysis](docs/02_reproduce_analysis.md) | run the MATLAB/Octave/Python model and read every output file |
| 3 | [RTL walkthrough](docs/03_rtl_walkthrough.md) | trace one beam through `beam_ctrl.v`, bit by bit |
| 4 | [Simulation](docs/04_simulation.md) | run every testbench in Icarus Verilog, including a deliberate failure |
| 5 | [FPGA build and board test](docs/05_fpga_and_board.md) | build in Gowin EDA, program the Tang Nano 9K, replay 2904 vectors over UART |
| 6 | [Paper ↔ code map](docs/06_paper_to_code.md) | find the file, function and expected value behind every claim |

## Repository layout

```
├── matlab/                 analysis (MATLAB R2019b+ or GNU Octave 6+, no toolboxes)
│   ├── run_all.m           one command: check, results, vectors, figures
│   ├── pa_params.m         every constant in one place
│   ├── array_factor.m      Eq. (1)            steer_phases.m     Eq. (2)
│   ├── quantize_phase.m    Eq. (3)            pattern_metrics.m  HPBW, PSLL, MSR, nulls
│   ├── paa_analysis.m      full study -> results/*.csv, results/summary.txt
│   ├── check_paper_numbers.m   110 published values, PASS/FAIL
│   ├── rtl_model.m         bit-exact model of beam_ctrl.v
│   ├── export_golden_vectors.m  vectors/golden_B*.hex, vectors/beams.hex
│   ├── acc_width_study.m   accumulator width vs. mismatches
│   └── make_figures.m      paper figures (PNG)
├── rtl/                    synthesizable Verilog
│   ├── beam_ctrl.v         the controller core (N, F, B parameters)
│   ├── beam_top.v          board demo: button -> 7-beam ROM -> serial frame
│   ├── uart_top.v          test harness: 4 controllers (B = 3..6) + UART
│   ├── uart_top1.v         1 controller + UART, used for the resource table
│   └── uart_rx.v, uart_tx.v
├── sim/                    self-checking testbenches (Icarus Verilog)
├── constraints/            Tang Nano 9K pins (.cst) and 27 MHz clock (.sdc)
├── vectors/                golden vectors (726 per resolution) and the 7-beam ROM
├── host/                   hw_verify.py (board replay) and a mock-FPGA self-test
├── python/                 NumPy mirror of the model, vector generator, README figures
├── results/                reference outputs: scan_sweep.csv, column_phases.csv, summary.txt
├── docs/                   step-by-step guides and figures
└── Makefile                make sim | check | analysis | vectors | figures | mock
```

## What is and is not claimed

The analysis uses **isotropic elements** at a single frequency (26.54 GHz) with **ideal phase shifters and attenuators**. Mutual coupling, embedded element patterns, beam squint and analog control errors are outside the model. The board test verifies the **digital control path**: the words the FPGA would send to external phase shifters and attenuators. No RF hardware was connected. These limits are stated in Section V of the paper and are not hidden here.

The antenna geometry (probe-fed patch on Rogers RT/duroid 5880, designed in CST Studio Suite) only sets the element spacing. No full-wave results are used in the paper.

## Citation

```bibtex
@inproceedings{icrest2027_finite_resolution_beam_control,
  title     = {Finite-Resolution Beam Control for a 4x4 Millimeter-Wave Phased Array:
               Small-Aperture Quantization Effects and FPGA Implementation},
  author    = {Mahtab, Juhaer and Rahman, Muntasir and Hossain, Tamim},
  booktitle = {2027 5th International Conference on Robotics, Electrical and
               Signal Processing Techniques (ICREST)},
  address   = {Dhaka, Bangladesh},
  year      = {2027}
}
```

The paper itself is not included in this repository. It will be available through IEEE Xplore after the conference.

## License

Code is released under the [MIT License](LICENSE).
