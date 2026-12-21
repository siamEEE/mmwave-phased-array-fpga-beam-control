"""
paa_model.py -- NumPy mirror of the MATLAB model in ../matlab.

Same constants, same quantizer (round half away from zero, like MATLAB),
same pattern metrics. Used for the README figures and as an independent
cross-check for people without MATLAB/Octave.

    python python/paa_model.py        # prints the headline numbers (about 1 minute)
"""
import numpy as np

C0 = 299792458.0
F0 = 26.543e9                     # quoted as 26.54 GHz
D = 5.35e-3
N = 4
LAM = C0 / F0
K = 2 * np.pi / LAM
KD = K * D                        # 170.52 deg
DL = D / LAM                      # 0.474
BITS = (3, 4, 5, 6)
SCAN = np.arange(66)              # 0..65 deg
THETA = np.linspace(-90, 90, 180001)
U_AVG = np.linspace(-1, 1, 200001)
TAPER = np.array([[.5, .8, .8, .5], [.8, 1, 1, .8], [.8, 1, 1, .8], [.5, .8, .8, .5]])
UNIFORM = np.ones((4, 4))


def mround(x):
    """MATLAB-style round: halves go away from zero."""
    return np.sign(x) * np.floor(np.abs(x) + 0.5)


def steer_phases(theta0):
    return np.arange(N) * (-KD * np.sin(np.deg2rad(theta0)))


def quantize(ph, B):
    if B is None:
        return ph.copy()
    s = 2 * np.pi / 2 ** B
    return s * mround(ph / s)


def array_factor(A, ph_col, theta=THETA, phi_cut=0.0):
    c, r = np.meshgrid(np.arange(1, N + 1), np.arange(1, N + 1))
    X = (c - (N + 1) / 2) * D
    Y = (r - (N + 1) / 2) * D
    PH = np.tile(ph_col, (N, 1))
    t = np.deg2rad(theta)
    u = np.sin(t) * np.cos(np.deg2rad(phi_cut))
    v = np.sin(t) * np.sin(np.deg2rad(phi_cut))
    E = np.exp(1j * (K * (X.reshape(-1, 1) * u + Y.reshape(-1, 1) * v) + PH.reshape(-1, 1)))
    return A.reshape(-1) @ E


def metrics(AF, theta=THETA):
    mag = np.abs(AF)
    P = 20 * np.log10(mag / mag.max())
    n = len(P)
    ip = int(np.argmax(P))
    out = dict(peak=theta[ip], peak_lin=mag.max(), P=P)
    left = np.nonzero(P[:ip + 1] <= -3)[0]
    l = left[-1] if left.size else 0
    right = np.nonzero(P[ip:] <= -3)[0]
    r = ip + right[0] if right.size else n - 1
    out["hpbw"] = theta[r] - theta[l] if (l > 0 and r < n - 1) else np.nan
    c = np.nonzero(P[:ip] >= P[1:ip + 1])[0]
    l = c[-1] + 1 if c.size else 0
    c = np.nonzero(P[ip + 1:] >= P[ip:-1])[0]
    r = ip + c[0] if c.size else n - 1
    out["null_l"], out["null_r"] = theta[l], theta[r]
    reg = np.r_[np.arange(1, l), np.arange(r + 1, n - 1)].astype(int)
    loc = reg[(P[reg] > P[reg - 1]) & (P[reg] > P[reg + 1])] if reg.size else reg
    if loc.size:
        j = np.argmax(P[loc])
        out["psll"], out["psll_at"] = P[loc][j], theta[loc[j]]
    else:
        out["psll"], out["psll_at"] = np.nan, np.nan
    side = []
    if l > 0:
        side.append(np.arange(0, l + 1))
    if r < n - 1:
        side.append(np.arange(r, n))
    out["msr"] = P[np.concatenate(side)].max() if side else np.nan
    return out


