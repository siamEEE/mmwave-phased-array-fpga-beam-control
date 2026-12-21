// beam_top.v -- Tang Nano 9K demo wrapper: button steps through a 7-entry beam table,
// beam_ctrl computes the words, a shifter sends them out like a beamformer-IC SPI load.
// NOTE: not used for the resource table (Table III). Its inputs come from a fixed ROM,
// so synthesis can pre-compute the outputs. Use uart_top1.v for cost numbers.
module beam_top #(
    parameter integer B      = 6,
    parameter integer F      = 16,
    parameter integer NBEAM  = 7,          // entries in beams.hex
    parameter integer DEB    = 270000      // 10 ms debounce at 27 MHz
)(
    input  wire       clk,                 // 27 MHz crystal
    input  wire       btn_n,               // S1, active low
    output reg        sclk = 1'b0,         // serial clock  = clk/2
    output reg        sdo  = 1'b0,         // serial data, MSB first
    output reg        le   = 1'b0,         // latch-enable pulse after last bit
    output wire [5:0] led_n                // onboard LEDs, active low: beam index
);
    localparam integer W = 16*(B+2);       // 16 elements x (B phase + 2 amp) bits

    // ---- beam table: {amp_mode, inc_x, inc_y} per line, written by MATLAB ----
    reg [2*F:0] rom [0:NBEAM-1];
    initial $readmemh("beams.hex", rom);

    // ---- power-on reset (FPGA regs start at 0 on Gowin) ----
    reg [3:0] por = 4'd0;
    wire rst_n = &por;
    always @(posedge clk) if (!rst_n) por <= por + 1'b1;

    // ---- debounce + falling-edge detect on the button ----
    reg [1:0]  sync = 2'b11;  reg stable = 1'b1, stable_d = 1'b1;
    reg [31:0] cnt = 0;
    always @(posedge clk) begin
        sync <= {sync[0], btn_n};
        if (sync[1] != stable) begin
            cnt <= cnt + 1;
            if (cnt >= DEB) begin stable <= sync[1]; cnt <= 0; end
        end else cnt <= 0;
        stable_d <= stable;
    end
    wire press = stable_d & ~stable;

    // ---- beam index and load strobe ----
    reg [5:0] idx = 0;  reg load = 1'b0;
    always @(posedge clk) begin
        load <= 1'b0;
        if (!rst_n)            load <= (por == 4'hE);          // compute beam 0 at start
        else if (press) begin idx <= (idx == NBEAM-1) ? 0 : idx + 1; load <= 1'b1; end
    end
    assign led_n = ~idx;

    wire [2*F:0] entry = rom[idx];
    wire [16*B-1:0] phase_bus;  wire [31:0] amp_bus;  wire valid;
    beam_ctrl #(.N(4), .F(F), .B(B)) u_ctrl (
        .clk(clk), .rst_n(1'b1), .load(load),
        .inc_x(entry[2*F-1:F]), .inc_y(entry[F-1:0]), .amp_mode(entry[2*F]),
        .phase_bus(phase_bus), .amp_bus(amp_bus), .valid(valid));

    // ---- serializer: element 15 first, each element {amp[1:0], phase[B-1:0]} ----
    reg [W-1:0] sh = 0;  reg [$clog2(W+1)-1:0] left = 0;  reg busy = 1'b0;
    integer k;
    always @(posedge clk) begin
        le <= 1'b0;
        if (valid) begin
            for (k = 0; k < 16; k = k + 1)
                sh[k*(B+2) +: (B+2)] <= {amp_bus[k*2 +: 2], phase_bus[k*B +: B]};
            left <= W; busy <= 1'b1; sclk <= 1'b0;
        end else if (busy) begin
            if (!sclk) begin sdo <= sh[W-1]; sclk <= 1'b1; end          // data valid on rising edge
            else begin
                sclk <= 1'b0; sh <= {sh[W-2:0], 1'b0}; left <= left - 1;
                if (left == 1) begin busy <= 1'b0; le <= 1'b1; end
            end
        end
    end
endmodule
