//==============================================================================
// File: tb/reference_model.sv
// Description: Mo hinh hanh vi doc lap (Golden Model) cua ARM Single-Cycle.
//              Mo phong PC, R0..R14, Flags (NZCV) va DMEM[0:255].
//==============================================================================
`timescale 1ns/1ps

module reference_model;
  logic [31:0] ref_pc;
  logic [3:0]  ref_flags;
  logic [31:0] ref_rf   [0:14];
  logic [31:0] ref_dmem [0:255];

  logic [31:0] pre_pc, exp_alu_res, exp_write_data, exp_read_data;
  logic        exp_cond_ex, exp_pcs_src, exp_reg_write, exp_mem_write;
  logic [1:0]  exp_flag_write;

  task automatic reset_cpu();
    integer i;
    ref_pc    = 32'h0;
    ref_flags = 4'b0000;
    for (i = 0; i < 15; i = i + 1)
      ref_rf[i] = 32'h0;
  endtask

  task automatic clear_dmem();
    integer i;
    for (i = 0; i < 256; i = i + 1)
      ref_dmem[i] = 32'h0;
  endtask

  task automatic preload_dmem(input logic [31:0] byte_addr, input logic [31:0] val);
    ref_dmem[byte_addr[9:2]] = val;
  endtask

  function automatic logic eval_cond(input logic [3:0] cond, input logic [3:0] f);
    logic n, z, c, v, ge;
    {n, z, c, v} = f;
    ge = (n == v);
    case (cond)
      4'h0: return z;             // EQ
      4'h1: return ~z;            // NE
      4'h2: return c;             // CS
      4'h3: return ~c;            // CC
      4'h4: return n;             // MI
      4'h5: return ~n;            // PL
      4'h6: return v;             // VS
      4'h7: return ~v;            // VC
      4'h8: return c & ~z;        // HI
      4'h9: return ~(c & ~z);     // LS
      4'hA: return ge;            // GE
      4'hB: return ~ge;           // LT
      4'hC: return ~z & ge;       // GT
      4'hD: return ~(~z & ge);    // LE
      4'hE: return 1'b1;          // AL
      default: return 1'b0;
    endcase
  endfunction

  task automatic step(input logic [31:0] instr);
    logic [3:0]  cond, rn, rd, rm, cmd, ra1, ra2, alu_flags;
    logic [1:0]  op, imm_src, reg_src, alu_ctrl, flag_w;
    logic [5:0]  funct;
    logic        branch, mem2reg, mem_w, alu_src, reg_w, alu_op, pcs;
    logic [31:0] src_a, wd, ext_imm, src_b, inv_b, alu_res, res;
    logic [32:0] sum33;

    cond  = instr[31:28];
    op    = instr[27:26];
    funct = instr[25:20];
    rn    = instr[19:16];
    rd    = instr[15:12];
    rm    = instr[3:0];
    cmd   = funct[4:1];
    pre_pc = ref_pc;

    // 1. Main Decoder
    {branch, mem2reg, mem_w, alu_src, imm_src, reg_w, reg_src, alu_op} = 10'b0;
    case (op)
      2'b00: {alu_src, imm_src, reg_w, reg_src, alu_op} = {funct[5], 2'b00, 1'b1, 2'b00, 1'b1};
      2'b01: if (funct[0]) {mem2reg, alu_src, imm_src, reg_w} = {1'b1, 1'b1, 2'b01, 1'b1}; // LDR
             else          {mem_w, alu_src, imm_src, reg_src} = {1'b1, 1'b1, 2'b01, 2'b10}; // STR
      2'b10: {branch, alu_src, imm_src, reg_src} = {1'b1, 1'b1, 2'b10, 2'b01}; // B / BEQ
      default: ;
    endcase

    // 2. ALU Decoder
    if (alu_op) begin
      case (cmd)
        4'b0100: alu_ctrl = 2'b00; // ADD
        4'b0010: alu_ctrl = 2'b01; // SUB
        4'b0000: alu_ctrl = 2'b10; // AND
        4'b1100: alu_ctrl = 2'b11; // ORR
        default: alu_ctrl = 2'b00;
      endcase
      flag_w = {funct[0], funct[0] & ~alu_ctrl[1]};
    end else begin
      alu_ctrl = 2'b00;
      flag_w   = 2'b00;
    end
    pcs = ((rd == 4'hF) & reg_w) | branch;

    // 3. Condition Logic
    exp_cond_ex    = eval_cond(cond, ref_flags);
    exp_flag_write = exp_cond_ex ? flag_w : 2'b00;
    exp_reg_write  = reg_w & exp_cond_ex;
    exp_mem_write  = mem_w & exp_cond_ex;
    exp_pcs_src    = pcs   & exp_cond_ex;

    // 4. Datapath (R15 = PC + 8)
    ra1   = reg_src[0] ? 4'hF : rn;
    ra2   = reg_src[1] ? rd   : rm;
    src_a = (ra1 == 4'hF) ? (ref_pc + 32'd8) : ref_rf[ra1];
    wd    = (ra2 == 4'hF) ? (ref_pc + 32'd8) : ref_rf[ra2];

    case (imm_src)
      2'b00:   ext_imm = {24'b0, instr[7:0]};
      2'b01:   ext_imm = {20'b0, instr[11:0]};
      2'b10:   ext_imm = {{6{instr[23]}}, instr[23:0], 2'b00};
      default: ext_imm = 32'b0;
    endcase

    src_b = alu_src ? ext_imm : wd;
    inv_b = alu_ctrl[0] ? ~src_b : src_b;
    sum33 = {1'b0, src_a} + {1'b0, inv_b} + {32'b0, alu_ctrl[0]};

    case (alu_ctrl)
      2'b00, 2'b01: alu_res = sum33[31:0];
      2'b10:        alu_res = src_a & src_b;
      default:      alu_res = src_a | src_b;
    endcase

    alu_flags = { alu_res[31],
                  (alu_res == 32'b0),
                  (~alu_ctrl[1]) & sum33[32],
                  (~alu_ctrl[1]) & ~(alu_ctrl[0] ^ src_a[31] ^ src_b[31]) & (src_a[31] ^ sum33[31]) };

    exp_alu_res    = alu_res;
    exp_write_data = wd;
    exp_read_data  = ref_dmem[alu_res[9:2]];
    res            = mem2reg ? exp_read_data : alu_res;

    // 5. Cap nhat trang thai sau canh len clock
    ref_pc = exp_pcs_src ? res : (ref_pc + 32'd4);
    if (exp_reg_write && (rd != 4'hF)) ref_rf[rd]             = res;
    if (exp_mem_write)                 ref_dmem[alu_res[9:2]] = wd;
    if (exp_flag_write[1])             ref_flags[3:2]         = alu_flags[3:2];
    if (exp_flag_write[0])             ref_flags[1:0]         = alu_flags[1:0];
  endtask

endmodule