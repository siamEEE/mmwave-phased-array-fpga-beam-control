function export_golden_vectors(outdir)
%EXPORT_GOLDEN_VECTORS  Write the expected FPGA outputs used by every RTL and board test.
%
%   export_golden_vectors()          writes ../vectors/golden_B3.hex .. golden_B6.hex and beams.hex
%   export_golden_vectors(outdir)
%
%   golden_B<B>.hex : 726 lines = 121 angles (-60:60 deg) x 3 planes (phi 0, 45, 90) x 2 amp modes
%       inc_x inc_y amp_mode phase_bus amp_bus        (hex, hex, dec, hex, hex)
%       phase_bus = 16 x B bits, element k at bits [k*B +: B]
%       amp_bus   = 16 x 2 bits, element k at bits [2k +: 2]
%   beams.hex : the 7 commands of the beam_top ROM (0, +-30, +-45, +-60 deg, taper on),
%       one 33-bit word {amp_mode, inc_x, inc_y} per line.
if nargin < 1, outdir = fullfile('..', 'vectors'); end
if ~exist(outdir, 'dir'), mkdir(outdir); end
p = pa_params();  F = p.F;
for B = p.bits
    fid = fopen(fullfile(outdir, sprintf('golden_B%d.hex', B)), 'w');
    for th0 = -60:60
        for ph0 = [0 45 90]
            for am = [0 1]
                inc = steer_increment(p, th0, ph0, F);
                [codes, amp] = rtl_model(inc(1), inc(2), am, B, F);
                fprintf(fid, '%04X %04X %d %s %s\n', inc(1), inc(2), am, ...
                        pack_hex(codes, B), pack_hex(amp, 2));
            end
        end
    end
    fclose(fid);
end
fid = fopen(fullfile(outdir, 'beams.hex'), 'w');
for th0 = [0 30 -30 45 -45 60 -60]
    inc = steer_increment(p, th0, 0, F);
    fprintf(fid, '1%04X%04X\n', inc(1), inc(2));            % {amp_mode=1, inc_x, inc_y}
end
fclose(fid);
fprintf('golden vectors written to %s (726 per resolution, 7-entry beams.hex)\n', outdir);
end

function s = pack_hex(vals, w)
% Pack 16 fields of w bits (field k at bit k*w) into a fixed-width upper-case hex string.
nb   = 16 * w;
bitv = zeros(1, nb);                          % bitv(1) = LSB
for k = 0:15
    for j = 0:w-1
        bitv(k*w + j + 1) = bitand(floor(vals(k+1) / 2^j), 1);
    end
end
nh = nb / 4;  s = blanks(nh);  hexd = '0123456789ABCDEF';
for h = 0:nh-1
    nib = bitv(4*h+1) + 2*bitv(4*h+2) + 4*bitv(4*h+3) + 8*bitv(4*h+4);
    s(nh - h) = hexd(nib + 1);
end
end
