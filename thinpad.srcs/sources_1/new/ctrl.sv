`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:02:24
// Design Name: 
// Module Name: ctrl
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


module ctrl(
    input  wire [31:0] inst,

    output reg         reg_dst,
    output reg         reg_write,
    output reg         alu_src,

    output reg         mem_write,
    output reg         mem_to_reg,
    output reg         mem_byte,

    output reg         branch,
    output reg         jump,
    output reg         jump_reg,
    output reg         jump_link,

    output reg         lui,
    output reg  [3:0]  alu_op
);

wire [5:0] opcode;
wire [5:0] funct;
wire [4:0] rt;

assign opcode = inst[31:26];
assign funct  = inst[5:0];
assign rt     = inst[20:16];

localparam [3:0] ALU_ADD = 4'b0000;
localparam [3:0] ALU_SUB = 4'b0001;
localparam [3:0] ALU_AND = 4'b0010;
localparam [3:0] ALU_OR  = 4'b0011;
localparam [3:0] ALU_XOR = 4'b0100;
localparam [3:0] ALU_SLL = 4'b0110;
localparam [3:0] ALU_SRL = 4'b0111;

always @(*) begin
    // Safe defaults: unsupported instructions have no side effects.
    reg_dst    = 1'b0;
    reg_write  = 1'b0;
    alu_src    = 1'b0;

    mem_write  = 1'b0;
    mem_to_reg = 1'b0;
    mem_byte   = 1'b0;

    branch     = 1'b0;
    jump       = 1'b0;
    jump_reg   = 1'b0;
    jump_link  = 1'b0;

    lui        = 1'b0;
    alu_op     = ALU_ADD;

    case (opcode)
        6'b000000: begin
            case (funct)
                6'b100001: begin // addu
                    reg_dst   = 1'b1;
                    reg_write = 1'b1;
                    alu_op    = ALU_ADD;
                end

                6'b100100: begin // and
                    reg_dst   = 1'b1;
                    reg_write = 1'b1;
                    alu_op    = ALU_AND;
                end

                6'b100101: begin // or
                    reg_dst   = 1'b1;
                    reg_write = 1'b1;
                    alu_op    = ALU_OR;
                end

                6'b100110: begin // xor
                    reg_dst   = 1'b1;
                    reg_write = 1'b1;
                    alu_op    = ALU_XOR;
                end

                6'b000000: begin // sll
                    reg_dst   = 1'b1;
                    reg_write = 1'b1;
                    alu_op    = ALU_SLL;
                end

                6'b000010: begin // srl
                    reg_dst   = 1'b1;
                    reg_write = 1'b1;
                    alu_op    = ALU_SRL;
                end

                6'b001000: begin // jr
                    jump      = 1'b1;
                    jump_reg  = 1'b1;
                end

                default: begin
                    // Unsupported R-type instruction.
                end
            endcase
        end

        6'b001100: begin // andi
            reg_write = 1'b1;
            alu_src   = 1'b1;
            alu_op    = ALU_AND;
        end

        6'b001101: begin // ori
            reg_write = 1'b1;
            alu_src   = 1'b1;
            alu_op    = ALU_OR;
        end

        6'b001110: begin // xori
            reg_write = 1'b1;
            alu_src   = 1'b1;
            alu_op    = ALU_XOR;
        end

        6'b001111: begin // lui
            reg_write = 1'b1;
            lui       = 1'b1;
        end

        6'b001001: begin // addiu
            reg_write = 1'b1;
            alu_src   = 1'b1;
            alu_op    = ALU_ADD;
        end

        6'b000100: begin // beq
            branch = 1'b1;
            alu_op = ALU_SUB;
        end

        6'b000101: begin // bne
            branch = 1'b1;
            alu_op = ALU_SUB;
        end

        6'b000111: begin // bgtz, valid only when rt == 0
            if (rt == 5'b00000)
                branch = 1'b1;
        end

        6'b000010: begin // j
            jump = 1'b1;
        end

        6'b000011: begin // jal
            jump      = 1'b1;
            jump_link = 1'b1;
            reg_write = 1'b1;
        end

        6'b100000: begin // lb
            reg_write  = 1'b1;
            alu_src    = 1'b1;
            mem_to_reg = 1'b1;
            mem_byte   = 1'b1;
            alu_op     = ALU_ADD;
        end

        6'b101000: begin // sb
            alu_src   = 1'b1;
            mem_write = 1'b1;
            mem_byte  = 1'b1;
            alu_op    = ALU_ADD;
        end

        6'b100011: begin // lw
            reg_write  = 1'b1;
            alu_src    = 1'b1;
            mem_to_reg = 1'b1;
            alu_op     = ALU_ADD;
        end

        6'b101011: begin // sw
            alu_src   = 1'b1;
            mem_write = 1'b1;
            alu_op    = ALU_ADD;
        end

        default: begin
            // Unsupported instruction.
        end
    endcase
end

endmodule