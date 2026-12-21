// beam_ctrl.v -- finite-resolution beam controller for an N x N phased array
// Phase is held in "turns": 2^F counts = 360 deg, so modulo-2pi is free (register overflow).
//
// Per element (row n, column m):
//     acc   = -(m*inc_x + n*inc_y)        (F-bit wrap = mod 360 deg)
//     code  = top B bits of (acc + 2^(F-B-1))   (round half up to the nearest B-bit state)
//     amp   = 0 (centre 2x2, weight 1.0), 1 (edge, 0.8), 2 (corner, 0.5) when amp_mode = 1
// No multipliers: m and n are generate-time constants, so m*inc_x is a shift/add.
module beam_ctrl #(
    parameter integer N = 4,    // elements per axis
    parameter integer F = 16,   // accumulator width (fractional turns)
    parameter integer B = 6     // phase-shifter resolution in bits (3..6 in the sweep)
)(
    input  wire                 clk,
    input  wire                 rst_n,      // active-low synchronous reset
    input  wire                 load,       // 1-cycle strobe: compute a new beam
    input  wire [F-1:0]         inc_x,      // +dl*u0*2^F  (two's complement)
    input  wire [F-1:0]         inc_y,      // +dl*v0*2^F
    input  wire                 amp_mode,   // 0 = uniform, 1 = 3-level taper
    output reg  [N*N*B-1:0]     phase_bus,  // element k = n*N+m occupies [k*B +: B]
    output reg  [N*N*2-1:0]     amp_bus,    // element k occupies [k*2 +: 2]
    output reg                  valid       // high one cycle after load
);
    localparam integer SH   = F - B;              // LSBs discarded
    localparam [F-1:0] HALF = {{(F-1){1'b0}},1'b1} << (SH-1); // 1/2 output LSB

    wire [N*N*B-1:0] phase_nxt;
    wire [N*N*2-1:0] amp_nxt;

    genvar m, n;
    generate
        for (n = 0; n < N; n = n + 1) begin : row
            for (m = 0; m < N; m = m + 1) begin : col
                wire [F-1:0] acc = -(m*inc_x + n*inc_y);   // F-bit wrap = mod 2pi
                wire [F-1:0] rnd = acc + HALF;             // round half up
                assign phase_nxt[(n*N+m)*B +: B] = rnd[F-1 -: B]; // top B bits = mod 2^B
                wire [1:0] edge_code = ((m==0)||(m==N-1)) + ((n==0)||(n==N-1));
                assign amp_nxt[(n*N+m)*2 +: 2] = amp_mode ? edge_code : 2'd0;
            end
        end
    endgenerate

    always @(posedge clk) begin
        if (!rst_n) begin
            phase_bus <= 0; amp_bus <= 0; valid <= 1'b0;
        end else begin
            valid <= load;
            if (load) begin
                phase_bus <= phase_nxt;
                amp_bus   <= amp_nxt;
            end
        end
    end
endmodule
