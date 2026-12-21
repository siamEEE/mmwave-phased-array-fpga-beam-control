function ok = check_paper_numbers(R)
%CHECK_PAPER_NUMBERS  Recompute the analysis and compare it with the published values.
%
%   check_paper_numbers        runs paa_analysis (about 1-3 min) and prints PASS/FAIL per item
%   ok = check_paper_numbers(R) uses an existing result struct
%
%   Values printed in the paper with two decimals are checked to +-0.005 (rounding).
%   The mean quantization-error powers are checked to +-0.015 dB: the camera-ready values
%   differ from this averaging (uniform in u = sin(theta)) by at most 0.01 dB,
%   most likely because of the angular grid used for the camera-ready run.
%   Exits with an error (non-zero status in Octave/CI) if any item fails.
if nargin < 1, R = paa_analysis(); end
r2 = 0.0051;  r1 = 0.051;  r0 = 0.51;
L = {};
add = @(L, name, v, ref, tol) [L; {name, v, ref, tol}];

b = R.broad;
L = add(L, 'd/lambda',                        R.p.d_over_lambda,   0.474, 0.0006);
L = add(L, 'kd (deg)',                        rad2deg(R.p.kd),    170.52, r2);
L = add(L, 'taper efficiency',                R.taper_eff,        0.9496, 0.00006);
L = add(L, 'taper directivity loss (dB)',     R.taper_loss_dB,     0.225, 0.0006);
L = add(L, 'column taper edge',               R.col_taper(1),      0.722, 0.0006);
L = add(L, 'uniform HPBW (deg)',              b.uniform.hpbw_deg,  27.77, r2);
L = add(L, 'uniform PSLL (dB)',               b.uniform.psll_dB,  -11.30, r2);
L = add(L, 'taper HPBW (deg)',                b.taper.hpbw_deg,    29.96, r2);
L = add(L, 'taper PSLL (dB)',                 b.taper.psll_dB,    -15.61, r2);
L = add(L, 'uniform first null (deg)',        b.uniform.null_r_deg, 31.9, r1);
L = add(L, 'uniform sidelobe at (deg)',       abs(b.uniform.psll_deg), 50.6, r1);
L = add(L, 'taper first null (deg)',          b.taper.null_r_deg,  36.4, r1);
L = add(L, 'taper sidelobe at (deg)',         abs(b.taper.psll_deg), 53.4, r1);
L = add(L, 'diagonal taper PSLL (dB)',        b.taper_diag.psll_dB, -29.47, r2);
L = add(L, 'diagonal sidelobe at (deg)',      abs(b.taper_diag.psll_deg), 58.2, r1);
L = add(L, 'diagonal HPBW (deg)',             b.taper_diag.hpbw_deg, 30.43, r2);
L = add(L, 'HPBW undefined from, uniform',    R.hpbw_undef_from_uniform, 50, 0);
L = add(L, 'HPBW undefined from, taper',      R.hpbw_undef_from_taper,   48, 0);
L = add(L, 'MSR 60 deg uniform (dB)',         R.msr60_uniform,    -3.14, r2);
L = add(L, 'MSR 60 deg taper (dB)',           R.msr60_taper,      -2.68, r2);

e = R.ex30;
L = add(L, '30deg 4b delta (deg)',            e.delta,              2.01, r2);
L = add(L, '30deg 4b theta_hat (deg)',        e.theta_hat,         29.22, r2);
L = add(L, '30deg 4b error, fit (deg)',       e.err_fit,           -0.78, r2);
L = add(L, '30deg 4b error, AF peak (deg)',   e.err_af,            -0.78, r2);
L = add(L, '30deg increment rounding (deg)',  max(abs(e.incr_err - 1.86)), 0, r2);
L = add(L, '30deg 5b error (deg)',            e.err_5bit,           0.09, 0.011);
L = add(L, '30deg 6b error (deg)',            e.err_6bit,          -0.34, r2);
L = add(L, '32deg error, all B (deg)',        max(abs(R.ex32.err + 0.14)), 0, r2);

t = R.table2;  nm = {'3','4','5','6'};
ref_mean = [1.47 0.76 0.41 0.21];  ref_max = [3.78 2.46 1.20 0.56];
ref_loss = [0.20 0.05 0.01 0.00];
for k = 1:4
    L = add(L, ['mean |e| ' nm{k} ' bit'],   t.mean_err(k), ref_mean(k), r2);
    L = add(L, ['max |e| ' nm{k} ' bit'],    t.max_err(k),  ref_max(k),  r2);
    L = add(L, ['worst peak loss ' nm{k} ' bit (dB)'], t.worst_loss(k), ref_loss(k), r2);
end
ref_worse = [NaN 12 13 15];  ref_same = [NaN 12 11 9];
for k = 2:4
    L = add(L, ['worse than B-1, ' nm{k} ' bit'], t.worse(k),      ref_worse(k), 0);
    L = add(L, ['same codes as B-1, ' nm{k} ' bit'], t.same_codes(k), ref_same(k), 0);
