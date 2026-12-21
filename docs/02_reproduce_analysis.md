# 2 · Reproduce the analysis

You can use MATLAB, GNU Octave (free) or Python. All three give the same numbers.

## 2.1 Install

| Tool | Version tested | Install |
|---|---|---|
| MATLAB | R2019b or newer, no toolboxes | – |
| GNU Octave | 8.4 | Ubuntu: `sudo apt-get install octave` · macOS: `brew install octave` · Windows: installer from octave.org |
| Python | 3.10+ with NumPy 2.x, Matplotlib 3.x | `pip install -r python/requirements.txt` |

## 2.2 Option A: MATLAB (one command)

```matlab
>> cd matlab
>> run_all
```

`run_all` does five things in order, taking about 2 minutes:

1. `paa_analysis` sweeps 66 commands × {continuous, 3, 4, 5, 6 bit} × {uniform, taper}, which is 660 patterns of 180 001 points. It writes `results/`.
2. `print_summary` prints the report shown below.
3. `check_paper_numbers` compares 110 values with the paper and prints PASS or FAIL for each.
4. `acc_width_study` compares accumulator widths of 8 to 16 bits against ideal rounding.
5. `export_golden_vectors` rewrites `vectors/`, and `make_figures` writes `results/figures/*.png`.

## 2.3 Option B: GNU Octave from a terminal

```bash
make analysis      # summary + accumulator study
make check         # 110 PASS/FAIL items; exits with status 1 if any fail
make vectors       # regenerate vectors/ (should leave git status clean)
```

or directly:

```bash
cd matlab
octave --no-gui --eval "run_all"
```

Octave may warn that the gnuplot graphics toolkit is discouraged. You can ignore this: the figures still render.

## 2.4 Option C: Python only

```bash
python python/paa_model.py        # headline numbers (Table II, error power, taper)
python python/gen_golden.py /tmp/v && diff -r /tmp/v vectors && echo identical
python python/make_figures.py     # README figures and the animation, written to docs/images/
```

## 2.5 What you should see

Top of `results/summary.txt`:

```
=== Finite-resolution beam control, 4x4 array, d = 5.35 mm, f0 = 26.543 GHz ===
d/lambda = 0.4737   kd = 170.52 deg   taper efficiency = 0.9496 (0.225 dB)
Broadside   uniform : HPBW 27.77  PSLL -11.30 dB at 50.6  first null 31.9
            taper   : HPBW 29.96  PSLL -15.61 dB at 53.4  first null 36.4
            diagonal: HPBW 30.43  PSLL -29.47 dB at 58.2
...
TABLE II               3 bit    4 bit    5 bit    6 bit
mean |e| (deg)          1.47     0.76     0.41     0.21
max  |e| (deg)          3.78     2.46     1.20     0.56
worse than B-1             -       12       13       15
same codes as B-1          -       12       11        9
```

End of `check_paper_numbers`:

```
------------------------------------------------------------------------
110 items checked, 0 failed
```

End of `acc_width_study`:

```
accumulator  8 bits :   7 / 112 mismatches
accumulator 10 bits :   3 / 112 mismatches
accumulator 12 bits :   1 / 112 mismatches
accumulator 14 bits :   0 / 112 mismatches
accumulator 16 bits :   0 / 112 mismatches
16-bit accumulator, 66 commands x 4 columns x 4 resolutions: 0 / 1056 mismatches
```

## 2.6 Output files

| File | Columns |
|---|---|
| `results/scan_sweep.csv` | excitation, θ₀, bits (`cont` = continuous), pointing error, PSLL, MSR, HPBW, peak loss |
| `results/column_phases.csv` | θ₀, bits, quantized column phases q1–q4, errors ε1–ε4 (degrees) |
| `results/summary.txt` | the full printed report |
| `vectors/golden_B*.hex` | expected FPGA outputs (see [guide 3](03_rtl_walkthrough.md#33-golden-vector-format)) |
| `vectors/beams.hex` | the 7 commands stored in the `beam_top` ROM |

## 2.7 Changing the study

All constants live in `matlab/pa_params.m` (and `python/paa_model.py`). For example, to see how the non-monotonic count depends on spacing, set `p.d = 5.0e-3`, then run `R = paa_analysis(''); print_summary(1, R)`. `check_paper_numbers` will then fail, as it should, because the aperture is no longer the paper's.
