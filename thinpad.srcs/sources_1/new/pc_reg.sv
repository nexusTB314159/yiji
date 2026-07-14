`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:09:26
// Design Name: 
// Module Name: pc_reg
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module pc_reg(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cpu_en,
    input  wire        en,
    input  wire [31:0] next_pc,
    output reg  [31:0] pc
);

always @(posedge clk or negedge rst_n) begin
    // 测试脚本把程序写入 BaseRAM 起始地址，复位后必须从该地址取指。
    if (!rst_n)
        pc <= 32'h80000000;
    else if (cpu_en && en)
        pc <= next_pc;
end

endmodule
