"""
make_figures.py -- README figures and the animated cover image (docs/images).

    python python/make_figures.py        (about 2 minutes)

Uses the NumPy mirror in paa_model.py, so it needs only numpy + matplotlib.
The paper figures themselves come from matlab/make_figures.m.
"""
import os
import sys

import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt                      # noqa: E402
from matplotlib.animation import FuncAnimation, PillowWriter  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import paa_model as pm                               # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "images")
os.makedirs(OUT, exist_ok=True)

# Reference categorical palette, fixed order: slot 1..4 = 3, 4, 5, 6 bit
SERIES = {3: "#257de0", 4: "#f47230", 5: "#00b894", 6: "#6a4ce2"}
INK, INK2, GRID = "#191919", "#666666", "#e3e3e3"
plt.rcParams.update({
    "font.size": 11, "font.weight": "bold", "axes.labelweight": "bold",
    "axes.titleweight": "bold", "axes.edgecolor": INK2, "axes.labelcolor": INK,
    "xtick.color": INK2, "ytick.color": INK2, "text.color": INK,
    "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8,
    "axes.spines.top": False, "axes.spines.right": False,
    "legend.frameon": False, "savefig.dpi": 200, "savefig.bbox": "tight",
    "lines.linewidth": 2,
})


def save(fig, name):
    fig.savefig(os.path.join(OUT, name), facecolor="white")
    plt.close(fig)
    print("wrote", name)


print("running the 66-command sweep ...")
res = pm.sweep()
S = pm.SCAN

# ---------------------------------------------------------------- array + taper
fig, ax = plt.subplots(figsize=(4.4, 4.4))
for r in range(4):
    for c in range(4):
        w = pm.TAPER[r, c]
        ax.add_patch(plt.Rectangle((c + 0.1, r + 0.1), 0.8, 0.8, color=plt.cm.Blues(0.25 + 0.6 * (w - 0.4)), lw=0))
        ax.text(c + 0.5, r + 0.58, f"{w:.1f}", ha="center", va="center", fontsize=13,
                color="white" if w > 0.9 else INK)
        ax.text(c + 0.5, r + 0.3, f"({r + 1},{c + 1})", ha="center", va="center", fontsize=8,
                color="white" if w > 0.9 else INK2)
ax.annotate("", xy=(4.05, -0.25), xytext=(-0.05, -0.25), arrowprops=dict(arrowstyle="->", color=INK, lw=1.6))
ax.text(2, -0.5, "steering axis (columns)", ha="center", va="top")
ax.annotate("", xy=(1.5, 4.2), xytext=(0.5, 4.2), arrowprops=dict(arrowstyle="<->", color=INK2, lw=1.2))
ax.text(1, 4.3, "d = 5.35 mm", ha="center", va="bottom", fontsize=10)
ax.set_xlim(-0.2, 4.2); ax.set_ylim(-1.0, 4.7); ax.set_aspect("equal"); ax.axis("off")
save(fig, "array_taper.png")

# ---------------------------------------------------------------- broadside cuts
fig, ax = plt.subplots(figsize=(6.4, 3.4))
cuts = [("Uniform, φ = 0°", pm.UNIFORM, 0, "-", INK2), ("Taper, φ = 0°", pm.TAPER, 0, "-", SERIES[3]),
        ("Taper, φ = 45°", pm.TAPER, 45, "--", SERIES[3])]
for lab, A, cut, ls, col in cuts:
    m = pm.metrics(pm.array_factor(A, np.zeros(4), phi_cut=cut))
    ax.plot(pm.THETA, m["P"], ls, color=col, label=f"{lab}  (PSLL {m['psll']:.2f} dB)")
ax.set(xlim=(-90, 90), ylim=(-40, 1), xlabel="θ (deg)", ylabel="Normalized AF (dB)")
ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=1, fontsize=9)
save(fig, "broadside_cuts.png")

# ---------------------------------------------------------------- pointing error (the central result)
fig, (a1, a2) = plt.subplots(2, 1, figsize=(6.6, 6.0), sharex=True, gridspec_kw=dict(hspace=0.12))
a1.plot(S, np.rad2deg(-pm.KD * np.sin(np.deg2rad(S))), color=INK, lw=2.5, label="Required")
for B in pm.BITS:
    a1.step(S, [res[("uniform", t, B)]["ph"][1] for t in S], where="mid", color=SERIES[B], lw=1.6, label=f"{B} bit")
