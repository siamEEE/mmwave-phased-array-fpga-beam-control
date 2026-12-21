%RUN_ALL  One command that reproduces the whole analytical side of the paper.
%   >> cd matlab
%   >> run_all
% 1. checks every published number (prints PASS/FAIL per item)
% 2. writes results/*.csv and results/summary.txt
% 3. regenerates the RTL golden vectors in vectors/
% 4. runs the accumulator-width study
% 5. draws the paper figures into results/figures/
clear; clc;
t0 = tic;
R = paa_analysis(fullfile('..', 'results'));
print_summary(1, R);
check_paper_numbers(R);
acc_width_study;
export_golden_vectors(fullfile('..', 'vectors'));
make_figures(R, fullfile('..', 'results', 'figures'));
fprintf('\nrun_all finished in %.0f s\n', toc(t0));
