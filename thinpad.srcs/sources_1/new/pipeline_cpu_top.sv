`timescale 1ns / 1ps
  //////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/05/20 18:52:05
// Design Name: 
// Module Name: mips_pipeline_cpu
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
module pipeline_top(
    input  wire        clk,
    // 板载按钮按下为高电平，内部转换为低有效复位。
    input  wire        rst_n,

    inout  wire [31:0] base_ram_data,
    output wire [19:0] base_ram_addr,
    output wire [3:0]  base_ram_be_n,
    output wire        base_ram_ce_n,
    output wire        base_ram_oe_n,
    output wire        base_ram_we_n,

    inout  wire [31:0] ext_ram_data,
    output wire [19:0] ext_ram_addr,
    output wire [3:0]  ext_ram_be_n,
    output wire        ext_ram_ce_n,
    output wire        ext_ram_oe_n,
    output wire        ext_ram_we_n
);

wire cpu_rst_n;
assign cpu_rst_n = ~rst_n;

// 50 MHz 系统时钟保持不变；cpu_ce 每两个系统时钟允许流水线更新一次。
// 这样所有 SRAM 地址、控制和写数据至少稳定 40 ns，同时避免生成门控时钟。
reg cpu_phase;
wire cpu_ce;

always @(posedge clk or posedge rst_n) begin
    if (rst_n)
        cpu_phase <= 1'b0;
    else
        cpu_phase <= ~cpu_phase;
end

assign cpu_ce = cpu_phase;

//====================================================
// IF and IF/ID
//====================================================
wire [31:0] pc;
wire [31:0] pc_next;
wire [31:0] inst;
wire [31:0] id_pc;
wire [31:0] id_inst;

//====================================================
// ID
//====================================================
wire [4:0] rs;
wire [4:0] rt;
wire [4:0] rd;
wire [4:0] shamt;

wire [31:0] id_rdata1;
wire [31:0] id_rdata2;
wire [31:0] id_imm;

wire [3:0] id_alu_op;
wire id_reg_dst;
wire id_reg_write;
wire id_alu_src;
wire id_mem_write;
wire id_mem_to_reg;
wire id_mem_byte;
wire id_branch;
wire id_jump;
wire id_jump_reg;
wire id_jump_link;
wire id_lui;

// Existing LUI path is reused as a generic special-result path.
// This CPU flushes the sequential instruction after a jump, so jal uses PC+4.
wire id_special_result;
wire [31:0] id_special_data;

wire [31:0] branch_rdata1;
wire [31:0] branch_rdata2;
wire id_branch_taken;
wire [31:0] id_branch_target;
wire [31:0] id_jump_target;
wire id_redirect;

//====================================================
// Hazard control
//====================================================
wire pc_write;
wire if_id_write;
wire stall;
wire hazard_pc_write;
wire hazard_if_id_write;
wire hazard_stall;
wire flush;

//====================================================
// ID/EX
//====================================================
wire [31:0] ex_pc;
wire [31:0] ex_inst;
wire [31:0] ex_rdata1;
wire [31:0] ex_rdata2;
wire [31:0] ex_imm;
wire [31:0] ex_lui_data;
wire [4:0] ex_rs;
wire [4:0] ex_rt;
wire [4:0] ex_rd;
wire [4:0] ex_shamt;
wire [3:0] ex_alu_op;
wire ex_reg_dst;
wire ex_reg_write;
wire ex_alu_src;
wire ex_mem_write;
wire ex_mem_to_reg;
wire ex_mem_byte;
wire ex_branch;
wire ex_jump;
wire ex_jump_link;
wire ex_lui;

//====================================================
// EX and forwarding
//====================================================
wire [1:0] forward_a;
wire [1:0] forward_b;
wire [31:0] forward_rs_data;
wire [31:0] forward_rt_data;
wire [31:0] ex_alu_a;
wire [31:0] ex_alu_b;
wire [31:0] ex_alu_result;
wire [4:0] ex_write_addr;

//====================================================
// EX/MEM and MEM
//====================================================
wire [31:0] mem_alu_result;
wire [31:0] mem_rdata2;
wire [4:0] mem_write_addr;
wire mem_reg_write;
wire mem_mem_write;
wire mem_mem_to_reg;
wire mem_mem_byte;
wire mem_lui;
wire [31:0] mem_lui_data;

wire [31:0] mem_forward_data;
wire [31:0] mem_ram_rdata;
reg  [7:0]  mem_selected_byte;
wire [31:0] mem_load_data;

// 外部 SRAM 地址译码与单端口仲裁。
wire inst_in_range, mem_in_range;
wire inst_base_sel, inst_ext_sel;
wire mem_base_sel, mem_ext_sel;
wire mem_access, mem_write_access;
wire base_data_access, ext_data_access;
wire base_bus_active, ext_bus_active;
wire mem_stall;
wire [31:0] mem_raw_rdata;
wire [31:0] sram_wdata;

//====================================================
// MEM/WB and WB
//====================================================
wire [31:0] wb_alu_result;
wire [31:0] wb_ram_rdata;
wire [4:0] wb_write_addr;
wire wb_reg_write;
wire wb_mem_to_reg;
wire wb_lui;
wire [31:0] wb_lui_data;
wire [31:0] wb_wdata;

//====================================================
// PC and instruction fetch
//====================================================
pc_reg u_pc(
    .clk(clk),
    .rst_n(cpu_rst_n),
    .cpu_en(cpu_ce),
    .en(pc_write),
    .next_pc(pc_next),
    .pc(pc)
);

// Redirect is disabled while ID operands are waiting for a dependency.
assign id_redirect = ~stall &&
                     (id_jump || (id_branch && id_branch_taken));

assign pc_next = id_jump ? id_jump_target :
                 ((id_branch && id_branch_taken) ? id_branch_target :
                  (pc + 32'd4));

assign flush = id_redirect;

// 测试程序由脚本写入 BaseRAM，CPU 必须从外部 SRAM 取指。
assign inst = inst_base_sel ? base_ram_data :
              inst_ext_sel  ? ext_ram_data  :
                              32'h00000000;

if_id u_if_id(
    .clk(clk),
    .rst_n(cpu_rst_n),
    .cpu_en(cpu_ce),
    .write_en(if_id_write),
    .flush(flush),
    .if_pc(pc),
    .if_inst(inst),
    .id_pc(id_pc),
    .id_inst(id_inst)
);

//====================================================
// Decode and register file
//====================================================
assign rs    = id_inst[25:21];
assign rt    = id_inst[20:16];
assign rd    = id_inst[15:11];
assign shamt = id_inst[10:6];

ctrl u_ctrl(
    .inst(id_inst),
    .reg_dst(id_reg_dst),
    .reg_write(id_reg_write),
    .alu_src(id_alu_src),
    .mem_write(id_mem_write),
    .mem_to_reg(id_mem_to_reg),
    .mem_byte(id_mem_byte),
    .branch(id_branch),
    .jump(id_jump),
    .jump_reg(id_jump_reg),
    .jump_link(id_jump_link),
    .lui(id_lui),
    .alu_op(id_alu_op)
);

imm_ext u_imm_ext(
    .inst(id_inst),
    .imm(id_imm)
);

reg_file u_reg_file(
    .clk(clk),
    .rst_n(cpu_rst_n),
    .cpu_en(cpu_ce),
    .rs1(rs),
    .rs2(rt),
    .rd(wb_write_addr),
    .wdata(wb_wdata),
    .we(wb_reg_write),
    .rdata1(id_rdata1),
    .rdata2(id_rdata2)
);

assign id_special_result = id_lui | id_jump_link;
assign id_special_data = id_jump_link ? (id_pc + 32'd4) :
                                          {id_inst[15:0], 16'b0};

//====================================================
// Hazard detection
//====================================================
hazard_unit u_hazard_unit(
    .if_id_inst(id_inst),
    .id_ex_reg_write(ex_reg_write),
    .id_ex_mem_to_reg(ex_mem_to_reg),
    .id_ex_write_addr(ex_write_addr),
    .ex_mem_reg_write(mem_reg_write),
    .ex_mem_mem_to_reg(mem_mem_to_reg),
    .ex_mem_write_addr(mem_write_addr),
    .pc_write(hazard_pc_write),
    .if_id_write(hazard_if_id_write),
    .stall(hazard_stall)
);

// 数据访存与同一片 SRAM 的取指冲突时，冻结前端并插入气泡。
assign pc_write    = hazard_pc_write && !mem_stall;
assign if_id_write = hazard_if_id_write && !mem_stall;
assign stall       = hazard_stall || mem_stall;

//====================================================
// Branch/jr operand forwarding and redirect generation
//====================================================
assign mem_forward_data = mem_lui ? mem_lui_data : mem_alu_result;

assign branch_rdata1 =
    (mem_reg_write && !mem_mem_to_reg &&
     (mem_write_addr != 5'd0) && (mem_write_addr == rs)) ? mem_forward_data :
    (wb_reg_write && (wb_write_addr != 5'd0) &&
     (wb_write_addr == rs)) ? wb_wdata :
    id_rdata1;

assign branch_rdata2 =
    (mem_reg_write && !mem_mem_to_reg &&
     (mem_write_addr != 5'd0) && (mem_write_addr == rt)) ? mem_forward_data :
    (wb_reg_write && (wb_write_addr != 5'd0) &&
     (wb_write_addr == rt)) ? wb_wdata :
    id_rdata2;

branch_unit u_branch(
    .pc(id_pc),
    .imm(id_imm),
    .rdata1(branch_rdata1),
    .rdata2(branch_rdata2),
    .branch(id_branch),
    .jump(id_jump),
    .jump_reg(id_jump_reg),
    .opcode(id_inst[31:26]),
    .inst(id_inst),
    .branch_taken(id_branch_taken),
    .branch_target(id_branch_target),
    .jump_target(id_jump_target)
);

//====================================================
// ID/EX
//====================================================
id_ex u_id_ex(
    .clk(clk),
    .rst_n(cpu_rst_n),
    .cpu_en(cpu_ce),
    .stall(stall),
    .id_pc(id_pc),
    .id_inst(id_inst),
    .id_lui_data(id_special_data),
    .id_rdata1(id_rdata1),
    .id_rdata2(id_rdata2),
    .id_imm(id_imm),
    .id_rs(rs),
    .id_rt(rt),
    .id_rd(rd),
    .id_shamt(shamt),
    .id_alu_op(id_alu_op),
    .id_reg_dst(id_reg_dst),
    .id_reg_write(id_reg_write),
    .id_alu_src(id_alu_src),
    .id_mem_write(id_mem_write),
    .id_mem_to_reg(id_mem_to_reg),
    .id_mem_byte(id_mem_byte),
    .id_branch(id_branch),
    .id_jump(id_jump),
    .id_jump_link(id_jump_link),
    .id_lui(id_special_result),
    .ex_pc(ex_pc),
    .ex_inst(ex_inst),
    .ex_lui_data(ex_lui_data),
    .ex_rdata1(ex_rdata1),
    .ex_rdata2(ex_rdata2),
    .ex_imm(ex_imm),
    .ex_rs(ex_rs),
    .ex_rt(ex_rt),
    .ex_rd(ex_rd),
    .ex_shamt(ex_shamt),
    .ex_alu_op(ex_alu_op),
    .ex_reg_dst(ex_reg_dst),
    .ex_reg_write(ex_reg_write),
    .ex_alu_src(ex_alu_src),
    .ex_mem_write(ex_mem_write),
    .ex_mem_to_reg(ex_mem_to_reg),
    .ex_mem_byte(ex_mem_byte),
    .ex_branch(ex_branch),
    .ex_jump(ex_jump),
    .ex_jump_link(ex_jump_link),
    .ex_lui(ex_lui)
);

//====================================================
// EX forwarding and ALU
//====================================================
forwarding_unit u_forwarding_unit(
    .ex_mem_reg_write(mem_reg_write),
    .ex_mem_rd(mem_write_addr),
    .mem_wb_reg_write(wb_reg_write),
    .mem_wb_rd(wb_write_addr),
    .id_ex_rs(ex_rs),
    .id_ex_rt(ex_rt),
    .forward_a(forward_a),
    .forward_b(forward_b)
);

assign forward_rs_data =
    (forward_a == 2'b10) ? mem_forward_data :
    (forward_a == 2'b01) ? wb_wdata :
                           ex_rdata1;

assign forward_rt_data =
    (forward_b == 2'b10) ? mem_forward_data :
    (forward_b == 2'b01) ? wb_wdata :
                           ex_rdata2;

assign ex_alu_a = forward_rs_data;
assign ex_alu_b = ex_alu_src ? ex_imm : forward_rt_data;

assign ex_write_addr = ex_jump_link ? 5'd31 :
                       (ex_reg_dst ? ex_rd : ex_rt);

alu u_alu(
    .a(ex_alu_a),
    .b(ex_alu_b),
    .shamt(ex_shamt),
    .op(ex_alu_op),
    .result(ex_alu_result)
);

//====================================================
// EX/MEM
//====================================================
ex_mem u_ex_mem(
    .clk(clk),
    .rst_n(cpu_rst_n),
    .cpu_en(cpu_ce),
    .ex_alu_result(ex_alu_result),
    .ex_rdata2(forward_rt_data),
    .ex_write_addr(ex_write_addr),
    .ex_reg_write(ex_reg_write),
    .ex_mem_write(ex_mem_write),
    .ex_mem_to_reg(ex_mem_to_reg),
    .ex_mem_byte(ex_mem_byte),
    .ex_lui(ex_lui),
    .ex_lui_data(ex_lui_data),
    .mem_alu_result(mem_alu_result),
    .mem_rdata2(mem_rdata2),
    .mem_write_addr(mem_write_addr),
    .mem_reg_write(mem_reg_write),
    .mem_mem_write(mem_mem_write),
    .mem_mem_to_reg(mem_mem_to_reg),
    .mem_mem_byte(mem_mem_byte),
    .mem_lui(mem_lui),
    .mem_lui_data(mem_lui_data)
);

//====================================================
// 外部 SRAM 地址映射、总线仲裁和读写控制
//====================================================
assign inst_in_range = (pc[31:23] == 9'b100000000);
assign mem_in_range  = (mem_alu_result[31:23] == 9'b100000000);

assign inst_base_sel = inst_in_range && !pc[22];
assign inst_ext_sel  = inst_in_range &&  pc[22];
assign mem_base_sel  = mem_in_range  && !mem_alu_result[22];
assign mem_ext_sel   = mem_in_range  &&  mem_alu_result[22];

assign mem_access       = mem_mem_write || mem_mem_to_reg;
assign mem_write_access = mem_access && mem_mem_write;
assign base_data_access = mem_access && mem_base_sel;
assign ext_data_access  = mem_access && mem_ext_sel;

// 同一片单端口 SRAM 不能同时取指和访问数据，数据访问优先。
assign mem_stall = (base_data_access && inst_base_sel) ||
                   (ext_data_access  && inst_ext_sel);

assign base_bus_active = base_data_access || (!mem_stall && inst_base_sel);
assign ext_bus_active  = ext_data_access  || (!mem_stall && inst_ext_sel);

// CPU 地址以字节为单位，SRAM 地址线以 32 位字为单位。
assign base_ram_addr = base_data_access ? mem_alu_result[21:2] : pc[21:2];
assign ext_ram_addr  = ext_data_access  ? mem_alu_result[21:2] : pc[21:2];

// 字节使能低有效；lw/sw 使用 0000，lb/sb 按小端序选择单字节。
assign base_ram_be_n = base_data_access && mem_mem_byte ?
                       ~(4'b0001 << mem_alu_result[1:0]) : 4'b0000;
assign ext_ram_be_n  = ext_data_access && mem_mem_byte ?
                       ~(4'b0001 << mem_alu_result[1:0]) : 4'b0000;

assign base_ram_ce_n = ~base_bus_active;
assign ext_ram_ce_n  = ~ext_bus_active;
assign base_ram_we_n = ~(base_data_access && mem_write_access);
assign ext_ram_we_n  = ~(ext_data_access  && mem_write_access);
assign base_ram_oe_n = ~(base_bus_active && !(base_data_access && mem_write_access));
assign ext_ram_oe_n  = ~(ext_bus_active  && !(ext_data_access  && mem_write_access));

// 仅写周期驱动 SRAM 数据总线，读周期释放为高阻态。
// sb 将低 8 位复制到四个通道，再由 BE_N 选择实际写入的字节。
assign sram_wdata = mem_mem_byte ? {4{mem_rdata2[7:0]}} : mem_rdata2;
assign base_ram_data = base_data_access && mem_write_access ? sram_wdata : 32'hzzzzzzzz;
assign ext_ram_data  = ext_data_access  && mem_write_access ? sram_wdata : 32'hzzzzzzzz;

assign mem_raw_rdata = mem_base_sel ? base_ram_data :
                       mem_ext_sel  ? ext_ram_data  :
                                      32'h00000000;
assign mem_ram_rdata = mem_raw_rdata;

always @(*) begin
    case (mem_alu_result[1:0])
        2'b00: mem_selected_byte = mem_ram_rdata[7:0];
        2'b01: mem_selected_byte = mem_ram_rdata[15:8];
        2'b10: mem_selected_byte = mem_ram_rdata[23:16];
        2'b11: mem_selected_byte = mem_ram_rdata[31:24];
    endcase
end

assign mem_load_data = mem_mem_byte ?
                       {{24{mem_selected_byte[7]}}, mem_selected_byte} :
                       mem_ram_rdata;

//====================================================
// MEM/WB and writeback
//====================================================
mem_wb u_mem_wb(
    .clk(clk),
    .rst_n(cpu_rst_n),
    .cpu_en(cpu_ce),
    .mem_alu_result(mem_alu_result),
    .mem_ram_rdata(mem_load_data),
    .mem_write_addr(mem_write_addr),
    .mem_reg_write(mem_reg_write),
    .mem_mem_to_reg(mem_mem_to_reg),
    .mem_lui(mem_lui),
    .mem_lui_data(mem_lui_data),
    .wb_alu_result(wb_alu_result),
    .wb_ram_rdata(wb_ram_rdata),
    .wb_write_addr(wb_write_addr),
    .wb_reg_write(wb_reg_write),
    .wb_mem_to_reg(wb_mem_to_reg),
    .wb_lui(wb_lui),
    .wb_lui_data(wb_lui_data)
);

assign wb_wdata = wb_lui ? wb_lui_data :
                  (wb_mem_to_reg ? wb_ram_rdata : wb_alu_result);

endmodule
