function R = paa_analysis(outdir)
%PAA_ANALYSIS  Regenerate every analytical number in Sections III-V of the paper.
%
%   R = paa_analysis()          writes CSV files to ../results and returns a struct
%   R = paa_analysis(outdir)    writes them somewhere else ('' = write nothing)
%
%   Runs in MATLAB R2019b+ and GNU Octave 6+. No toolboxes are needed.
%   Runtime: about 1-3 minutes (660 patterns at 180 001 samples each).
%
%   What it computes (paper item in brackets)
%     1. Broadside reference patterns, taper efficiency          [Sec. IV para 1-3, Fig. 3]
%     2. 66 commands x {continuous, 3..6 bit} x {uniform, taper}  [Table II, Fig. 4]
%     3. Worked 30-deg example and increment-rounding comparison  [Sec. IV para 4]
%     4. Non-monotonic commands and identical codes              [Table II rows 4-5]
%     5. HPBW/2^B estimate and pooled RMS phase error             [Sec. IV]
%     6. Quantization-error power vs. Eq. (6)                     [Sec. IV, Eq. (6)]
%     7. Taper advantage, mean and worst case                     [Fig. 5, Fig. 6]
%     8. Averaging argument N(N^2-1)/12                           [Sec. V]

if nargin < 1, outdir = fullfile('..', 'results'); end
p  = pa_params();
th = p.theta_deg;  S = p.scan_deg;  NS = numel(S);  bits = p.bits;  NB = numel(bits);
AU = taper_weights('uniform');  AT = taper_weights('taper');
R.p = p;

%% 1. Broadside reference patterns ---------------------------------------------
R.broad.uniform    = strip(pattern_metrics(th, array_factor(p, AU, zeros(1,4), th, 0)));
R.broad.taper      = strip(pattern_metrics(th, array_factor(p, AT, zeros(1,4), th, 0)));
R.broad.taper_diag = strip(pattern_metrics(th, array_factor(p, AT, zeros(1,4), th, 45)));
R.taper_eff     = sum(AT(:))^2 / (numel(AT) * sum(AT(:).^2));
R.taper_loss_dB = -10*log10(R.taper_eff);
R.col_taper     = sum(AT, 1) / max(sum(AT, 1));          % [0.722 1 1 0.722]

%% 2. The scan sweep -------------------------------------------------------------
% index 1 of the 2nd dimension = continuous phase, 2..5 = 3..6 bits
% 3rd dimension: 1 = uniform, 2 = three-state taper
bset = [Inf bits];
R.err  = nan(NS, NB+1, 2);  R.psll = R.err;  R.msr = R.err;
R.hpbw = R.err;             R.loss = R.err;
R.phq  = zeros(NS, 4, NB);  R.eps  = zeros(NS, 4, NB);   % degrees
A = {AU, AT};
for t = 1:2
    for i = 1:NS
        ph0 = steer_phases(p, S(i));
        for b = 1:NB+1
            ph = quantize_phase(ph0, bset(b));
            m  = pattern_metrics(th, array_factor(p, A{t}, ph, th, 0));
            if b == 1, peak0 = m.peak_lin; end
            R.err(i,b,t)  = m.peak_deg - S(i);
            R.psll(i,b,t) = m.psll_dB;
            R.msr(i,b,t)  = m.msr_dB;
            R.hpbw(i,b,t) = m.hpbw_deg;
            R.loss(i,b,t) = 20*log10(m.peak_lin / peak0);
            if b > 1 && t == 1
                R.phq(i,:,b-1) = rad2deg(ph);
                R.eps(i,:,b-1) = rad2deg(ph - ph0);
            end
        end
    end
end

% wide-scan limits of the continuous-phase patterns
R.hpbw_undef_from_uniform = S(find(isnan(R.hpbw(:,1,1)), 1));
R.hpbw_undef_from_taper   = S(find(isnan(R.hpbw(:,1,2)), 1));
i60 = find(S == 60);
R.msr60_uniform = R.msr(i60,1,1);
R.msr60_taper   = R.msr(i60,1,2);

