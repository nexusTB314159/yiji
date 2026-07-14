`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:06:33
// Design Name: 
// Module Name: forwarding_unit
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


module forwarding_unit(
    input  wire       ex_mem_reg_write,
    input  wire [4:0] ex_mem_rd,
    input  wire       mem_wb_reg_write,
    input  wire [4:0] mem_wb_rd,
    input  wire [4:0] id_ex_rs,
    input  wire [4:0] id_ex_rt,
    output reg  [1:0] forward_a,
    output reg  [1:0] forward_b
);

always @(*) begin
    forward_a = 2'b00;
    forward_b = 2'b00;

    if (ex_mem_reg_write && (ex_mem_rd != 5'd0) &&
        (ex_mem_rd == id_ex_rs))
        forward_a = 2'b10;
    else if (mem_wb_reg_write && (mem_wb_rd != 5'd0) &&
             (mem_wb_rd == id_ex_rs))
        forward_a = 2'b01;

    if (ex_mem_reg_write && (ex_mem_rd != 5'd0) &&
        (ex_mem_rd == id_ex_rt))
        forward_b = 2'b10;
    else if (mem_wb_reg_write && (mem_wb_rd != 5'd0) &&
             (mem_wb_rd == id_ex_rt))
        forward_b = 2'b01;
end

endmodule
