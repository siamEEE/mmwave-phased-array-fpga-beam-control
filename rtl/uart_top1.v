// uart_top1.v -- ONE beam_ctrl + UART, for the resource/timing table (Table III).
//
// Same pins and same UART protocol as uart_top.v, but only a single controller
// with resolution B. Change B below, re-run Synthesize + Place & Route, record.
//
// Why not beam_top.v for the table: its inc_x/inc_y come from a fixed ROM,
// so synthesis can pre-compute the outputs and shrink the controller. Here the
// inputs arrive at run time over UART, so the full controller must be built.
module uart_top1 #(
    parameter integer B   = 6,           // <<< change to 3, 4, 5, 6 for the four runs
    parameter integer F   = 16,
    parameter integer DIV = 234          // 27 MHz / 115200 baud
)(
    input  wire       clk,
    input  wire       uart_rx,
    output wire       uart_tx,
    output wire [5:0] led_n
);
    reg [3:0] por = 4'd0;
    wire rst_n = &por;
    always @(posedge clk) if (!rst_n) por <= por + 1'b1;

    wire [7:0] rx_data;  wire rx_stb;
    reg  [7:0] tx_data = 8'd0;  reg tx_stb = 1'b0;  wire tx_busy;
    uart_rx #(.DIV(DIV)) u_rx (.clk(clk), .rst_n(rst_n), .rx(uart_rx),
                               .data(rx_data), .stb(rx_stb));
    uart_tx #(.DIV(DIV)) u_tx (.clk(clk), .rst_n(rst_n), .data(tx_data), .stb(tx_stb),
                               .tx(uart_tx), .busy(tx_busy));

    reg  [F-1:0] inc_x = 0, inc_y = 0;
    reg          amp_mode = 1'b0;
    reg          load = 1'b0;
    wire [16*B-1:0] pb;  wire [31:0] ab;  wire vld;

    beam_ctrl #(.N(4), .F(F), .B(B)) u_ctrl (.clk(clk), .rst_n(rst_n), .load(load),
        .inc_x(inc_x), .inc_y(inc_y), .amp_mode(amp_mode),
        .phase_bus(pb), .amp_bus(ab), .valid(vld));

    wire [127:0] result = {pb, ab};      // zero-extended to 128 bits, same reply format

    localparam [1:0] S_RX = 2'd0, S_WAIT = 2'd1, S_TX = 2'd2;
    reg [1:0]   st = S_RX;
    reg [2:0]   nrx = 0;
    reg [4:0]   ntx = 0;
    reg [127:0] out = 0;
    reg [18:0]  idle = 0;
    reg [5:0]   nvec = 0;
    localparam [18:0] TIMEOUT = 19'd270000;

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
                        3'd0: amp_mode    <= rx_data[4];   // B bits in byte 0 ignored here
                        3'd1: inc_x[15:8] <= rx_data;
                        3'd2: inc_x[7:0]  <= rx_data;
                        3'd3: inc_y[15:8] <= rx_data;
                        3'd4: inc_y[7:0]  <= rx_data;
                        default: ;
                    endcase
                    if (nrx == 3'd4) begin nrx <= 0; load <= 1'b1; st <= S_WAIT; end
                    else nrx <= nrx + 1'b1;
                end else if (nrx != 0) begin
                    if (idle == TIMEOUT) begin nrx <= 0; idle <= 0; end
                    else idle <= idle + 1'b1;
                end
            end
            S_WAIT: if (vld) begin out <= result; ntx <= 0; st <= S_TX; end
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
