function make_figures(R, outdir)
%MAKE_FIGURES  Draw the paper's analytical figures (Figs. 1, 3, 4, 5, 6) as PNG files.
%   make_figures()             runs paa_analysis first
%   make_figures(R, outdir)    default outdir = ../results/figures
%   All text is bold, as in the paper.
if nargin < 1 || isempty(R), R = paa_analysis(''); end
if nargin < 2, outdir = fullfile('..', 'results', 'figures'); end
if ~exist(outdir, 'dir'), mkdir(outdir); end
p = R.p;  th = p.theta_deg;  S = p.scan_deg;  bits = p.bits;
fs = 11;
style = @(ax) set(ax, 'FontWeight', 'bold', 'FontSize', fs, 'LineWidth', 1, 'Box', 'on');
ls = {'-', '--', '-.', ':'};
gray = [0.45 0.45 0.45];

%% Fig. 1 - indexing, spacing, steering axis and amplitude weights
f = figure('visible', 'off', 'Position', [100 100 520 460]); hold on;
A = p.taper;
for r = 1:4
    for c = 1:4
        w = A(r,c);
        rectangle('Position', [c-0.4 r-0.4 0.8 0.8], 'FaceColor', [1 1 1]*(1-0.35*w), 'EdgeColor', 'k', 'LineWidth', 1);
        text(c, r+0.12, sprintf('%.1f', w), 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', fs, 'Color', 'k');
        text(c, r-0.18, sprintf('(%d,%d)', r, c), 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', fs-3);
    end
end
plot([0.6 4.4], [0.2 0.2], 'k-', 'LineWidth', 1.5);
text(2.5, -0.05, 'steering axis x (columns n)', 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', fs);
text(1.5, 4.65, 'd = 5.35 mm', 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', fs);
plot([1 2], [4.5 4.5], 'k-', 'LineWidth', 1);
axis equal; axis([0.3 4.7 -0.3 4.9]); axis off;
print(f, fullfile(outdir, 'fig1_array_taper.png'), '-dpng', '-r200'); close(f);

%% Fig. 3 - broadside cuts
f = figure('visible', 'off', 'Position', [100 100 640 360]); hold on; grid on;
AU = taper_weights('uniform');  AT = taper_weights('taper');
cuts = {AU, 0; AT, 0; AT, 45};
for i = 1:3
    m = pattern_metrics(th, array_factor(p, cuts{i,1}, zeros(1,4), th, cuts{i,2}));
    plot(th, m.P, ls{i}, 'Color', 'k', 'LineWidth', 1.4);
end
axis([-90 90 -40 0]);
xlabel('\theta (deg)', 'FontWeight', 'bold'); ylabel('Normalized array factor (dB)', 'FontWeight', 'bold');
legend({'Uniform, \phi = 0^\circ', 'Taper, \phi = 0^\circ', 'Taper, \phi = 45^\circ'}, 'Location', 'south', 'FontWeight', 'bold');
style(gca);
print(f, fullfile(outdir, 'fig3_broadside_cuts.png'), '-dpng', '-r200'); close(f);

%% Fig. 4 - quantized second-column phase and pointing-error magnitude
f = figure('visible', 'off', 'Position', [100 100 640 620]);
subplot(2,1,1); hold on; grid on;
plot(S, rad2deg(-p.kd*sind(S)), 'k-', 'LineWidth', 2);
for b = 1:4
    stairs(S, R.phq(:,2,b), ls{b}, 'Color', gray*(b>1), 'LineWidth', 1.2);
end
xlim([0 65]); ylabel('Column-2 phase (deg)', 'FontWeight', 'bold');
legend([{'Required'}, arrayfun(@(b) sprintf('%d bit', b), bits, 'UniformOutput', false)], 'Location', 'southwest', 'FontWeight', 'bold');
style(gca);
subplot(2,1,2); hold on; grid on;
for b = 1:4
    plot(S, abs(R.err(:,b+1,1)), ls{b}, 'Color', 'k', 'LineWidth', 1.3, 'Marker', '.', 'MarkerSize', 8);
end
xlim([0 65]); xlabel('Commanded angle \theta_0 (deg)', 'FontWeight', 'bold');
ylabel('|Pointing error| (deg)', 'FontWeight', 'bold');
legend(arrayfun(@(b) sprintf('%d bit', b), bits, 'UniformOutput', false), 'Location', 'northwest', 'FontWeight', 'bold');
style(gca);
print(f, fullfile(outdir, 'fig4_phase_and_pointing.png'), '-dpng', '-r200'); close(f);

%% Fig. 5 - tapered patterns at 30 and 45 deg
f = figure('visible', 'off', 'Position', [100 100 640 620]);
show = [Inf 3 4 6];
for s = 1:2
    t0 = [30 45];  t0 = t0(s);
    subplot(2,1,s); hold on; grid on;
    for i = 1:4
        ph = quantize_phase(steer_phases(p, t0), show(i));
        m  = pattern_metrics(th, array_factor(p, AT, ph, th, 0));
        plot(th, m.P, ls{i}, 'Color', 'k', 'LineWidth', 1.2);
    end
    axis([-90 90 -35 0]); ylabel('Normalized AF (dB)', 'FontWeight', 'bold');
    title(sprintf('\\theta_0 = %d^\\circ', t0), 'FontWeight', 'bold');
    legend({'Continuous', '3 bit', '4 bit', '6 bit'}, 'Location', 'southwest', 'FontWeight', 'bold');
    style(gca);
end
xlabel('\theta (deg)', 'FontWeight', 'bold');
print(f, fullfile(outdir, 'fig5_tapered_patterns.png'), '-dpng', '-r200'); close(f);

%% Fig. 6 - mean and worst-case taper advantage
f = figure('visible', 'off', 'Position', [100 100 560 360]); hold on; grid on;
plot(bits, R.adv.mean,  'ko-',  'LineWidth', 1.5, 'MarkerFaceColor', 'k');
plot(bits, R.adv.worst, 'ks--', 'LineWidth', 1.5);
plot([2.8 6.2], R.adv_ideal*[1 1], 'k:', 'LineWidth', 1.5);
axis([2.8 6.2 0 5]); set(gca, 'XTick', bits);
xlabel('Phase resolution B (bits)', 'FontWeight', 'bold'); ylabel('Taper advantage (dB)', 'FontWeight', 'bold');
legend({'Mean over 0-65^\circ', 'Worst case', 'Continuous phase'}, 'Location', 'southeast', 'FontWeight', 'bold');
style(gca);
print(f, fullfile(outdir, 'fig6_taper_advantage.png'), '-dpng', '-r200'); close(f);
fprintf('figures written to %s\n', outdir);
end