%% Table II (uniform excitation) -------------------------------------------------
eU = abs(R.err(:,2:end,1));
R.table2.mean_err   = mean(eU, 1);
[R.table2.max_err, im] = max(eU, [], 1);
R.table2.max_err_at = S(im);
R.table2.worst_loss = -min(R.loss(:,2:end,1), [], 1);
R.table2.worse      = nan(1, NB);
R.table2.same_codes = nan(1, NB);
for b = 2:NB
    R.table2.worse(b)      = sum(eU(:,b) > eU(:,b-1) + 1e-9);
    R.table2.same_codes(b) = sum(all(abs(R.phq(:,:,b) - R.phq(:,:,b-1)) < 1e-9, 2));
end
R.table2.worse_pct = 100 * R.table2.worse / NS;

%% 3. Worked example at 30 deg, 4 bits ---------------------------------------------
i30 = find(S == 30);  b4 = find(bits == 4);
R.ex30.required = rad2deg(steer_phases(p, 30));
R.ex30.quant    = R.phq(i30,:,b4);
R.ex30.eps      = R.eps(i30,:,b4);
R.ex30.delta    = slope_fit(R.ex30.eps);                           % Eq. (4)
R.ex30.theta_hat = asind(sind(30) - deg2rad(R.ex30.delta) / p.kd);  % Eq. (5)
R.ex30.err_fit  = R.ex30.theta_hat - 30;
R.ex30.err_af   = R.err(i30, b4+1, 1);
% rounding the increment once, then accumulating
for b = 1:3
    dq = quantize_phase(-p.kd*sind(30), bits(b));
    m  = pattern_metrics(th, array_factor(p, AU, (0:3)*dq, th, 0));
    R.ex30.incr_step(b) = rad2deg(dq);
    R.ex30.incr_err(b)  = m.peak_deg - 30;
end
R.ex30.eps_5bit = R.eps(i30,:,bits==5);  R.ex30.err_5bit = R.err(i30, find(bits==5)+1, 1);
R.ex30.eps_6bit = R.eps(i30,:,bits==6);  R.ex30.err_6bit = R.err(i30, find(bits==6)+1, 1);
i32 = find(S == 32);
R.ex32.phq = squeeze(R.phq(i32,:,:)).';     % rows = 3..6 bit
R.ex32.err = squeeze(R.err(i32,2:end,1));

%% 3-bit behaviour along the scan ------------------------------------------------
kd_deg = rad2deg(p.kd);
R.plateau3 = asind([22.5 67.5 112.5] / kd_deg);       % 3-bit column-2 code changes
e3 = eU(:,1);
R.e3_max_jump  = max(abs(diff(e3)));
R.e3_mean_0_44  = mean(e3(S <= 44));
R.e3_mean_45_65 = mean(e3(S >= 45));

%% 5. Classical estimates ------------------------------------------------------------
ok = ~isnan(R.hpbw(:,1,1));
for b = 1:NB
    R.hpbw_ratio_max(b) = max(eU(ok,b) ./ (R.hpbw(ok,1,1) / 2^bits(b)));
    E = R.eps(:,2:4,b);                                 % non-reference columns
    sig = (360/2^bits(b)) / sqrt(12);
    R.rms_pooled(b)    = sqrt(mean(E(:).^2));
    R.rms_sigma(b)     = sig;
    R.rms_ratio(b)     = R.rms_pooled(b) / sig;
    R.rms_cmd_max_ratio(b) = max(sqrt(mean(E.^2, 2))) / sig;
end
R.hpbw_ratio_range = [S(find(ok,1)) S(find(ok,1,'last'))];

%% 6. Quantization-error power (three-state taper) ----------------------------------
An = R.col_taper;
for b = 1:NB
    s2 = deg2rad(360/2^bits(b))^2 / 12;
    R.ep.indep_dB(b) = 10*log10(s2 / (16 * R.taper_eff));                  % 16 independent errors
    R.ep.col_dB(b)   = 10*log10(s2 * sum(An(2:4).^2) / sum(An)^2);         % Eq. (6)
    [R.ep.mean_dB(b), R.ep.max_dB(b)] = error_power(p, An, bits(b));
end
R.ep.col_minus_indep = R.ep.col_dB - R.ep.indep_dB;
R.ep.model_gap       = R.ep.mean_dB - R.ep.col_dB;
R.ep.max_above_indep = R.ep.max_dB - R.ep.indep_dB;

