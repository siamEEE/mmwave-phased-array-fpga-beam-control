// uart_rx.v -- 8N1 UART receiver. DIV = clock cycles per bit (27 MHz / 115200 = 234).
module uart_rx #(parameter integer DIV = 234) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx,          // serial line in (idle high)
    output reg  [7:0] data,        // received byte
    output reg        stb          // 1-cycle pulse when `data` is new
);
    reg [1:0]  sync  = 2'b11;      // 2-flop synchroniser (rx is asynchronous to clk)
    reg [15:0] cnt   = 0;          // counts clock cycles within one bit
    reg [3:0]  bit_i = 0;          // 0 = start bit, 1..8 = data bits, 9 = stop bit
    reg        busy  = 1'b0;
    reg [7:0]  sr    = 0;
    always @(posedge clk) begin
        sync <= {sync[0], rx};
        stb  <= 1'b0;
        if (!rst_n) begin
            busy <= 1'b0; cnt <= 0; bit_i <= 0;
        end else if (!busy) begin
            if (!sync[1]) begin busy <= 1'b1; cnt <= DIV/2; bit_i <= 0; end  // falling edge = start
        end else if (cnt == DIV-1) begin                                     // middle of a bit
            cnt <= 0;
            if (bit_i == 0) begin
                if (sync[1]) busy <= 1'b0;          // line went high again: glitch, abort
                bit_i <= 1;
            end else if (bit_i <= 8) begin
                sr    <= {sync[1], sr[7:1]};        // LSB is sent first
                bit_i <= bit_i + 1'b1;
            end else begin
                busy <= 1'b0;
                if (sync[1]) begin data <= sr; stb <= 1'b1; end   // stop bit must be high
            end
        end else cnt <= cnt + 1'b1;
    end
endmodule