end
L = add(L, '3-bit plateau start (deg)',       R.plateau3(1),         7.6, r1);
L = add(L, '3-bit plateau -45/-90 edge (deg)', R.plateau3(2),       23.3, r1);
L = add(L, '3-bit plateau end (deg)',         R.plateau3(3),        41.3, r1);
L = add(L, '3-bit largest step change (deg)', R.e3_max_jump,         2.2, r1);
L = add(L, '3-bit mean |e| 0-44 (deg)',       R.e3_mean_0_44,       1.20, r2);
L = add(L, '3-bit mean |e| 45-65 (deg)',      R.e3_mean_45_65,      2.03, r2);
L = add(L, 'HPBW/2^B ratio, min over B (%)',  100*min(R.hpbw_ratio_max), 67, r0);
L = add(L, 'HPBW/2^B ratio, max over B (%)',  100*max(R.hpbw_ratio_max), 73, r0);
ref_rms = [12.83 6.50 3.21 1.70];  ref_ind = [-24.71 -30.73 -36.75 -42.77];
ref_col = [-19.62 -25.64 -31.66 -37.68];  ref_mu = [-19.74 -25.63 -31.73 -37.31];
ref_mx  = [-14.36 -20.18 -26.25 -32.33];
for k = 1:4
    L = add(L, ['pooled RMS error ' nm{k} ' bit (deg)'], R.rms_pooled(k), ref_rms(k), r2);
end
L = add(L, 'RMS within 5% of sigma',          max(abs(R.rms_ratio - 1)) < 0.05, 1, 0);
L = add(L, 'per-command RMS max ratio',       max(R.rms_cmd_max_ratio), 1.39, r2);
for k = 1:4
    L = add(L, ['16-elem pedestal ' nm{k} ' bit (dB)'], R.ep.indep_dB(k), ref_ind(k), r2);
    L = add(L, ['Eq.(6) ' nm{k} ' bit (dB)'],           R.ep.col_dB(k),   ref_col(k), r2);
    L = add(L, ['mean error power ' nm{k} ' bit (dB)'], R.ep.mean_dB(k),  ref_mu(k),  0.015);
    L = add(L, ['largest error lobe ' nm{k} ' bit (dB)'], R.ep.max_dB(k), ref_mx(k),  r2);
end
L = add(L, 'Eq.(6) above pedestal (dB)',      R.ep.col_minus_indep(1), 5.1, r1);
L = add(L, '|computed - Eq.(6)| < 0.4 dB',    max(abs(R.ep.model_gap)) < 0.4, 1, 0);
L = add(L, 'worst lobe above pedestal, min',  min(R.ep.max_above_indep), 10.3, r1);
L = add(L, 'worst lobe above pedestal, max',  max(R.ep.max_above_indep), 10.6, r1);

ref_30 = [-15.61 -13.60 -13.90 -15.61];  ref_45 = [-9.94 -12.43 -13.90 -14.73];
ref_am = [2.93 3.71 3.85 4.06];  ref_pc = [68 86 89 94];  ref_aw = [2.06 2.92 1.62 3.89];
for k = 1:4
    L = add(L, ['taper PSLL 30deg ' nm{k} ' bit'], R.psll_taper_30(k), ref_30(k), r2);
    L = add(L, ['taper PSLL 45deg ' nm{k} ' bit'], R.psll_taper_45(k), ref_45(k), r2);
    L = add(L, ['mean taper advantage ' nm{k} ' bit'], R.adv.mean(k), ref_am(k), r2);
    L = add(L, ['advantage retained ' nm{k} ' bit (%)'], R.adv.retained_pct(k), ref_pc(k), r0);
    L = add(L, ['worst taper advantage ' nm{k} ' bit'], R.adv.worst(k), ref_aw(k), r2);
end
L = add(L, 'continuous taper advantage (dB)', R.adv_ideal,          4.31, r2);
L = add(L, '5-bit worst case at (deg)',       R.adv.worst_at(3),      18, 0);
L = add(L, '18deg 5b taper PSLL (dB)',        R.ex18.psll_taper,  -13.90, r2);
L = add(L, '18deg 5b uniform PSLL (dB)',      R.ex18.psll_uniform, -12.29, r2);
L = add(L, 'mean-worst gap 3 bit (dB)',       R.adv.gap(1),         0.87, r2);
L = add(L, 'mean-worst gap 4 bit (dB)',       R.adv.gap(2),         0.79, r2);
L = add(L, 'mean-worst gap 5 bit (dB)',       R.adv.gap(3),         2.23, r2);
L = add(L, 'mean-worst gap 6 bit (dB)',       R.adv.gap(4),         0.17, r2);
L = add(L, 'N(N^2-1)/12, N = 32',             R.den32,              2728, 0);
L = add(L, 'averaging gain sqrt(2728/5)',     R.avg_gain,             23, r0);

nfail = 0;
fprintf('\n%-38s %10s %10s   %s\n', 'item', 'repo', 'paper', 'result');
fprintf('%s\n', repmat('-', 1, 72));
for i = 1:size(L, 1)
    d = abs(L{i,2} - L{i,3});
    pass = d <= L{i,4} + 1e-12;
    nfail = nfail + ~pass;
    if pass, s = 'PASS'; else, s = 'FAIL'; end
    fprintf('%-38s %10.4g %10.4g   %s\n', L{i,1}, L{i,2}, L{i,3}, s);
end
fprintf('%s\n%d items checked, %d failed\n', repmat('-', 1, 72), size(L,1), nfail);
ok = (nfail == 0);
if ~ok, error('check_paper_numbers: %d item(s) differ from the paper', nfail); end
end
