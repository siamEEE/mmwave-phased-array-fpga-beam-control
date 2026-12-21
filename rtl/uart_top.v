// uart_top.v -- Tang Nano 9K hardware test harness for beam_ctrl.
//
// The PC sends one test vector as 5 bytes:
//     byte 0 : {3'b000, amp_mode, 1'b0, B[2:0]}     B = 3,4,5 or 6
//     byte 1 : inc_x[15:8]    byte 2 : inc_x[7:0]
//     byte 3 : inc_y[15:8]    byte 4 : inc_y[7:0]
// The FPGA replies with 16 bytes, most significant byte first:
//     {phase_bus zero-extended to 96 bits, amp_bus[31:0]}
// That is exactly columns 4 and 5 of golden_B*.hex, so the PC can compare directly.
//
// beam_ctrl.v is used unchanged. Four copies (B = 3,4,5,6) run side by side,
// so one bitstream covers the whole resolution sweep.
module uart_top #(
    parameter integer F   = 16,
    parameter integer DIV = 234          // 27 MHz / 115200 baud
)(
    input  wire       clk,               // 27 MHz crystal
    input  wire       uart_rx,           // from PC (via BL702 USB bridge)
    output wire       uart_tx,           // to PC
    output wire [5:0] led_n              // onboard LEDs, active low: vectors answered
);
    // ---- power-on reset ------------------------------------------------------
    reg [3:0] por = 4'd0;
    wire rst_n = &por;
    always @(posedge clk) if (!rst_n) por <= por + 1'b1;

    // ---- UART ----------------------------------------------------------------
    wire [7:0] rx_data;  wire rx_stb;
    reg  [7:0] tx_data = 8'd0;  reg tx_stb = 1'b0;  wire tx_busy;
    uart_rx #(.DIV(DIV)) u_rx (.clk(clk), .rst_n(rst_n), .rx(uart_rx),
                               .data(rx_data), .stb(rx_stb));
    uart_tx #(.DIV(DIV)) u_tx (.clk(clk), .rst_n(rst_n), .data(tx_data), .stb(tx_stb),
                               .tx(uart_tx), .busy(tx_busy));

    // ---- four controllers, one per resolution --------------------------------
    reg  [F-1:0] inc_x = 0, inc_y = 0;
    reg          amp_mode = 1'b0;
    reg  [2:0]   bsel = 3'd6;
    reg          load = 1'b0;

    wire [16*3-1:0] p3;  wire [16*4-1:0] p4;  wire [16*5-1:0] p5;  wire [16*6-1:0] p6;
    wire [31:0] a3, a4, a5, a6;
    wire v3, v4, v5, v6;

    beam_ctrl #(.N(4), .F(F), .B(3)) c3 (.clk(clk), .rst_n(rst_n), .load(load),
        .inc_x(inc_x), .inc_y(inc_y), .amp_mode(amp_mode),
        .phase_bus(p3), .amp_bus(a3), .valid(v3));
    beam_ctrl #(.N(4), .F(F), .B(4)) c4 (.clk(clk), .rst_n(rst_n), .load(load),
        .inc_x(inc_x), .inc_y(inc_y), .amp_mode(amp_mode),
        .phase_bus(p4), .amp_bus(a4), .valid(v4));
    beam_ctrl #(.N(4), .F(F), .B(5)) c5 (.clk(clk), .rst_n(rst_n), .load(load),
        .inc_x(inc_x), .inc_y(inc_y), .amp_mode(amp_mode),
        .phase_bus(p5), .amp_bus(a5), .valid(v5));
    beam_ctrl #(.N(4), .F(F), .B(6)) c6 (.clk(clk), .rst_n(rst_n), .load(load),
        .inc_x(inc_x), .inc_y(inc_y), .amp_mode(amp_mode),
        .phase_bus(p6), .amp_bus(a6), .valid(v6));

    // pick the copy the PC asked for (unknown B -> all zeros, PC will flag it)
    reg [127:0] result;
    always @* begin
        case (bsel)
            3'd3:    result = {48'd0, p3, a3};
            3'd4:    result = {32'd0, p4, a4};
            3'd5:    result = {16'd0, p5, a5};
            3'd6:    result = {       p6, a6};
            default: result = 128'd0;
        endcase
    end

    // ---- protocol state machine ---------------------------------------------
    localparam [1:0] S_RX = 2'd0, S_WAIT = 2'd1, S_TX = 2'd2;
    reg [1:0]   st = S_RX;
    reg [2:0]   nrx = 0;               // bytes of the current command received
    reg [4:0]   ntx = 0;               // bytes of the reply sent
    reg [127:0] out = 0;               // reply shift register
    reg [18:0]  idle = 0;              // resync timer: drop a half-received command
    reg [5:0]   nvec = 0;              // vectors answered (shown on LEDs)
    localparam [18:0] TIMEOUT = 19'd270000;   // 10 ms at 27 MHz

    always @(posedge clk) begin
        load   <= 1'b0;
        tx_stb <= 1'b0;
        if (!rst_n) begin
            st <= S_RX; nrx <= 0; ntx <= 0; idle <= 0; nvec <= 0;
        end else case (st)
            S_RX: begin
                if (rx_stb) begin
                    idle <= 0;
                    case (nrx)
                        3'd0: begin bsel <= rx_data[2:0]; amp_mode <= rx_data[4]; end
                        3'd1: inc_x[15:8] <= rx_data;
                        3'd2: inc_x[7:0]  <= rx_data;
                        3'd3: inc_y[15:8] <= rx_data;
                        3'd4: inc_y[7:0]  <= rx_data;
                        default: ;
                    endcase
                    if (nrx == 3'd4) begin nrx <= 0; load <= 1'b1; st <= S_WAIT; end
                    else nrx <= nrx + 1'b1;
                end else if (nrx != 0) begin
                    // a stray byte left us mid-command: after 10 ms of silence, start over
                    if (idle == TIMEOUT) begin nrx <= 0; idle <= 0; end
                    else idle <= idle + 1'b1;
                end
            end
            S_WAIT: if (v3) begin out <= result; ntx <= 0; st <= S_TX; end
            S_TX: if (!tx_busy && !tx_stb) begin
                tx_data <= out[127:120];
                tx_stb  <= 1'b1;
                out     <= {out[119:0], 8'd0};
                if (ntx == 5'd15) begin st <= S_RX; nvec <= nvec + 1'b1; end
                else ntx <= ntx + 1'b1;
            end
            default: st <= S_RX;
        endcase
    end

    assign led_n = ~nvec;
endmodule
