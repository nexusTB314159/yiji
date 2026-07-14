`timescale 1ns / 1ps

// 覆盖图片中 21 条 MIPS-C3 指令的行为仿真。
// 该测试同时检查小端字节访问、分支/跳转延迟槽以及 jal 的 PC+8 返回地址。
module tb_mips_c3;

reg clk;
reg rst_n;
reg uart_rxd;
wire uart_txd;

wire [31:0] base_ram_data;
wire [19:0] base_ram_addr;
wire [3:0]  base_ram_be_n;
wire        base_ram_ce_n;
wire        base_ram_oe_n;
wire        base_ram_we_n;

wire [31:0] ext_ram_data;
wire [19:0] ext_ram_addr;
wire [3:0]  ext_ram_be_n;
wire        ext_ram_ce_n;
wire        ext_ram_oe_n;
wire        ext_ram_we_n;

reg [31:0] base_mem [0:1023];
reg [31:0] ext_mem  [0:1023];

integer i;
integer errors;

`ifdef CURRENT_NO_UART
// 用 -d CURRENT_NO_UART 可直接审计用户当前尚未加入串口的顶层。
pipeline_top dut (
    .clk(clk),
    .rst_n(rst_n),
    .base_ram_data(base_ram_data),
    .base_ram_addr(base_ram_addr),
    .base_ram_be_n(base_ram_be_n),
    .base_ram_ce_n(base_ram_ce_n),
    .base_ram_oe_n(base_ram_oe_n),
    .base_ram_we_n(base_ram_we_n),
    .ext_ram_data(ext_ram_data),
    .ext_ram_addr(ext_ram_addr),
    .ext_ram_be_n(ext_ram_be_n),
    .ext_ram_ce_n(ext_ram_ce_n),
    .ext_ram_oe_n(ext_ram_oe_n),
    .ext_ram_we_n(ext_ram_we_n)
);
`else
pipeline_top #(
    .CLOCK_FREQ_HZ(50_000_000)
) dut (
    .clk(clk),
    .rst_n(rst_n),
    .uart_rxd(uart_rxd),
    .uart_txd(uart_txd),
    .base_ram_data(base_ram_data),
    .base_ram_addr(base_ram_addr),
    .base_ram_be_n(base_ram_be_n),
    .base_ram_ce_n(base_ram_ce_n),
    .base_ram_oe_n(base_ram_oe_n),
    .base_ram_we_n(base_ram_we_n),
    .ext_ram_data(ext_ram_data),
    .ext_ram_addr(ext_ram_addr),
    .ext_ram_be_n(ext_ram_be_n),
    .ext_ram_ce_n(ext_ram_ce_n),
    .ext_ram_oe_n(ext_ram_oe_n),
    .ext_ram_we_n(ext_ram_we_n)
);
`endif

assign base_ram_data = (!base_ram_ce_n && !base_ram_oe_n && base_ram_we_n) ?
                       base_mem[base_ram_addr[9:0]] : 32'hzzzzzzzz;
assign ext_ram_data  = (!ext_ram_ce_n && !ext_ram_oe_n && ext_ram_we_n) ?
                       ext_mem[ext_ram_addr[9:0]] : 32'hzzzzzzzz;

always @(posedge clk) begin
    if (!base_ram_ce_n && !base_ram_we_n) begin
        if (!base_ram_be_n[0]) base_mem[base_ram_addr[9:0]][7:0]   <= base_ram_data[7:0];
        if (!base_ram_be_n[1]) base_mem[base_ram_addr[9:0]][15:8]  <= base_ram_data[15:8];
        if (!base_ram_be_n[2]) base_mem[base_ram_addr[9:0]][23:16] <= base_ram_data[23:16];
        if (!base_ram_be_n[3]) base_mem[base_ram_addr[9:0]][31:24] <= base_ram_data[31:24];
    end
    if (!ext_ram_ce_n && !ext_ram_we_n) begin
        if (!ext_ram_be_n[0]) ext_mem[ext_ram_addr[9:0]][7:0]   <= ext_ram_data[7:0];
        if (!ext_ram_be_n[1]) ext_mem[ext_ram_addr[9:0]][15:8]  <= ext_ram_data[15:8];
        if (!ext_ram_be_n[2]) ext_mem[ext_ram_addr[9:0]][23:16] <= ext_ram_data[23:16];
        if (!ext_ram_be_n[3]) ext_mem[ext_ram_addr[9:0]][31:24] <= ext_ram_data[31:24];
    end
end

always #10 clk = ~clk;

