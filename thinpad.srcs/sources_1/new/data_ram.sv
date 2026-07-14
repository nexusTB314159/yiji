`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:03:07
// Design Name: 
// Module Name: data_ram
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


module data_ram(
    input  wire        clk,
    input  wire [9:0]  addr,
    input  wire [1:0]  byte_offset,
    input  wire [31:0] wdata,
    input  wire        we,
    input  wire        byte_we,
    output wire [31:0] rdata
);

reg [7:0] mem0 [0:1023];
reg [7:0] mem1 [0:1023];
reg [7:0] mem2 [0:1023];
reg [7:0] mem3 [0:1023];

integer i;
initial begin
    for (i = 0; i < 1024; i = i + 1) begin
        mem0[i] = 8'b0;
        mem1[i] = 8'b0;
        mem2[i] = 8'b0;
        mem3[i] = 8'b0;
    end
end

always @(posedge clk) begin
    if (we) begin
        if (byte_we) begin
            case (byte_offset)
                2'b00: mem0[addr] <= wdata[7:0];
                2'b01: mem1[addr] <= wdata[7:0];
                2'b10: mem2[addr] <= wdata[7:0];
                2'b11: mem3[addr] <= wdata[7:0];
            endcase
        end
        else begin
            mem0[addr] <= wdata[7:0];
            mem1[addr] <= wdata[15:8];
            mem2[addr] <= wdata[23:16];
            mem3[addr] <= wdata[31:24];
        end
    end
end

assign rdata = {mem3[addr], mem2[addr], mem1[addr], mem0[addr]};

endmodule
