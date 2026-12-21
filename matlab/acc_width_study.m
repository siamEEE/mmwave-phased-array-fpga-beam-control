function T = acc_width_study(widths)
%ACC_WIDTH_STUDY  Minimum accumulator width for error-free rounding (Sec. IV, last part).
%
%   T = acc_width_study()  compares the RTL integer path with ideal absolute-phase
%   rounding over 112 phase words: 7 hardware commands x 4 columns x 4 resolutions.
%   Expected: 8, 10, 12 bits -> 7, 3, 1 mismatches; 14 and 16 bits -> 0.
%   It also checks all 1056 principal-plane words of the 66-command scan at 16 bits.
if nargin < 1, widths = [8 10 12 14 16]; end
p = pa_params();
cmds = [0 30 -30 45 -45 60 -60];
T = zeros(numel(widths), 2);
for w = 1:numel(widths)
    W = widths(w);  bad = 0;
    for a = cmds
        x    = -p.d_over_lambda * sind(a);                % turns per column
        code = round(x * 2^W);                            % the RTL constant
        for B = p.bits
            sh = 2^(W-B);  half = 2^(W-B-1);
            for n = 0:3
                rtl   = mod(floor((mod(n*code, 2^W) + half) / sh), 2^B);
                ideal = mod(round(x * n * 2^B), 2^B);     % Eq. (3) on the absolute phase
                bad   = bad + (rtl ~= ideal);
            end
        end
    end
    T(w,:) = [W bad];
    fprintf('accumulator %2d bits : %3d / 112 mismatches\n', W, bad);
end
% full scan at the implemented width
bad = 0;
for a = p.scan_deg
    x = -p.d_over_lambda * sind(a);  code = round(x * 2^16);
    for B = p.bits
        for n = 0:3
            rtl = mod(floor((mod(n*code, 2^16) + 2^(15-B)) / 2^(16-B)), 2^B);
            bad = bad + (rtl ~= mod(round(x*n*2^B), 2^B));
        end
    end
end
fprintf('16-bit accumulator, 66 commands x 4 columns x 4 resolutions: %d / 1056 mismatches\n', bad);
end
