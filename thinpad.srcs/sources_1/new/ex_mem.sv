`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:03:53
// Design Name: 
// Module Name: ex_mem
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


module ex_mem(
    input wire clk,
    input wire rst_n,
    input wire cpu_en,

    input wire [31:0] ex_alu_result,
    input wire [31:0] ex_rdata2,
    input wire [4:0]  ex_write_addr,

    input wire ex_reg_write,
    input wire ex_mem_write,
    input wire ex_mem_to_reg,
    input wire ex_mem_byte,
    input wire ex_lui,
    input wire [31:0] ex_lui_data,

    output reg [31:0] mem_alu_result,
    output reg [31:0] mem_rdata2,
    output reg [4:0]  mem_write_addr,

    output reg mem_reg_write,
    output reg mem_mem_write,
    output reg mem_mem_to_reg,
    output reg mem_mem_byte,
    output reg mem_lui,
    output reg [31:0] mem_lui_data
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        mem_alu_result <= 32'b0;
        mem_rdata2     <= 32'b0;
        mem_write_addr <= 5'b0;
        mem_reg_write  <= 1'b0;
        mem_mem_write  <= 1'b0;
        mem_mem_to_reg <= 1'b0;
        mem_mem_byte   <= 1'b0;
        mem_lui        <= 1'b0;
        mem_lui_data   <= 32'b0;
    end
    else if (cpu_en) begin
        mem_alu_result <= ex_alu_result;
        mem_rdata2     <= ex_rdata2;
        mem_write_addr <= ex_write_addr;
        mem_reg_write  <= ex_reg_write;
        mem_mem_write  <= ex_mem_write;
        mem_mem_to_reg <= ex_mem_to_reg;
        mem_mem_byte   <= ex_mem_byte;
        mem_lui        <= ex_lui;
        mem_lui_data   <= ex_lui_data;
    end
end

endmodule
