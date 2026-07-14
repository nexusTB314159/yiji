`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:07:54
// Design Name: 
// Module Name: if_id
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


module if_id(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cpu_en,
    input  wire        write_en,
    input  wire        flush,
    input  wire [31:0] if_pc,
    input  wire [31:0] if_inst,
    output reg  [31:0] id_pc,
    output reg  [31:0] id_inst
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        id_pc   <= 32'b0;
        id_inst <= 32'b0;
    end
    else if (cpu_en) begin
        if (flush) begin
            id_pc   <= 32'b0;
            id_inst <= 32'b0;
        end
        else if (write_en) begin
            id_pc   <= if_pc;
            id_inst <= if_inst;
        end
    end
end

endmodule
