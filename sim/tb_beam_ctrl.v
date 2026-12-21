`timescale 1ns/1ps
// tb_beam_ctrl.v -- self-checking testbench: 726 golden vectors into beam_ctrl.
// Run from a folder that holds golden_B<B>.hex (the Makefile does this in build/).
module tb_beam_ctrl;
    parameter B = 6;
    localparam N = 4, F = 16, NV = 726;
    reg clk = 0, rst_n = 0, load = 0, amp_mode = 0;
    reg [F-1:0] inc_x = 0, inc_y = 0;
    wire [N*N*B-1:0] phase_bus;  wire [N*N*2-1:0] amp_bus;  wire valid;
    beam_ctrl #(.N(N), .F(F), .B(B)) dut (.*);
    always #18.5 clk = ~clk;                                   // 27 MHz
    integer fd, r, i, errors = 0;
    reg [F-1:0] gx, gy;  reg [31:0] gm;
    reg [N*N*B-1:0] gp;  reg [N*N*2-1:0] ga;
    initial begin
        fd = $fopen($sformatf("golden_B%0d.hex", B), "r");
        if (fd == 0) begin $display("FATAL: cannot open golden_B%0d.hex", B); $finish; end
        repeat (2) @(posedge clk);  rst_n = 1;
        for (i = 0; i < NV; i = i + 1) begin
            r = $fscanf(fd, "%h %h %d %h %h\n", gx, gy, gm, gp, ga);
            @(negedge clk); inc_x = gx; inc_y = gy; amp_mode = gm[0]; load = 1;
            @(negedge clk); load = 0;
            if (phase_bus !== gp || amp_bus !== ga) begin
                errors = errors + 1;
                if (errors < 5) $display("MISMATCH vec %0d: got %h exp %h", i, phase_bus, gp);
            end
        end
        $display("B=%0d: %0d vectors, %0d mismatches -> %s", B, NV, errors, errors ? "FAIL" : "PASS (bit-exact)");
        $finish;
    end
endmodule
