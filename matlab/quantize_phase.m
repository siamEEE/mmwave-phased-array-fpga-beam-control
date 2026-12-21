function q = quantize_phase(ph, B)
%QUANTIZE_PHASE  Map each required phase to the nearest state of a B-bit shifter, Eq. (3).
%   q = quantize_phase(ph, B), ph in radians. Step = 2*pi/2^B.
%   MATLAB/Octave round() rounds halves away from zero.
%   B = Inf returns ph unchanged (continuous phase).
if isinf(B)
    q = ph;
    return;
end
s = 2*pi / 2^B;
q = s * round(ph / s);
end
