function AF = array_factor(p, A, ph_col, theta_deg, phi_cut_deg)
%ARRAY_FACTOR  Complex array factor of the 4x4 array along one phi cut, Eq. (1).
%
%   AF = array_factor(p, A, ph_col, theta_deg, phi_cut_deg)
%     A            4x4 amplitudes; row r is the y index, column c is the x (steering) index
%     ph_col       1x4 column phases in radians (every element of a column shares it)
%     theta_deg    vector of observation angles (deg)
%     phi_cut_deg  0 = principal plane, 45 = diagonal plane
%
%   Elements are isotropic and centred on the array origin.
if nargin < 5, phi_cut_deg = 0; end
[C, R] = meshgrid(1:p.N, 1:p.N);
X  = (C - (p.N+1)/2) * p.d;
Y  = (R - (p.N+1)/2) * p.d;
PH = repmat(ph_col(:).', p.N, 1);

th = theta_deg(:).';
u  = sind(th) * cosd(phi_cut_deg);
v  = sind(th) * sind(phi_cut_deg);

E  = exp(1i * (p.k * (X(:) * u + Y(:) * v) + repmat(PH(:), 1, numel(th))));
AF = A(:).' * E;
end
