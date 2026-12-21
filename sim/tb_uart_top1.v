`timescale 1ns/1ps
// tb_uart_top1.v -- pretends to be the PC: replays golden_B<BT>.hex over UART
// into uart_top1 (one controller of resolution BT). Default DIV = 8 keeps the run short.
// Compile with -P tb_uart_top1.BT=<3..6>.
module tb_uart_top1;
    parameter  integer DIV  = 8;            // short bit time so the sim runs fast
    parameter  integer NV   = 726;          // vectors per golden file
    parameter  integer BT   = 6;            // resolution of the single controller
    localparam real    TBIT = DIV * 37.0;   // ns per UART bit (clock period 37 ns)

    reg  clk = 0, rx = 1;
    wire tx;  wire [5:0] led_n;
    uart_top1 #(.B(BT), .DIV(DIV)) dut (.clk(clk), .uart_rx(rx), .uart_tx(tx), .led_n(led_n));
    always #18.5 clk = ~clk;                // 27 MHz

    task automatic send_byte(input [7:0] b);
        integer j;
        begin
            rx = 1'b0; #(TBIT);                                  // start bit
            for (j = 0; j < 8; j = j + 1) begin rx = b[j]; #(TBIT); end
            rx = 1'b1; #(TBIT);                                  // stop bit
        end
    endtask

    task automatic recv_byte(output [7:0] b);
        integer j;
        begin
            @(negedge tx); #(TBIT * 1.5);                        // to middle of bit 0
            for (j = 0; j < 8; j = j + 1) begin b[j] = tx; #(TBIT); end
        end
    endtask

    integer fd, r, i, Bv, k, errors = 0, total = 0;
    reg [15:0]  gx, gy;  reg [31:0] gm;
    reg [95:0]  gp;      reg [31:0] ga;
    reg [127:0] got;     reg [7:0]  b;

    initial begin
        #2000;
        for (Bv = BT; Bv <= BT; Bv = Bv + 1) begin
            fd = $fopen($sformatf("golden_B%0d.hex", Bv), "r");
            if (fd == 0) begin $display("cannot open golden_B%0d.hex", Bv); $finish; end
            for (i = 0; i < NV; i = i + 1) begin
                r = $fscanf(fd, "%h %h %d %h %h\n", gx, gy, gm, gp, ga);
                fork
                    begin                                        // PC -> FPGA
                        send_byte({3'b000, gm[0], 1'b0, Bv[2:0]});
                        send_byte(gx[15:8]); send_byte(gx[7:0]);
                        send_byte(gy[15:8]); send_byte(gy[7:0]);
                    end
                    begin                                        // FPGA -> PC
                        for (k = 0; k < 16; k = k + 1) begin
                            recv_byte(b); got = {got[119:0], b};
                        end
                    end
                join
                if (got !== {gp, ga}) begin
                    errors = errors + 1;
                    if (errors <= 5)
                        $display("MISMATCH B=%0d vec %0d: got %h exp %h", Bv, i, got, {gp, ga});
                end
                total = total + 1;
            end
            $fclose(fd);
        end
        $display("%0d vectors over UART, %0d mismatches -> %s", total, errors, errors ? "FAIL" : "PASS");
        $finish;
    end
endmodule
