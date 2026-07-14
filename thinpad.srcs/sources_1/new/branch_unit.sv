`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:01:17
// Design Name: 
// Module Name: branch_unit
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


module branch_unit(
    input  wire [31:0] pc,
    input  wire [31:0] imm,

    input  wire [31:0] rdata1,
    input  wire [31:0] rdata2,

    input  wire        branch,
    input  wire        jump,
    input  wire        jump_reg,

    input  wire [5:0]  opcode,
    input  wire [31:0] inst,

    output reg         branch_taken,
    output wire [31:0] branch_target,
    output wire [31:0] jump_target
);

wire [31:0] pc_plus4;
wire [31:0] direct_jump_target;

assign pc_plus4 = pc + 32'd4;
assign branch_target = pc_plus4 + imm;

assign direct_jump_target = {
    pc_plus4[31:28],
    inst[25:0],
    2'b00
};

// jr uses forwarded rs data; j/jal use the instruction target field.
assign jump_target = jump_reg ? rdata1 : direct_jump_target;

always @(*) begin
    branch_taken = 1'b0;

    if (branch) begin
        case (opcode)
            6'b000100: // beq
                branch_taken = (rdata1 == rdata2);

            6'b000101: // bne
                branch_taken = (rdata1 != rdata2);

            6'b000111: // bgtz
                branch_taken = (inst[20:16] == 5'b0) &&
                               ($signed(rdata1) > 32'sd0);

            default:
                branch_taken = 1'b0;
        endcase
    end
end


endmodule