def sweep():
    """Pointing error, PSLL, MSR, HPBW and peak loss for every command, resolution and taper."""
    res = {}
    for name, A in (("uniform", UNIFORM), ("taper", TAPER)):
        for t0 in SCAN:
            ph0 = steer_phases(t0)
            m0 = metrics(array_factor(A, ph0))
            for B in (None,) + BITS:
                ph = quantize(ph0, B)
                m = m0 if B is None else metrics(array_factor(A, ph))
                res[(name, int(t0), B)] = dict(
                    err=m["peak"] - t0, psll=m["psll"], msr=m["msr"], hpbw=m["hpbw"],
                    loss=20 * np.log10(m["peak_lin"] / m0["peak_lin"]),
                    ph=np.rad2deg(ph), eps=np.rad2deg(ph - ph0), P=m["P"])
    return res


def error_power(B):
    """Mean and peak quantization-error power (taper), uniform in u, all 66 commands (dB)."""
    An = TAPER.sum(0) / TAPER.sum(0).max()
    G = np.exp(1j * KD * np.arange(4)[:, None] * U_AVG[None, :])
    acc, mx = 0.0, 0.0
    for t0 in SCAN:
        ph0 = steer_phases(t0)
        w = An * (np.exp(1j * quantize(ph0, B)) - np.exp(1j * ph0))
        e2 = np.abs(w @ G) ** 2 / An.sum() ** 2
        acc += e2.mean()
        mx = max(mx, e2.max())
    return 10 * np.log10(acc / len(SCAN)), 10 * np.log10(mx)


# ---------------------------------------------------------------- RTL integer model
def steer_increment(theta0, phi0=0.0, F=16):
    t, p = np.deg2rad(theta0), np.deg2rad(phi0)
    u0, v0 = np.sin(t) * np.cos(p), np.sin(t) * np.sin(p)
    return int(mround(DL * u0 * 2 ** F)) % 2 ** F, int(mround(DL * v0 * 2 ** F)) % 2 ** F


def rtl_words(ix, iy, amp_mode, B, F=16):
    """Bit-exact model of rtl/beam_ctrl.v -> (phase_bus, amp_bus) integers."""
    ph = ap = 0
    for n in range(4):
        for m in range(4):
            k = n * 4 + m
            acc = (-(m * ix + n * iy)) % (1 << F)
            ph |= (((acc + (1 << (F - B - 1))) % (1 << F)) >> (F - B)) << (k * B)
            ap |= (((m in (0, 3)) + (n in (0, 3))) if amp_mode else 0) << (2 * k)
    return ph, ap


def golden_lines(B):
    lines = []
    for th0 in range(-60, 61):
        for ph0 in (0, 45, 90):
            for am in (0, 1):
                ix, iy = steer_increment(th0, ph0)
                p, a = rtl_words(ix, iy, am, B)
                lines.append(f"{ix:04X} {iy:04X} {am} {p:0{4 * B}X} {a:08X}")
    return lines


if __name__ == "__main__":
    res = sweep()
    print("B   mean|e|  max|e|  worse  same")
    for i, B in enumerate(BITS):
        e = np.abs([res[("uniform", t, B)]["err"] for t in SCAN])
        if i:
            prev = np.abs([res[("uniform", t, BITS[i - 1])]["err"] for t in SCAN])
            worse = int(np.sum(e > prev + 1e-9))
            same = sum(np.allclose(res[("uniform", t, B)]["ph"], res[("uniform", t, BITS[i - 1])]["ph"]) for t in SCAN)
        else:
            worse = same = "-"
        print(f"{B}   {e.mean():6.2f}  {e.max():6.2f}  {worse!s:>5}  {same!s:>4}")
    for B in BITS:
        m, x = error_power(B)
        adv = np.array([res[("uniform", t, B)]["psll"] - res[("taper", t, B)]["psll"] for t in SCAN])
        print(f"{B}-bit error power mean {m:.2f} dB, max {x:.2f} dB; taper advantage mean {adv.mean():.2f}, worst {adv.min():.2f} dB")
