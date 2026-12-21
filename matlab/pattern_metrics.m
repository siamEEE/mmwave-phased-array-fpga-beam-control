function m = pattern_metrics(theta_deg, AF)
%PATTERN_METRICS  Beam direction, HPBW, PSLL, MSR and first nulls of one pattern cut.
%
%   m.peak_deg     direction of the main-beam maximum
%   m.peak_lin     |AF| at the maximum (for relative peak loss)
%   m.hpbw_deg     half-power beamwidth; NaN if the main lobe does not fall to -3 dB
%                  on both sides inside the visible region
%   m.psll_dB      highest true local sidelobe outside the first nulls (NaN if none)
%   m.psll_deg     its direction
%   m.msr_dB       maximum sidelobe response: like PSLL but also counts the
%                  visible-region boundary (-90 or +90 deg) on any side where a null exists
%   m.null_l_deg, m.null_r_deg   first nulls either side of the peak
%   m.P            normalised pattern in dB
mag = abs(AF(:)).';
P   = 20*log10(mag / max(mag));
Np  = numel(P);
[~, ip] = max(P);
m.peak_deg = theta_deg(ip);
m.peak_lin = max(mag);
m.P = P;

% half-power points
l = find(P(1:ip) <= -3, 1, 'last');   if isempty(l), l = 1;  end
r = find(P(ip:end) <= -3, 1, 'first'); if isempty(r), r = Np; else, r = ip - 1 + r; end
if l > 1 && r < Np
    m.hpbw_deg = theta_deg(r) - theta_deg(l);
else
    m.hpbw_deg = NaN;
end

% first nulls: walk down the main lobe while the pattern keeps falling
c = find(P(1:ip-1) >= P(2:ip), 1, 'last');     if isempty(c), l = 1;  else, l = c + 1;      end
c = find(P(ip+1:end) >= P(ip:end-1), 1, 'first'); if isempty(c), r = Np; else, r = ip - 1 + c; end
m.null_l_deg = theta_deg(l);
m.null_r_deg = theta_deg(r);

% PSLL: true local maxima outside the first nulls
reg = [2:l-1, r+1:Np-1];
if isempty(reg)
    m.psll_dB = NaN; m.psll_deg = NaN;
else
    loc = reg(P(reg) > P(reg-1) & P(reg) > P(reg+1));
    if isempty(loc)
        m.psll_dB = NaN; m.psll_deg = NaN;
    else
        [m.psll_dB, j] = max(P(loc));
        m.psll_deg = theta_deg(loc(j));
    end
end

% MSR: everything outside the first nulls, boundary samples included
side = [];
if l > 1,  side = [side, 1:l];  end
if r < Np, side = [side, r:Np]; end
if isempty(side), m.msr_dB = NaN; else, m.msr_dB = max(P(side)); end
end
