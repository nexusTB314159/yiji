`timescale 1ns / 1ps

// 简单的全双工 UART，格式固定为 8 个数据位、1 个停止位、无校验位。
// 串口逻辑始终使用真实外部时钟，不使用 CPU 的 cpu_ce，因此波特率不会被减半。
module uart_9600 #(
    parameter integer CLOCK_FREQ_HZ = 50_000_000,
    parameter integer BAUD_RATE     = 9600
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rxd,
    output wire       txd,

    input  wire [7:0] tx_data,
    input  wire       tx_valid,
    output wire       tx_ready,

    output reg  [7:0] rx_data,
    output reg        rx_valid,
    input  wire       rx_pop
);

localparam integer CLKS_PER_BIT = (CLOCK_FREQ_HZ + BAUD_RATE / 2) / BAUD_RATE;
localparam integer COUNT_WIDTH  = (CLKS_PER_BIT <= 2) ? 1 : $clog2(CLKS_PER_BIT);

//====================================================
// 发送器
//====================================================
reg [COUNT_WIDTH-1:0] tx_count;
reg [3:0]             tx_bit_index;
reg [9:0]             tx_shift;
reg                   tx_busy;

assign tx_ready = ~tx_busy;
assign txd      = tx_busy ? tx_shift[0] : 1'b1;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        tx_count     <= {COUNT_WIDTH{1'b0}};
        tx_bit_index <= 4'd0;
        tx_shift     <= 10'h3ff;
        tx_busy      <= 1'b0;
    end
    else if (!tx_busy) begin
        if (tx_valid) begin
            // 发送顺序：起始位0、数据位bit0到bit7、停止位1。
            tx_shift     <= {1'b1, tx_data, 1'b0};
            tx_count     <= CLKS_PER_BIT - 1;
            tx_bit_index <= 4'd0;
            tx_busy      <= 1'b1;
        end
    end
    else if (tx_count != 0) begin
        tx_count <= tx_count - 1'b1;
    end
    else if (tx_bit_index == 4'd9) begin
        tx_busy <= 1'b0;
    end
    else begin
        tx_shift     <= {1'b1, tx_shift[9:1]};
        tx_count     <= CLKS_PER_BIT - 1;
        tx_bit_index <= tx_bit_index + 1'b1;
    end
end

//====================================================
// 接收器
//====================================================
localparam [1:0] RX_IDLE  = 2'd0;
localparam [1:0] RX_START = 2'd1;
localparam [1:0] RX_DATA  = 2'd2;
localparam [1:0] RX_STOP  = 2'd3;

reg                    rxd_meta;
reg                    rxd_sync;
reg [1:0]              rx_state;
reg [COUNT_WIDTH-1:0]  rx_count;
reg [2:0]              rx_bit_index;
reg [7:0]              rx_shift;

// 两级同步器降低异步串口输入带来的亚稳态风险。
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rxd_meta <= 1'b1;
        rxd_sync <= 1'b1;
    end
    else begin
        rxd_meta <= rxd;
        rxd_sync <= rxd_meta;
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rx_data      <= 8'b0;
        rx_valid     <= 1'b0;
        rx_state     <= RX_IDLE;
        rx_count     <= {COUNT_WIDTH{1'b0}};
        rx_bit_index <= 3'd0;
        rx_shift     <= 8'b0;
    end
    else begin
        if (rx_pop)
            rx_valid <= 1'b0;

        case (rx_state)
            RX_IDLE: begin
                if (!rxd_sync) begin
                    // 半个比特后再次确认起始位，滤除窄脉冲干扰。
                    rx_count <= (CLKS_PER_BIT / 2) - 1;
                    rx_state <= RX_START;
                end
            end

            RX_START: begin
                if (rx_count != 0) begin
                    rx_count <= rx_count - 1'b1;
                end
                else if (!rxd_sync) begin
                    rx_count     <= CLKS_PER_BIT - 1;
                    rx_bit_index <= 3'd0;
                    rx_state     <= RX_DATA;
                end
                else begin
                    rx_state <= RX_IDLE;
                end
            end

            RX_DATA: begin
                if (rx_count != 0) begin
                    rx_count <= rx_count - 1'b1;
                end
                else begin
                    rx_shift[rx_bit_index] <= rxd_sync;
                    rx_count <= CLKS_PER_BIT - 1;
                    if (rx_bit_index == 3'd7)
                        rx_state <= RX_STOP;
                    else
                        rx_bit_index <= rx_bit_index + 1'b1;
                end
            end

            RX_STOP: begin
                if (rx_count != 0) begin
                    rx_count <= rx_count - 1'b1;
                end
                else begin
                    // 只在停止位有效时提交一个完整字节。
                    if (rxd_sync) begin
                        rx_data  <= rx_shift;
                        rx_valid <= 1'b1;
                    end
                    rx_state <= RX_IDLE;
                end
            end

            default: rx_state <= RX_IDLE;
        endcase
    end
end

endmodule
