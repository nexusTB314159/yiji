`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:07:10
// Design Name: 
// Module Name: hazard_unit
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


module hazard_unit(
    input  wire [31:0] if_id_inst,

    input  wire        id_ex_reg_write,
    input  wire        id_ex_mem_to_reg,
    input  wire [4:0]  id_ex_write_addr,

    input  wire        ex_mem_reg_write,
    input  wire        ex_mem_mem_to_reg,
    input  wire [4:0]  ex_mem_write_addr,

    output reg         pc_write,
    output reg         if_id_write,
    output reg         stall
);

wire [5:0] opcode;
wire [5:0] funct;
wire [4:0] rs;
wire [4:0] rt;

reg uses_rs;
reg uses_rt;
reg id_control_transfer;

reg load_use_hazard;
reg control_ex_hazard;
reg control_mem_load_hazard;

assign opcode = if_id_inst[31:26];
assign funct  = if_id_inst[5:0];
assign rs     = if_id_inst[25:21];
assign rt     = if_id_inst[20:16];

always @(*) begin
    uses_rs = 1'b0;
    uses_rt = 1'b0;
    id_control_transfer = 1'b0;

    case (opcode)
        6'b000000: begin
            case (funct)
                6'b100001, // addu
                6'b100100, // and
                6'b100101, // or
                6'b100110: begin // xor
                    uses_rs = 1'b1;
                    uses_rt = 1'b1;
                end

                6'b000000, // sll
                6'b000010: begin // srl
                    uses_rt = 1'b1;
                end

                6'b001000: begin // jr
                    uses_rs = 1'b1;
                    id_control_transfer = 1'b1;
                end

                default: begin
                end
            endcase
        end

        6'b001100, // andi
        6'b001101, // ori
        6'b001110, // xori
        6'b001001, // addiu
        6'b100000, // lb
        6'b100011: begin // lw
            uses_rs = 1'b1;
        end

        6'b101000, // sb
        6'b101011: begin // sw
            uses_rs = 1'b1;
            uses_rt = 1'b1;
        end

        6'b000100, // beq
        6'b000101: begin // bne
            uses_rs = 1'b1;
            uses_rt = 1'b1;
            id_control_transfer = 1'b1;
        end

        6'b000111: begin // bgtz
            uses_rs = 1'b1;
            id_control_transfer = 1'b1;
        end

        default: begin
            // lui, j and jal do not read a GPR operand.
        end
    endcase

    load_use_hazard =
        id_ex_mem_to_reg &&
        id_ex_reg_write &&
        (id_ex_write_addr != 5'd0) &&
        ((uses_rs && (id_ex_write_addr == rs)) ||
         (uses_rt && (id_ex_write_addr == rt)));

    // Branches and jr are resolved in ID. The EX result is not yet
    // available to the ID comparator, so wait until it reaches MEM.
    control_ex_hazard =
        id_control_transfer &&
        id_ex_reg_write &&
        (id_ex_write_addr != 5'd0) &&
        ((uses_rs && (id_ex_write_addr == rs)) ||
         (uses_rt && (id_ex_write_addr == rt)));

    // A load in MEM still has only its address in mem_alu_result.
    // Wait one more cycle so the loaded value reaches WB.
    control_mem_load_hazard =
        id_control_transfer &&
        ex_mem_reg_write &&
        ex_mem_mem_to_reg &&
        (ex_mem_write_addr != 5'd0) &&
        ((uses_rs && (ex_mem_write_addr == rs)) ||
         (uses_rt && (ex_mem_write_addr == rt)));

    stall = load_use_hazard |
            control_ex_hazard |
            control_mem_load_hazard;

    pc_write    = ~stall;
    if_id_write = ~stall;
end

endmodule
