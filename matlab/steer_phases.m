function ph = steer_phases(p, theta0_deg)
%STEER_PHASES  Required (continuous) column phases for principal-plane steering, Eq. (2).
%   ph = steer_phases(p, theta0_deg) returns a 1x4 row vector in radians.
%   Column n (n = 1..4) receives (n-1)*dphi with dphi = -k*d*sin(theta0).
%   Column 1 is the phase reference (always 0).
dphi = -p.kd * sind(theta0_deg);
ph   = (0:p.N-1) * dphi;
end