a1.set_ylabel("Column-2 phase (deg)")
a1.legend(ncol=5, fontsize=9, loc="lower left")
for B in pm.BITS:
    e = np.abs([res[("uniform", t, B)]["err"] for t in S])
    a2.plot(S, e, color=SERIES[B], lw=1.6, marker="o", ms=3, label=f"{B} bit  (mean {e.mean():.2f}°)")
a2.set(xlim=(0, 65), ylim=(0, 4), xlabel="Commanded angle θ₀ (deg)", ylabel="|Pointing error| (deg)")
a2.legend(fontsize=9, loc="upper left")
save(fig, "pointing_error.png")

# ---------------------------------------------------------------- non-monotonic counts
fig, ax = plt.subplots(figsize=(5.2, 3.2))
labs = ["3→4 bit", "4→5 bit", "5→6 bit"]
worse = []
for B in (4, 5, 6):
    e1 = np.abs([res[("uniform", t, B)]["err"] for t in S])
    e0 = np.abs([res[("uniform", t, B - 1)]["err"] for t in S])
    worse.append(int(np.sum(e1 > e0 + 1e-9)))
bars = ax.bar(labs, worse, color=[SERIES[4], SERIES[5], SERIES[6]], width=0.55)
for b, w in zip(bars, worse):
    ax.text(b.get_x() + b.get_width() / 2, w + 0.4, f"{w}  ({100 * w / 66:.0f}%)", ha="center", va="bottom")
ax.set(ylim=(0, 19), yticks=range(0, 19, 3), ylabel="Commands that get worse")
ax.grid(axis="x", visible=False)
save(fig, "nonmonotonic.png")

# ---------------------------------------------------------------- error power vs models
fig, ax = plt.subplots(figsize=(6.0, 3.6))
ind, col, mu, mx = [], [], [], []
An = pm.TAPER.sum(0) / pm.TAPER.sum(0).max()
eta = pm.TAPER.sum() ** 2 / (16 * (pm.TAPER ** 2).sum())
for B in pm.BITS:
    s2 = np.deg2rad(360 / 2 ** B) ** 2 / 12
    ind.append(10 * np.log10(s2 / (16 * eta)))
    col.append(10 * np.log10(s2 * np.sum(An[1:] ** 2) / An.sum() ** 2))
    m, x = pm.error_power(B)
    mu.append(m); mx.append(x)
b = np.array(pm.BITS)
ax.plot(b, mx, "^-", color=SERIES[4], label="Largest error lobe")
ax.plot(b, mu, "o-", color=INK, ms=8, label="Computed mean")
ax.plot(b, col, "s--", color=SERIES[3], label="Column-aware model, Eq. (6)")
ax.plot(b, ind, "d:", color=INK2, label="16-element pedestal")
ax.set(xticks=b, xlabel="Phase resolution B (bits)", ylabel="Error power (dB)")
ax.legend(fontsize=9, loc="upper right")
save(fig, "error_power.png")

# ---------------------------------------------------------------- taper advantage
fig, ax = plt.subplots(figsize=(5.6, 3.4))
mean, worst = [], []
for B in pm.BITS:
    adv = np.array([res[("uniform", t, B)]["psll"] - res[("taper", t, B)]["psll"] for t in S])
    mean.append(adv.mean()); worst.append(adv.min())
ideal = res[("uniform", 0, None)]["psll"] - res[("taper", 0, None)]["psll"]
ax.axhline(ideal, color=INK2, ls=":", lw=1.6, label=f"Continuous phase ({ideal:.2f} dB)")
ax.plot(b, mean, "o-", color=SERIES[3], ms=8, label="Mean over 0–65°")
ax.plot(b, worst, "s--", color=SERIES[4], ms=7, label="Worst case")
for B, m in zip(pm.BITS, mean):
    if B < 6:
        ax.text(B, m - 0.22, f"{100 * m / ideal:.0f}%", ha="center", va="top", fontsize=9, color=INK2)
    else:
        ax.text(B + 0.09, m, f"{100 * m / ideal:.0f}%", ha="left", va="center", fontsize=9, color=INK2)
