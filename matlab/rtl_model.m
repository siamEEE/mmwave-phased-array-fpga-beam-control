function [codes, amp] = rtl_model(inc_x, inc_y, amp_mode, B, F)
%RTL_MODEL  Bit-exact integer model of rtl/beam_ctrl.v.
%
%   [codes, amp] = rtl_model(inc_x, inc_y, amp_mode, B, F)
%     inc_x, inc_y  unsigned F-bit increments (0 .. 2^F-1), two's complement meaning
%     amp_mode      0 = uniform, 1 = three-state taper
%     B             phase resolution (bits)
%     F             accumulator width (default 16)
%   codes(k+1), amp(k+1) for element k = n*4 + m (n = row, m = column, k = 0 bottom-left)
%
%   Per element:  acc  = -(m*inc_x + n*inc_y)  mod 2^F
%                 code = floor(((acc + 2^(F-B-1)) mod 2^F) / 2^(F-B))      (round half up)
%   This is NOT MATLAB round(): both sides must perform the same integer operation.
if nargin < 5, F = 16; end
M = 2^F;  sh = 2^(F-B);  half = 2^(F-B-1);
codes = zeros(1,16);  amp = zeros(1,16);
for n = 0:3
    for m = 0:3
        k   = n*4 + m;
        acc = mod(-(m*inc_x + n*inc_y), M);
        codes(k+1) = floor(mod(acc + half, M) / sh);
        if amp_mode
            amp(k+1) = (m == 0 || m == 3) + (n == 0 || n == 3);   % 0 centre, 1 edge, 2 corner
        end
    end
end
end
