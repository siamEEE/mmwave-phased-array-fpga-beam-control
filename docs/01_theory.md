# 1 · Theory and model

This page follows Section III of the paper. Every number is printed by `matlab/print_summary.m` (or `make analysis`).

## 1.1 Aperture

| Parameter | Value | Where |
|---|---|---|
| Array | 4 × 4, 16 isotropic elements | `pa_params.m` (`N`) |
| Spacing | d = 5.35 mm in x and y | `pa_params.m` (`d`) |
| Frequency | f₀ = 26.543 GHz (written 26.54 GHz) | `pa_params.m` (`f0`) |
| Electrical spacing | d/λ₀ = 0.474, kd = 170.52° | derived |
| Steering | principal plane φ₀ = 0°, along the columns | `steer_phases.m` |
| Scan | θ₀ = 0°…65°, 1° step (66 commands) | `pa_params.m` (`scan_deg`) |
| Phase resolution | B = 3, 4, 5, 6 bits | `pa_params.m` (`bits`) |
| Pattern sampling | −90°…90° in 0.001° steps (180 001 points) | `pa_params.m` (`theta_deg`) |

Element (r, c) sits at x = (c − 2.5)d, y = (r − 2.5)d. Row r is the y index and column c is the x (steering) index. Element (1,1) is the bottom-left corner.

## 1.2 Array factor, Eq. (1)

$$AF(\theta,\phi)=\sum_{m=1}^{4}\sum_{n=1}^{4}A_{mn}\,e^{\,j[k(x_{mn}u+y_{mn}v)+\varphi_{mn}]},\qquad u=\sin\theta\cos\phi,\; v=\sin\theta\sin\phi$$

Implemented in `array_factor.m` as a 16 × N<sub>θ</sub> matrix product. Elements are isotropic, so the excitation is the only variable.

## 1.3 Steering, Eq. (2)

$$\Delta\varphi=-kd\sin\theta_0 = -170.52^\circ\,\sin\theta_0$$

Column n receives (n − 1)Δφ. Column 1 is the zero-phase reference (`steer_phases.m`).

## 1.4 Quantization, Eq. (3)

$$\varphi_{q}=\Delta_B\,\mathrm{round}\!\left(\frac{\varphi}{\Delta_B}\right),\qquad \Delta_B=\frac{360^\circ}{2^B}$$

`quantize_phase.m` uses MATLAB `round` (halves round away from zero). All four elements of a column share the required phase, so they also share one error ε<sub>n</sub> = φ<sub>q</sub> − φ. The first column has none.

> **Why absolute, not incremental?** Rounding Δφ once and accumulating it gives −90° at 30° for 3, 4 and 5 bits, and the same +1.86° error each time. Quantizing each absolute column phase separately is what the hardware does, and it is better.

## 1.5 Three-state taper

```
0.5 0.8 0.8 0.5
0.8 1.0 1.0 0.8        two control bits per element, selected by position only
0.8 1.0 1.0 0.8        taper efficiency  ηt = (ΣA)² / (16 ΣA²) = 0.9496  (−0.225 dB)
0.5 0.8 0.8 0.5        principal-plane column weights Ã = [0.722 1 1 0.722]
```

## 1.6 Pointing error from the column errors, Eqs. (4)–(5)

Split the error sequence into common, linear and residual parts. The common part does not change |AF|. The linear part tilts the steering ramp. The residual part changes the pattern shape.

$$\delta=\frac{\sum_n (n'-\bar n)\,\epsilon_n}{\sum_n (n'-\bar n)^2},\quad n'=0..3,\ \bar n=1.5,\ \text{denominator}=5$$

$$\sin\hat\theta=\sin\theta_0-\frac{\delta}{kd},\qquad e_\theta=\hat\theta-\theta_0$$

### Worked example: θ₀ = 30°, 4 bits

| Column | 1 | 2 | 3 | 4 |
|---|---:|---:|---:|---:|
| Required phase | 0° | −85.26° | −170.52° | −255.79° |
| 4-bit phase (22.5° steps) | 0° | −90° | −180° | −247.5° |
| Error ε | 0 | −4.74° | −9.48° | +8.29° |

δ = [(−1.5)(0) + (−0.5)(−4.74) + (0.5)(−9.48) + (1.5)(8.29)] / 5 = **+2.01°**

sin θ̂ = sin 30° − 2.01°/170.52° = 0.5 − 0.01179 → θ̂ = **29.22°**, so e<sub>θ</sub> = **−0.78°**. This is the same value as the peak of the computed array factor.

## 1.7 Why adding a bit can make things worse

The pointing error depends on the **linear fit through four errors**, not on how large they are. At 30°:

* 5 bits: ε ≈ [0, −4.7, +1.8, −3.0]°. The signs alternate and largely cancel, so e = +0.09°.
* 6 bits: ε ≈ [0, 0.9, 1.8, 2.7]°. This is an almost perfect ramp, because −85.26° lies 0.9° from a 6-bit state. The result is e = −0.34°.

With only N = 4 samples, the slope-fit denominator N(N² − 1)/12 is 5. For a 32-element steering dimension it is 2728, which gives √(2728/5) ≈ 23 times more averaging.

## 1.8 Error power: the column-aware pedestal, Eq. (6)

With σ²<sub>φ</sub> = Δ²<sub>B</sub>/12, the usual model assumes 16 independent errors:

$$\langle SLL\rangle_{16}= \frac{\sigma_\varphi^2}{N\eta_t},\quad N=16$$

In principal-plane steering a column shares one error and column 1 has none. Keeping that structure gives

$$\langle SLL\rangle_{col}\approx\sigma_\varphi^2\,\frac{\sum_{n=2}^{4}\tilde A_n^2}{\left(\sum_{n=1}^{4}\tilde A_n\right)^2}$$

which is 5.1 dB higher. The computed mean of |AF<sub>q</sub> − AF<sub>∞</sub>|², taken uniform in u and over all 66 commands, agrees with it within 0.4 dB (`paa_analysis.m`, local function `error_power`).

| | 3 bit | 4 bit | 5 bit | 6 bit |
|---|---:|---:|---:|---:|
| 16-element pedestal | −24.71 | −30.73 | −36.75 | −42.77 |
| Eq. (6) | −19.62 | −25.64 | −31.66 | −37.68 |
| Computed mean | −19.73 | −25.62 | −31.73 | −37.32 |
| Largest error lobe | −14.36 | −20.18 | −26.25 | −32.33 |

## 1.9 Pattern metrics (`pattern_metrics.m`)

* **HPBW**: width between the −3 dB points. It is NaN when the main lobe does not fall to −3 dB on both sides inside the visible region, which happens from 50° (uniform) and 48° (taper) onward.
* **PSLL**: the highest *true local maximum* outside the first nulls.
* **MSR**: same as PSLL, but it also counts the −90°/+90° boundary samples on any side that has a null. At 60° this captures the grating-lobe skirt: −3.14 dB (uniform), −2.68 dB (taper).
* **Taper advantage**: PSLL(uniform) − PSLL(taper) at the same θ₀ and B. With continuous phase it is 4.31 dB.
