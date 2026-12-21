function A = taper_weights(mode)
%TAPER_WEIGHTS  4x4 amplitude matrix: 'uniform' or 'taper' (0.5 corners, 0.8 edges, 1.0 centre).
switch lower(mode)
    case 'uniform'
        A = ones(4);
    case 'taper'
        p = pa_params();
        A = p.taper;
    otherwise
        error('taper_weights: mode must be ''uniform'' or ''taper''');
end
end
