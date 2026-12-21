"""
gen_golden.py -- write golden_B3..B6.hex and beams.hex with the Python integer model.
Produces byte-identical files to matlab/export_golden_vectors.m (CI checks this).

    python python/gen_golden.py [outdir]      (default: ../vectors)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paa_model import BITS, golden_lines, steer_increment  # noqa: E402

out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "vectors")
os.makedirs(out, exist_ok=True)
for B in BITS:
    with open(os.path.join(out, f"golden_B{B}.hex"), "w") as f:
        f.write("\n".join(golden_lines(B)) + "\n")
with open(os.path.join(out, "beams.hex"), "w") as f:
    for t in (0, 30, -30, 45, -45, 60, -60):
        ix, iy = steer_increment(t)
        f.write(f"1{ix:04X}{iy:04X}\n")
print(f"golden vectors written to {out}")
