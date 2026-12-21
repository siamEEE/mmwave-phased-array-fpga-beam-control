function p = pa_params()
%PA_PARAMS  Fixed array, frequency and control settings used throughout the paper.
%
%   p = pa_params() returns a struct. Every other script reads its constants
%   from here, so changing the aperture or frequency means editing one file.
%
%   Fields
%     c0, f0, lambda   speed of light (m/s), analysis frequency (Hz), wavelength (m)
%     d                element spacing in x and y (m)              -> 5.35 mm
%     N                elements per axis                            -> 4 (4x4 array)
%     k, kd            wavenumber (rad/m), phase per element (rad)  -> kd = 170.52 deg
%     bits             phase resolutions studied                    -> 3, 4, 5, 6
%     scan_deg         steering commands                            -> 0:65 deg, 1 deg step
%     theta_deg        pattern sampling grid                        -> -90:0.001:90 deg
%     u_avg            uniform grid in u = sin(theta) used for error-power averages
%     F                RTL accumulator width (bits)                 -> 16
%     taper            three-state amplitude weights (rows = y, columns = x/steering)

p.c0     = 299792458;
p.f0     = 26.543e9;                 % quoted as 26.54 GHz in the paper
p.d      = 5.35e-3;
p.N      = 4;
p.lambda = p.c0 / p.f0;
p.k      = 2*pi / p.lambda;
p.kd     = p.k * p.d;
p.d_over_lambda = p.d / p.lambda;    % 0.474

p.bits      = [3 4 5 6];
p.scan_deg  = 0:65;
p.theta_deg = linspace(-90, 90, 180001);
p.u_avg     = linspace(-1, 1, 200001);
p.F         = 16;

p.taper = [0.5 0.8 0.8 0.5;
           0.8 1.0 1.0 0.8;
           0.8 1.0 1.0 0.8;
           0.5 0.8 0.8 0.5];
end
