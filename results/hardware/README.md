# Hardware results

These numbers come from Gowin EDA place-and-route and timing reports, and from board runs on a Sipeed Tang Nano 9K (GW1NR-LV9QN88PC6/I5) in September 2026. They cannot be produced by CI. Rebuild them with [guide 5](../../docs/05_fpga_and_board.md).

## Table III: controller core per resolution (`uart_top1` → `u_ctrl`)

| B | LUT | ALU | Logic cells | Utilization (of 8640) | Registers | BSRAM | DSP | f<sub>max</sub> (whole build) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3 | 96 | 154 | 250 | 2.9% | 47 | 0 | 0 | 67.5 MHz |
| 4 | 126 | 154 | 280 | 3.2% | 62 | 0 | 0 | 66.6 MHz |
| 5 | 147 | 154 | 301 | 3.5% | 77 | 0 | 0 | 66.8 MHz |
| 6 | 144 | 154 | 298 | 3.4% | 92 | 0 | 0 | 51.5 MHz |

Board clock: 27 MHz. The slowest build (B = 6) still has about 1.9× margin.

## Four-controller verification harness (`uart_top`)

| Logic | LUT | ALU | Registers | BSRAM | DSP | f<sub>max</sub> |
|---:|---:|---:|---:|---:|---:|---:|
| 1047 / 8640 | 877 | 170 | 493 | 0 | 0 | 42.22 MHz |

## Board readback

```
python hw_verify.py COM5
B=3: 726 vectors, 0 mismatches
B=4: 726 vectors, 0 mismatches
B=5: 726 vectors, 0 mismatches
B=6: 726 vectors, 0 mismatches
TOTAL: 2904 vectors, 0 mismatches -> PASS (bit-exact on hardware)   [8.8 s]
```

**Note on the vector files.** The September board run replayed the golden files that existed at that time. The files in `vectors/` were regenerated from `matlab/export_golden_vectors.m` at the paper's 5.35 mm pitch. The pitch changes only the increments sent to the board, not the controller logic. Running `host/hw_verify.py` again against this repository's vectors repeats the check with exactly these files.

## Add your own logs here

Keep the evidence next to the numbers:

* `hw_log.txt` from `hw_verify.py` (verification build)
* `hw_log_B3.txt` … `hw_log_B6.txt` (resource-table builds, optional)
* the Gowin `*.rpt.txt` (place and route) and `*.tr.html` (timing) reports for each `uart_top1` build
