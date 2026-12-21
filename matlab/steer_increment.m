function inc = steer_increment(p, theta0_deg, phi0_deg, F)
%STEER_INCREMENT  Fixed-point progressive-phase constants sent to the FPGA.
%   inc = steer_increment(p, theta0, phi0, F) returns [inc_x inc_y] as unsigned
%   F-bit integers (two's complement): round(2^F * d/lambda * u0) mod 2^F, and the
%   same for v0. One full turn (360 deg) = 2^F counts. Default F = 16.
if nargin < 3, phi0_deg = 0; end
if nargin < 4, F = p.F; end
u0 = sind(theta0_deg) * cosd(phi0_deg);
v0 = sind(theta0_deg) * sind(phi0_deg);
inc = mod(round(p.d_over_lambda * [u0 v0] * 2^F), 2^F);
end
