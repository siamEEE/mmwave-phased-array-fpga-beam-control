function print_summary(fid, R)
%PRINT_SUMMARY  Human-readable report of paa_analysis results (fid = 1 for the screen).
p = R.p;  bits = p.bits;
f = @(varargin) fprintf(fid, varargin{:});
f('=== Finite-resolution beam control, 4x4 array, d = %.2f mm, f0 = %.3f GHz ===\n', p.d*1e3, p.f0/1e9);
f('d/lambda = %.4f   kd = %.2f deg   taper efficiency = %.4f (%.3f dB)\n', ...
  p.d_over_lambda, rad2deg(p.kd), R.taper_eff, R.taper_loss_dB);
f('column taper = [%s]\n\n', sprintf('%.3f ', R.col_taper));
b = R.broad;
f('Broadside   uniform : HPBW %.2f  PSLL %.2f dB at %.1f  first null %.1f\n', b.uniform.hpbw_deg, b.uniform.psll_dB, abs(b.uniform.psll_deg), abs(b.uniform.null_r_deg));
f('            taper   : HPBW %.2f  PSLL %.2f dB at %.1f  first null %.1f\n', b.taper.hpbw_deg, b.taper.psll_dB, abs(b.taper.psll_deg), abs(b.taper.null_r_deg));
f('            diagonal: HPBW %.2f  PSLL %.2f dB at %.1f\n', b.taper_diag.hpbw_deg, b.taper_diag.psll_dB, abs(b.taper_diag.psll_deg));
f('HPBW undefined from %d deg (uniform), %d deg (taper); MSR at 60 deg %.2f / %.2f dB\n\n', ...
  R.hpbw_undef_from_uniform, R.hpbw_undef_from_taper, R.msr60_uniform, R.msr60_taper);

e = R.ex30;
f('30 deg, 4 bit: required [%s] -> quantised [%s] deg\n', sprintf('%.2f ', e.required), sprintf('%.1f ', e.quant));
f('  errors [%s]  delta = %+.2f  theta_hat = %.2f  error (fit) %+.2f  (AF peak) %+.2f\n', ...
  sprintf('%+.2f ', e.eps), e.delta, e.theta_hat, e.err_fit, e.err_af);
f('  increment rounded once: step %s deg -> error %s deg (3,4,5 bit)\n\n', sprintf('%.1f ', e.incr_step), sprintf('%+.2f ', e.incr_err));

t = R.table2;
f('TABLE II            %8s %8s %8s %8s\n', '3 bit', '4 bit', '5 bit', '6 bit');
f('mean |e| (deg)      %8.2f %8.2f %8.2f %8.2f\n', t.mean_err);
f('max  |e| (deg)      %8.2f %8.2f %8.2f %8.2f\n', t.max_err);
f('  at (deg)          %8d %8d %8d %8d\n', t.max_err_at);
f('worse than B-1      %8s %8d %8d %8d\n', '-', t.worse(2:end));
f('  (%%)               %8s %8.0f %8.0f %8.0f\n', '-', t.worse_pct(2:end));
f('same codes as B-1   %8s %8d %8d %8d\n', '-', t.same_codes(2:end));
f('worst peak loss (dB)%8.3f %8.3f %8.3f %8.3f\n\n', t.worst_loss);

f('3-bit plateau edges (col 2): %.1f, %.1f, %.1f deg\n', R.plateau3);
f('3-bit |e|: largest change between neighbours %.2f deg; mean 0-44 %.2f, 45-65 %.2f\n', R.e3_max_jump, R.e3_mean_0_44, R.e3_mean_45_65);
f('|e| / (HPBW/2^B), max over %d-%d deg: %s\n', R.hpbw_ratio_range, sprintf('%.3f ', R.hpbw_ratio_max));
f('pooled RMS phase error: %s deg (sigma %s), ratio %s, per-command max ratio %s\n\n', ...
  sprintf('%.2f ', R.rms_pooled), sprintf('%.2f ', R.rms_sigma), sprintf('%.3f ', R.rms_ratio), sprintf('%.2f ', R.rms_cmd_max_ratio));

ep = R.ep;
f('ERROR POWER (taper) %8s %8s %8s %8s\n', '3 bit', '4 bit', '5 bit', '6 bit');
f('16-elem pedestal    %8.2f %8.2f %8.2f %8.2f dB\n', ep.indep_dB);
f('Eq. (6)             %8.2f %8.2f %8.2f %8.2f dB\n', ep.col_dB);
f('computed mean       %8.2f %8.2f %8.2f %8.2f dB\n', ep.mean_dB);
f('largest error lobe  %8.2f %8.2f %8.2f %8.2f dB\n', ep.max_dB);
f('Eq.(6) - pedestal %.2f dB; |computed - Eq.(6)| max %.2f dB; worst lobe above pedestal %.2f-%.2f dB\n\n', ...
  ep.col_minus_indep(1), max(abs(ep.model_gap)), min(ep.max_above_indep), max(ep.max_above_indep));

a = R.adv;
f('TAPER ADVANTAGE (continuous %.2f dB)\n', R.adv_ideal);
f('mean                %8.2f %8.2f %8.2f %8.2f dB\n', a.mean);
f('retained            %8.0f %8.0f %8.0f %8.0f %%\n', a.retained_pct);
f('worst               %8.2f %8.2f %8.2f %8.2f dB\n', a.worst);
f('  at (deg)          %8d %8d %8d %8d\n', a.worst_at);
f('mean - worst        %8.2f %8.2f %8.2f %8.2f dB\n', a.gap);
f('tapered PSLL at 30 deg: %s dB;  at 45 deg: %s dB\n', sprintf('%.2f ', R.psll_taper_30), sprintf('%.2f ', R.psll_taper_45));
f('18 deg 5 bit: errors [%s] deg, PSLL taper %.2f / uniform %.2f dB\n\n', sprintf('%+.2f ', R.ex18.eps), R.ex18.psll_taper, R.ex18.psll_uniform);
f('Averaging: N(N^2-1)/12 = %g (N=4), %g (N=32); sqrt ratio %.1f\n', R.den4, R.den32, R.avg_gain);
end