function automatic [31:0] r_type;
    input [4:0] rs;
    input [4:0] rt;
    input [4:0] rd;
    input [4:0] shamt;
    input [5:0] funct;
    begin
        r_type = {6'b000000, rs, rt, rd, shamt, funct};
    end
endfunction

function automatic [31:0] i_type;
    input [5:0] op;
    input [4:0] rs;
    input [4:0] rt;
    input [15:0] imm;
    begin
        i_type = {op, rs, rt, imm};
    end
endfunction

function automatic [31:0] j_type;
    input [5:0] op;
    input [31:0] target;
    begin
        j_type = {op, target[27:2]};
    end
endfunction

task automatic check_word;
    input integer word_index;
    input [31:0] expected;
    begin
        if (ext_mem[word_index] !== expected) begin
            $display("FAIL ExtRAM[%03h] actual=%08h expected=%08h",
                     word_index * 4, ext_mem[word_index], expected);
            errors = errors + 1;
        end
        else begin
            $display("PASS ExtRAM[%03h] = %08h", word_index * 4, expected);
        end
    end
endtask

initial begin
    clk      = 1'b0;
    rst_n    = 1'b1;
    uart_rxd = 1'b1;
    errors   = 0;

    for (i = 0; i < 1024; i = i + 1) begin
        base_mem[i] = 32'b0;
        ext_mem[i]  = 32'hdeadbeef;
    end

    // 算术、逻辑、移位和访存。
    base_mem[ 0] = i_type(6'h0f, 5'd0,  5'd20, 16'h8040); // lui   $20,0x8040
    base_mem[ 1] = i_type(6'h0f, 5'd0,  5'd1,  16'h1234); // lui   $1,0x1234
    base_mem[ 2] = i_type(6'h0d, 5'd1,  5'd1,  16'h5678); // ori   $1,$1,0x5678
    base_mem[ 3] = i_type(6'h0c, 5'd1,  5'd2,  16'h00ff); // andi  $2,$1,0xff
    base_mem[ 4] = i_type(6'h0e, 5'd2,  5'd3,  16'h00ff); // xori  $3,$2,0xff
    base_mem[ 5] = r_type(5'd2, 5'd3, 5'd4, 5'd0, 6'h25); // or
    base_mem[ 6] = r_type(5'd1, 5'd4, 5'd5, 5'd0, 6'h24); // and
    base_mem[ 7] = r_type(5'd2, 5'd3, 5'd6, 5'd0, 6'h26); // xor
    base_mem[ 8] = r_type(5'd0, 5'd2, 5'd7, 5'd4, 6'h00); // sll
    base_mem[ 9] = r_type(5'd0, 5'd7, 5'd8, 5'd3, 6'h02); // srl
    base_mem[10] = i_type(6'h09, 5'd0,  5'd9,  16'hffff); // addiu $9,$0,-1
    base_mem[11] = r_type(5'd7, 5'd8, 5'd10,5'd0, 6'h21); // addu
    base_mem[12] = i_type(6'h2b, 5'd20, 5'd1,  16'd0);    // sw
    base_mem[13] = i_type(6'h20, 5'd20, 5'd11, 16'd0);    // lb，读取0x78
    base_mem[14] = i_type(6'h09, 5'd0,  5'd12, 16'hff80); // addiu $12,$0,-128
    base_mem[15] = i_type(6'h28, 5'd20, 5'd12, 16'd1);    // sb，写入第二个小端字节
    base_mem[16] = i_type(6'h20, 5'd20, 5'd13, 16'd1);    // lb，检查符号扩展
    base_mem[17] = i_type(6'h23, 5'd20, 5'd14, 16'd0);    // lw

    // 分支和跳转；延迟槽写入0x11、0x22、0x33、0x44。
    base_mem[18] = i_type(6'h09, 5'd0,  5'd15, 16'd1);    // addiu $15,$0,1
    base_mem[19] = i_type(6'h04, 5'd15, 5'd15, 16'd2);    // beq -> 22
    base_mem[20] = i_type(6'h09, 5'd0,  5'd16, 16'h0011); // beq 延迟槽
    base_mem[21] = i_type(6'h09, 5'd0,  5'd16, 16'h007e); // 应跳过
    base_mem[22] = i_type(6'h05, 5'd15, 5'd0,  16'd2);    // bne -> 25
    base_mem[23] = i_type(6'h09, 5'd0,  5'd17, 16'h0022); // bne 延迟槽
    base_mem[24] = i_type(6'h09, 5'd0,  5'd17, 16'h007e); // 应跳过
    base_mem[25] = i_type(6'h07, 5'd15, 5'd0,  16'd2);    // bgtz -> 28
    base_mem[26] = i_type(6'h09, 5'd0,  5'd18, 16'h0033); // bgtz 延迟槽
    base_mem[27] = i_type(6'h09, 5'd0,  5'd18, 16'h007e); // 应跳过
    base_mem[28] = j_type(6'h02, 32'h8000007c);            // j -> 31
    base_mem[29] = i_type(6'h09, 5'd0,  5'd19, 16'h0044); // j 延迟槽
    base_mem[30] = i_type(6'h09, 5'd0,  5'd19, 16'h007e); // 应跳过

    // jal/jr 子程序；jal 位于0x8000007c，标准返回地址应为0x80000084。
    base_mem[31] = j_type(6'h03, 32'h80000094);            // jal -> 37
    base_mem[32] = i_type(6'h09, 5'd0,  5'd21, 16'h0055); // jal 延迟槽
    base_mem[33] = r_type(5'd31,5'd0,5'd22,5'd0,6'h21);  // 保存$ra
    base_mem[34] = j_type(6'h02, 32'h800000a4);            // j -> 41
    base_mem[35] = 32'b0;                                 // j 延迟槽nop
    base_mem[36] = 32'b0;
    base_mem[37] = i_type(6'h09, 5'd0,  5'd23, 16'h0066); // 子程序正文
    base_mem[38] = r_type(5'd31,5'd0,5'd0,5'd0,6'h08);   // jr $31
    base_mem[39] = i_type(6'h09, 5'd0,  5'd24, 16'h0077); // jr 延迟槽
    base_mem[40] = i_type(6'h09, 5'd0,  5'd24, 16'h007e); // 应跳过

    // 把全部结果写到 ExtRAM，供测试脚本检查。
    base_mem[41] = i_type(6'h2b,5'd20,5'd2, 16'd4);
    base_mem[42] = i_type(6'h2b,5'd20,5'd3, 16'd8);
    base_mem[43] = i_type(6'h2b,5'd20,5'd4, 16'd12);
    base_mem[44] = i_type(6'h2b,5'd20,5'd5, 16'd16);
    base_mem[45] = i_type(6'h2b,5'd20,5'd6, 16'd20);
    base_mem[46] = i_type(6'h2b,5'd20,5'd7, 16'd24);
    base_mem[47] = i_type(6'h2b,5'd20,5'd8, 16'd28);
    base_mem[48] = i_type(6'h2b,5'd20,5'd9, 16'd32);
    base_mem[49] = i_type(6'h2b,5'd20,5'd10,16'd36);
    base_mem[50] = i_type(6'h2b,5'd20,5'd11,16'd40);
    base_mem[51] = i_type(6'h2b,5'd20,5'd13,16'd44);
    base_mem[52] = i_type(6'h2b,5'd20,5'd14,16'd48);
    base_mem[53] = i_type(6'h2b,5'd20,5'd16,16'd52);
    base_mem[54] = i_type(6'h2b,5'd20,5'd17,16'd56);
    base_mem[55] = i_type(6'h2b,5'd20,5'd18,16'd60);
    base_mem[56] = i_type(6'h2b,5'd20,5'd19,16'd64);
    base_mem[57] = i_type(6'h2b,5'd20,5'd21,16'd68);
    base_mem[58] = i_type(6'h2b,5'd20,5'd22,16'd72);
    base_mem[59] = i_type(6'h2b,5'd20,5'd23,16'd76);
    base_mem[60] = i_type(6'h2b,5'd20,5'd24,16'd80);
    base_mem[61] = i_type(6'h04,5'd0, 5'd0, 16'hffff);     // 完成后原地循环
    base_mem[62] = 32'b0;

    repeat (4) @(posedge clk);
    #1 rst_n = 1'b0;

    repeat (2600) @(posedge clk);
    #1;

    check_word( 0, 32'h12348078);
    check_word( 1, 32'h00000078);
    check_word( 2, 32'h00000087);
    check_word( 3, 32'h000000ff);
    check_word( 4, 32'h00000078);
    check_word( 5, 32'h000000ff);
    check_word( 6, 32'h00000780);
    check_word( 7, 32'h000000f0);
    check_word( 8, 32'hffffffff);
    check_word( 9, 32'h00000870);
    check_word(10, 32'h00000078);
    check_word(11, 32'hffffff80);
    check_word(12, 32'h12348078);
    check_word(13, 32'h00000011);
    check_word(14, 32'h00000022);
    check_word(15, 32'h00000033);
    check_word(16, 32'h00000044);
    check_word(17, 32'h00000055);
    check_word(18, 32'h80000084);
    check_word(19, 32'h00000066);
    check_word(20, 32'h00000077);

    if (errors == 0)
        $display("PASS: 21条MIPS-C3指令及延迟槽测试全部通过。");
    else
        $display("FAIL: 共发现%0d项错误。", errors);

    $finish;
end

endmodule
