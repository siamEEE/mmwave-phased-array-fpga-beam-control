// uart_tx.v -- 8N1 UART transmitter.
module uart_tx #(parameter integer DIV = 234) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] data,        // byte to send
    input  wire       stb,         // 1-cycle pulse: start sending `data` (ignored while busy)
    output reg        tx = 1'b1,   // serial line out (idle high)
    output wire       busy
);
    reg [15:0] cnt   = 0;
    reg [3:0]  bit_i = 0;
    reg [9:0]  sr    = 10'h3FF;    // {stop, data[7:0], start}, shifted out LSB first
    reg        run   = 1'b0;
    assign busy = run;
    always @(posedge clk) begin
        if (!rst_n) begin
            tx <= 1'b1; run <= 1'b0; cnt <= 0; bit_i <= 0;
        end else if (!run) begin
            tx <= 1'b1;
            if (stb) begin sr <= {1'b1, data, 1'b0}; run <= 1'b1; cnt <= 0; bit_i <= 0; end
        end else begin
            tx <= sr[0];
            if (cnt == DIV-1) begin
                cnt <= 0; sr <= {1'b1, sr[9:1]};
                if (bit_i == 9) run <= 1'b0; else bit_i <= bit_i + 1'b1;
            end else cnt <= cnt + 1'b1;
        end
    end
endmodule