ax.set(xticks=b, xlim=(2.8, 6.45), ylim=(0, 5), xlabel="Phase resolution B (bits)", ylabel="Taper advantage (dB)")
ax.legend(fontsize=9, loc="lower right")
save(fig, "taper_advantage.png")

# ---------------------------------------------------------------- tapered patterns at 30 and 45 deg
fig, axs = plt.subplots(1, 2, figsize=(9.6, 3.4), sharey=True, gridspec_kw=dict(wspace=0.08))
for ax, t0 in zip(axs, (30, 45)):
    ax.plot(pm.THETA, res[("taper", t0, None)]["P"], color=INK, lw=2.4, label="Continuous")
    for B in (3, 4, 6):
        ax.plot(pm.THETA, res[("taper", t0, B)]["P"], color=SERIES[B], lw=1.5, label=f"{B} bit")
    ax.set(xlim=(-90, 90), ylim=(-35, 1), xlabel="θ (deg)", title=f"θ₀ = {t0}°")
axs[0].set_ylabel("Normalized AF (dB)")
axs[0].legend(fontsize=9, loc="lower left")
save(fig, "tapered_patterns.png")

# ---------------------------------------------------------------- animated cover
print("rendering the animation ...")
th = np.linspace(-90, 90, 1801)
frames = list(range(0, 66)) + list(range(64, 0, -1))
err3 = np.abs([res[("uniform", t, 3)]["err"] for t in S])
err6 = np.abs([res[("uniform", t, 6)]["err"] for t in S])

fig = plt.figure(figsize=(9.2, 4.1))
gs = fig.add_gridspec(1, 2, width_ratios=[1.35, 1], wspace=0.25, left=0.08, right=0.98, top=0.88, bottom=0.27)
ax = fig.add_subplot(gs[0]); bx = fig.add_subplot(gs[1])
lc, = ax.plot([], [], color=INK, lw=2.4, label="Continuous phase")
l3, = ax.plot([], [], color=SERIES[3], lw=1.8, label="3-bit control")
l6, = ax.plot([], [], color=SERIES[6], lw=1.8, ls="--", label="6-bit control")
cmd = ax.axvline(0, color=INK2, lw=1, ls=":")
ax.set(xlim=(-90, 90), ylim=(-30, 1), xlabel="θ (deg)", ylabel="Normalized AF (dB)")
ttl = ax.set_title("")
bx.plot(S, err3, color=SERIES[3], lw=1.6, label="3 bit")
bx.plot(S, err6, color=SERIES[6], lw=1.6, label="6 bit")
d3, = bx.plot([], [], "o", color=SERIES[3], ms=8, mec="white", mew=1.5)
d6, = bx.plot([], [], "o", color=SERIES[6], ms=8, mec="white", mew=1.5)
bx.set(xlim=(0, 65), ylim=(0, 4), xlabel="Commanded θ₀ (deg)", ylabel="|Pointing error| (deg)")
fig.legend(handles=[lc, l3, l6], loc="lower center", ncol=3, fontsize=9)


def draw(t0):
    ph0 = pm.steer_phases(t0)
    for line, B in ((lc, None), (l3, 3), (l6, 6)):
        m = pm.metrics(pm.array_factor(pm.TAPER, pm.quantize(ph0, B), theta=th), theta=th)
        line.set_data(th, m["P"])
    cmd.set_xdata([t0, t0])
    d3.set_data([t0], [err3[t0]]); d6.set_data([t0], [err6[t0]])
    ttl.set_text(f"Commanded θ₀ = {t0}°   |   3-bit error {err3[t0]:.2f}°")
    return lc, l3, l6, cmd, d3, d6, ttl


anim = FuncAnimation(fig, draw, frames=frames, blit=False)
raw = os.path.join(OUT, "_raw.gif")
anim.save(raw, writer=PillowWriter(fps=12), dpi=85, savefig_kwargs=dict(facecolor="white"))
plt.close(fig)
# shrink with an optimised palette if ffmpeg is available
gif = os.path.join(OUT, "beam_steering.gif")
if os.system(f'ffmpeg -loglevel error -y -i "{raw}" -vf "split[a][b];[a]palettegen=max_colors=48:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" "{gif}"') == 0:
    os.remove(raw)
else:
    os.replace(raw, gif)
print("wrote beam_steering.gif")
