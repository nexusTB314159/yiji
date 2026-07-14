`timescale 1ns / 1ps

// BaseRAM/ExtRAM 板级版本自动测试平台。
// 测试程序只使用 ori、lui、addu、bne、lw、sw 六条指令，
// 在 ExtRAM 的字节偏移 0x000～0x0FC 写入 64 项递推序列。
module tb_mips_board;

reg clk;
reg rst_n;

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

// 仿真只使用每片 SRAM 的前 1024 个字，已经覆盖本测试所需地址。
reg [31:0] base_mem [0:1023];
reg [31:0] ext_mem  [0:1023];

integer i;
integer errors;
reg [31:0] expected_a;
reg [31:0] expected_b;
reg [31:0] expected_next;

pipeline_top dut(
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

// SRAM 异步读：片选和输出使能有效、写使能无效时驱动数据总线。
assign base_ram_data = (!base_ram_ce_n && !base_ram_oe_n && base_ram_we_n) ?
                       base_mem[base_ram_addr[9:0]] : 32'hzzzzzzzz;
assign ext_ram_data  = (!ext_ram_ce_n && !ext_ram_oe_n && ext_ram_we_n) ?
                       ext_mem[ext_ram_addr[9:0]] : 32'hzzzzzzzz;

// SRAM 同步采样写入；BE_N 为低的字节通道才会被修改。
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

// 50 MHz 仿真时钟；改为 #45.4545 可近似模拟 11 MHz。
always #10 clk = ~clk;

initial begin
    clk = 1'b0;
    rst_n = 1'b1; // 板载按钮按下，高电平复位。
    errors = 0;

    for (i = 0; i < 1024; i = i + 1) begin
        base_mem[i] = 32'h00000000;
        ext_mem[i]  = 32'hdeadbeef;
    end

    // 地址从 0x80000000 开始；BaseRAM 数组下标是 SRAM 字地址。
    base_mem[ 0] = 32'h3c018040; // lui  $1,0x8040       ; ExtRAM 基地址
    base_mem[ 1] = 32'h34020002; // ori  $2,$0,2
    base_mem[ 2] = 32'h34030003; // ori  $3,$0,3
    base_mem[ 3] = 32'h34040004; // ori  $4,$0,4         ; 字节步长
    base_mem[ 4] = 32'h34050100; // ori  $5,$0,0x100     ; 结束偏移
    base_mem[ 5] = 32'h00252821; // addu $5,$1,$5        ; 结束地址
    base_mem[ 6] = 32'hac220000; // sw   $2,0($1)
    base_mem[ 7] = 32'hac230004; // sw   $3,4($1)
    base_mem[ 8] = 32'h00240821; // addu $1,$1,$4
    base_mem[ 9] = 32'h00240821; // addu $1,$1,$4        ; 当前写地址 +8
    base_mem[10] = 32'h8c22fff8; // lw   $2,-8($1)       ; 循环开始
    base_mem[11] = 32'h8c23fffc; // lw   $3,-4($1)
    base_mem[12] = 32'h00433021; // addu $6,$2,$3
    base_mem[13] = 32'hac260000; // sw   $6,0($1)
    base_mem[14] = 32'h00240821; // addu $1,$1,$4
    base_mem[15] = 32'h1425fffa; // bne  $1,$5,-6        ; 回到字地址 10
    base_mem[16] = 32'h1404ffff; // bne  $0,$4,-1        ; 完成后原地循环

    // 保持复位若干周期，再松开按钮。
    repeat (4) @(posedge clk);
    #1 rst_n = 1'b0;

    // 流水线、load-use 和 SRAM 仲裁会产生停顿，预留充足周期。
    repeat (1600) @(posedge clk);
    #1;

    expected_a = 32'd2;
    expected_b = 32'd3;

    for (i = 0; i < 64; i = i + 1) begin
        if (i == 0)
            expected_next = expected_a;
        else if (i == 1)
            expected_next = expected_b;
        else begin
            expected_next = expected_a + expected_b;
            expected_a = expected_b;
            expected_b = expected_next;
        end

        if (ext_mem[i] !== expected_next) begin
            $display("FAIL ExtRAM[%03h] actual=%08h expected=%08h",
                     i * 4, ext_mem[i], expected_next);
            errors = errors + 1;
        end
        else begin
            $display("PASS ExtRAM[%03h] = %08h", i * 4, expected_next);
        end
    end

    if (errors == 0)
        $display("PASS: 64 results in ExtRAM are correct.");
    else
        $display("FAIL: %0d ExtRAM results are incorrect.", errors);

    $finish;
end

endmodule
