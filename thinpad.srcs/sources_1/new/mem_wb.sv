`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:09:05
// Design Name: 
// Module Name: mem_wb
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


module mem_wb(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cpu_en,
    input  wire [31:0] mem_alu_result,
    input  wire [31:0] mem_ram_rdata,
    input  wire [4:0]  mem_write_addr,
    input  wire        mem_reg_write,
    input  wire        mem_mem_to_reg,
    input  wire        mem_lui,
    input  wire [31:0] mem_lui_data,
    output reg  [31:0] wb_alu_result,
    output reg  [31:0] wb_ram_rdata,
    output reg  [4:0]  wb_write_addr,
    output reg         wb_reg_write,
    output reg         wb_mem_to_reg,
    output reg         wb_lui,
    output reg  [31:0] wb_lui_data
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        wb_alu_result <= 32'b0;
        wb_ram_rdata  <= 32'b0;
        wb_write_addr <= 5'b0;
        wb_reg_write  <= 1'b0;
        wb_mem_to_reg <= 1'b0;
        wb_lui        <= 1'b0;
        wb_lui_data   <= 32'b0;
    end
    else if (cpu_en) begin
        wb_alu_result <= mem_alu_result;
        wb_ram_rdata  <= mem_ram_rdata;
        wb_write_addr <= mem_write_addr;
        wb_reg_write  <= mem_reg_write;
        wb_mem_to_reg <= mem_mem_to_reg;
        wb_lui        <= mem_lui;
        wb_lui_data   <= mem_lui_data;
    end
end

endmodule
