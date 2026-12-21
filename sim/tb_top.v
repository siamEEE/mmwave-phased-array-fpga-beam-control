`timescale 1ns/1ps
// tb_top.v -- presses the button on beam_top and prints the serial frames it sends.
module tb_top;
    localparam B = 6, W = 16*(B+2);
    reg clk = 0, btn_n = 1;
    wire sclk, sdo, le; wire [5:0] led_n;
    beam_top #(.B(B), .NBEAM(7), .DEB(4)) dut (.clk(clk), .btn_n(btn_n), .sclk(sclk), .sdo(sdo), .le(le), .led_n(led_n));
    always #18.5 clk = ~clk;
    reg [W-1:0] frame; integer nb = 0, f = 0;
    always @(posedge sclk) begin frame <= {frame[W-2:0], sdo}; nb <= nb + 1; end
    always @(posedge le) begin
        #1 $display("frame %0d (beam idx %0d, %0d bits): %h", f, ~led_n & 6'h3F, nb, frame);
        nb = 0; f = f + 1;
    end
    initial begin
        #20000;                       // beam 0 (0 deg) frame after power-on
        btn_n = 0; #600; btn_n = 1;   // press -> beam 1 (+30 deg)
        #20000; $finish;
    end
endmodule
