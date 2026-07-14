`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:08:19
// Design Name: 
// Module Name: imm_ext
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


module imm_ext(
    input  wire [31:0] inst,
    output reg  [31:0] imm
);

wire [5:0] opcode;
assign opcode = inst[31:26];

always @(*) begin
    case (opcode)
        // Zero-extended logical immediates.
        6'b001100, // andi
        6'b001101, // ori
        6'b001110: // xori
            imm = {16'b0, inst[15:0]};

        // Sign-extended arithmetic/address immediates.
        6'b001001, // addiu
        6'b100000, // lb
        6'b101000, // sb
        6'b100011, // lw
        6'b101011: // sw
            imm = {{16{inst[15]}}, inst[15:0]};

        // Branch offset: sign extension followed by left shift by 2.
        6'b000100, // beq
        6'b000101, // bne
        6'b000111: // bgtz
            imm = {{14{inst[15]}}, inst[15:0], 2'b00};

        // Keep the original interface useful for LUI as well.
        6'b001111:
            imm = {inst[15:0], 16'b0};

        default:
            imm = 32'b0;
    endcase
end

endmodule
