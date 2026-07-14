`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/12 14:08:40
// Design Name: 
// Module Name: inst_rom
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


module inst_rom(
    input  wire [9:0]  addr,
    output reg  [31:0] inst
);

always @(*) begin
    case (addr)
        10'h000: inst = 32'h2401000a; // addiu $1,$0,10
        10'h001: inst = 32'h24020014; // addiu $2,$0,20
        10'h002: inst = 32'h00221821; // addu  $3,$1,$2       -> 30
        10'h003: inst = 32'h00222024; // and   $4,$1,$2
        10'h004: inst = 32'h00222825; // or    $5,$1,$2
        10'h005: inst = 32'h00223026; // xor   $6,$1,$2
        10'h006: inst = 32'h30a7000f; // andi  $7,$5,0x000f
        10'h007: inst = 32'h340800f0; // ori   $8,$0,0x00f0
        10'h008: inst = 32'h390900ff; // xori  $9,$8,0x00ff
        10'h009: inst = 32'h00015080; // sll   $10,$1,2      -> 40
        10'h00a: inst = 32'h00025842; // srl   $11,$2,1      -> 10
        10'h00b: inst = 32'h3c0c1234; // lui   $12,0x1234

        10'h00c: inst = 32'hac030000; // sw    $3,0($0)
        10'h00d: inst = 32'h8c0d0000; // lw    $13,0($0)     -> 30
        10'h00e: inst = 32'ha0080001; // sb    $8,1($0)       -> store 0xf0
        10'h00f: inst = 32'h800e0001; // lb    $14,1($0)     -> 0xfffffff0

        10'h010: inst = 32'h11a30001; // beq   $13,$3,+1     -> taken
        10'h011: inst = 32'h240f0001; // flushed
        10'h012: inst = 32'h14220001; // bne   $1,$2,+1      -> taken
        10'h013: inst = 32'h240f0002; // flushed
        10'h014: inst = 32'h1c200001; // bgtz  $1,+1         -> taken
        10'h015: inst = 32'h240f0003; // flushed

        10'h016: inst = 32'h0c00001a; // jal   function(0x1a), $31=0x5c
        10'h017: inst = 32'h24100004; // executes after jr returns
        10'h018: inst = 32'h0800001d; // j     end
        10'h019: inst = 32'h24110005; // flushed

        10'h01a: inst = 32'h24120006; // function: addiu $18,$0,6
        10'h01b: inst = 32'h03e00008; // jr    $31
        10'h01c: inst = 32'h24130007; // flushed

        10'h01d: inst = 32'h0800001d; // end: j end
        default: inst = 32'h00000000; // nop = sll $0,$0,0
    endcase
end

endmodule