%% 7. Taper advantage ------------------------------------------------------------------
R.adv_ideal = R.psll(1,1,1) - R.psll(1,1,2);           % 4.31 dB
for b = 1:NB
    adv = R.psll(:,b+1,1) - R.psll(:,b+1,2);
    R.adv.mean(b)  = mean(adv);
    [R.adv.worst(b), iw] = min(adv);
    R.adv.worst_at(b) = S(iw);
    R.adv.retained_pct(b) = 100 * R.adv.mean(b) / R.adv_ideal;
end
R.adv.gap = R.adv.mean - R.adv.worst;
i18 = find(S == 18);  b5 = find(bits == 5);
R.ex18.eps = R.eps(i18,:,b5);
R.ex18.psll_taper   = R.psll(i18, b5+1, 2);
R.ex18.psll_uniform = R.psll(i18, b5+1, 1);
i45 = find(S == 45);
R.psll_taper_30 = R.psll(i30, 2:end, 2);
R.psll_taper_45 = R.psll(i45, 2:end, 2);

%% 8. Averaging argument ----------------------------------------------------------------
R.den4  = 4*(4^2-1)/12;
R.den32 = 32*(32^2-1)/12;
R.avg_gain = sqrt(R.den32 / R.den4);

if ~isempty(outdir), write_results(R, outdir); end
end

% ===================================================================================
function delta = slope_fit(eps_deg)
% Least-squares slope of the column errors, Eq. (4). n' = 0..3, nbar = 1.5, denominator 5.
n = 0:numel(eps_deg)-1;
delta = sum((n - mean(n)) .* eps_deg) / sum((n - mean(n)).^2);
end

function [mean_dB, max_dB] = error_power(p, An, B)
% Mean and peak of |AF_q - AF_inf|^2 over the visible region, uniform in u = sin(theta),
% normalised to the continuous-phase main-beam peak, averaged over all 66 commands.
u  = p.u_avg;  n = (0:3).';
G  = exp(1i * p.kd * n * u);                  % 4 x Nu column steering terms
pk = sum(An)^2;
acc = 0;  mx = 0;
for t = p.scan_deg
    ph0 = steer_phases(p, t);  phq = quantize_phase(ph0, B);
    w   = An .* (exp(1i*phq) - exp(1i*ph0));
    e2  = abs(w * G).^2 / pk;
    acc = acc + mean(e2);
    mx  = max(mx, max(e2));
end
mean_dB = 10*log10(acc / numel(p.scan_deg));
max_dB  = 10*log10(mx);
end

function s = strip(m)
s = rmfield(m, 'P');
end

function write_results(R, outdir)
if ~exist(outdir, 'dir'), mkdir(outdir); end
p = R.p;  S = p.scan_deg;  bits = p.bits;  tn = {'uniform', 'taper'};

fid = fopen(fullfile(outdir, 'scan_sweep.csv'), 'w');
fprintf(fid, 'excitation,theta0_deg,bits,pointing_err_deg,psll_dB,msr_dB,hpbw_deg,peak_loss_dB\n');
lab = [{'cont'}, arrayfun(@num2str, bits, 'UniformOutput', false)];
for t = 1:2
    for b = 1:numel(bits)+1
        for i = 1:numel(S)
            fprintf(fid, '%s,%d,%s,%.4f,%.4f,%.4f,%.4f,%.5f\n', tn{t}, S(i), lab{b}, ...
                R.err(i,b,t), R.psll(i,b,t), R.msr(i,b,t), R.hpbw(i,b,t), R.loss(i,b,t));
        end
    end
end
fclose(fid);

fid = fopen(fullfile(outdir, 'column_phases.csv'), 'w');
fprintf(fid, 'theta0_deg,bits,q1,q2,q3,q4,eps1,eps2,eps3,eps4\n');
for b = 1:numel(bits)
    for i = 1:numel(S)
        fprintf(fid, '%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n', S(i), bits(b), ...
            R.phq(i,:,b), R.eps(i,:,b));
    end
end
fclose(fid);

fid = fopen(fullfile(outdir, 'summary.txt'), 'w');
print_summary(fid, R);
fclose(fid);
end
