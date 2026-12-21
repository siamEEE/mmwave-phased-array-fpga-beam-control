# 6 · Paper ↔ code map

Each row gives a claim in the paper, the code that produces it, and the value printed by this repository. All rows are checked automatically by `matlab/check_paper_numbers.m`, except the hardware rows, which come from Gowin EDA and the board.

## Section III: Methodology

| Claim | Code | Value |
|---|---|---|
| d/λ₀ = 0.474 at 26.54 GHz | `pa_params.m` | 0.4737 |
| Δφ = −170.52° sin θ₀ (Eq. 2) | `steer_phases.m` | kd = 170.52° |
| Taper efficiency 0.9496, 0.225 dB | `paa_analysis.m` §1 | 0.9496, 0.225 dB |
| Column taper [0.722, 1, 1, 0.722] | `paa_analysis.m` §1 | `R.col_taper` |
| Slope fit, denominator 5 (Eq. 4) | `paa_analysis.m` → `slope_fit` | 5 |
| Rounding at the output = Eq. (3), one adder and a shift | `rtl/beam_ctrl.v`, `matlab/rtl_model.m` | 0 / 1056 vs. ideal (`acc_width_study.m`) |

## Section IV: Results

| Claim | Code | Value |
|---|---|---|
| Uniform HPBW 27.77°, PSLL −11.30 dB | `paa_analysis.m` §1 | 27.77°, −11.30 dB |
| Taper PSLL −15.61 dB (+4.31 dB), HPBW 29.96° | §1 | −15.61 dB, 29.96° |
| HPBW undefined from 50° (uniform) / 48° (taper) | §2 | 50°, 48° |
| MSR at 60°: −3.14 / −2.68 dB | §2 | −3.14, −2.68 dB |
| Nulls ±31.9° / ±36.4°, sidelobes ±50.6° / ±53.4° | §1 | same |
| Diagonal: PSLL −29.47 dB at ±58.2°, HPBW 30.43° | §1 | same |
| 30°, 4 bit: δ = +2.01°, θ̂ = 29.22°, e = −0.78° | §3 | same; AF peak −0.78° |
| Incremental rounding gives +1.86° at 3, 4, 5 bits | §3 | +1.86° × 3 |
| Mean \|e\| 1.47 / 0.76 / 0.41 / 0.21° | Table II block | same |
| Max \|e\| 3.78 / 2.46 / 1.20 / 0.56°, at 60° or 65° | Table II block | at 60, 65, 65, 60° |
| Worst peak loss 0.20 / 0.05 / 0.01 / < 0.01 dB | Table II block | 0.202 / 0.050 / 0.013 / 0.003 dB |
| Worse than B−1: 12 / 13 / 15 commands | Table II block | same |
| Same codes as B−1: 12 / 11 / 9 | Table II block | same |
| 3-bit plateaus −45° (7.6°–23.3°), −90° (23.3°–41.3°) | 3-bit block | 7.6°, 23.3°, 41.3° |
| 3-bit step change up to 2.2°; mean 1.20° (0–44°) vs. 2.03° (45–65°) | 3-bit block | 2.22°, 1.20°, 2.03° |
| 5-bit at 30°: +0.09°; 6-bit: −0.34°; 32°: all B give −0.14° | §3 | same |
| HPBW/2^B: error reaches at most 67–73% of it (0–49°) | §5 | 67.4 – 72.5% |
| Pooled RMS 12.83 / 6.50 / 3.21 / 1.70°, within 5% of Δ/√12, up to 1.39× per command | §5 | same |
| 16-element pedestal −24.71 … −42.77 dB | §6 | same |
| Eq. (6): −19.62 … −37.68 dB, 5.1 dB above | §6 | same, 5.09 dB |
| Computed mean error power −19.74 / −25.63 / −31.73 / −37.31 dB | §6, `error_power` | −19.73 / −25.62 / −31.73 / −37.32 dB (see note) |
| Largest error lobes −14.36 … −32.33 dB; 10.3–10.6 dB above the pedestal | §6 | same; 10.35–10.55 dB |
| Taper PSLL at 30°: −15.61 / −13.60 / −13.90 / −15.61 dB | §7 | same |
| Taper PSLL at 45°: −9.94 / −12.43 / −13.90 / −14.73 dB | §7 | same |
| Mean taper advantage 2.93 / 3.71 / 3.85 / 4.06 dB = 68 / 86 / 89 / 94% | §7 | same |
| Worst advantage 2.06 / 2.92 / 1.62 / 3.89 dB; 5-bit worst at 18° | §7 | same |
| 18°, 5 bit: ε = [0, −3.56, +4.14, +0.58]°, PSLL −13.90 / −12.29 dB | §7 | same |
| Accumulator 8 / 10 / 12 bits → 7 / 3 / 1 mismatches, 14 and 16 → 0 | `acc_width_study.m` | same |

**Note on the error-power mean.** This repository averages |AF<sub>q</sub> − AF<sub>∞</sub>|² uniformly in u = sin θ over the visible region, which is the quantity Eq. (6) predicts. Its values differ from the printed ones by at most 0.01 dB, most likely because of the angular grid used for the camera-ready run. The conclusion is unchanged: Eq. (6) agrees within 0.4 dB and the 16-element pedestal is 5.1 dB low.

## Section IV: FPGA implementation (Table III)

| Claim | Source | Value |
|---|---|---|
| 250–301 logic cells, 2.9–3.5% of the device | Gowin P&R report, `uart_top1` → `u_ctrl` | see `results/hardware/README.md` |
| ALU constant at 154; registers 47 → 92 (15 per added bit) | same | 15B + 2 |
| f<sub>max</sub> 67.5 / 66.6 / 66.8 / 51.5 MHz | Gowin timing report, full build | same |
| 0 BSRAM, 0 DSP | same | same |
| 726/726 per build, 2904 total, in RTL simulation | `make sim` | reproduced by CI |
| 2904/2904 through board UART readback | `host/hw_verify.py` on `uart_top` | board log, September 2026 |

## Section V: Discussion

| Claim | Code | Value |
|---|---|---|
| N(N²−1)/12 = 5 (N = 4), 2728 (N = 32), √(2728/5) ≈ 23 | `paa_analysis.m` §8 | 5, 2728, 23.4 |
