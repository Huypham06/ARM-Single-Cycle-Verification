//==============================================================================
// File: tb/scoreboard.sv
// Description: Tu dong doi chieu tung chu ky + quet toan bo 256 tu DMEM cuoi
//              moi bai test + thong ke 24 Coverage Hit-Bins sat yeu cau de.
//==============================================================================
`timescale 1ns/1ps

module scoreboard;
  localparam int NUM_BINS = 24;
  localparam int
    C_ADD=0, C_SUB=1, C_AND=2, C_ORR=3, C_LDR=4, C_STR=5, C_BEQ=6,
    C_BEQ_T_FWD=7, C_BEQ_T_BWD=8, C_BEQ_NT=9, C_COND_FALSE=10,
    C_MEM_MULTI=11, C_MEM_OVR=12, C_MEM_ZERO=13, C_IMM12_BIG=14,
    C_OP_ZERO=15, C_OP_EQ=16, C_OP_NEQ=17, C_PAT_BITS=18,
    C_FLAG_ALL=19, C_R15_PC8=20, C_RST_START=21, C_RST_MID=22, C_FULL7=23;

  int    cov_cnt  [0:NUM_BINS-1];
  string cov_name [0:NUM_BINS-1];

  integer log_fd, cov_fd;
  string  cur_tc;
  int     total_tests, passed_tests, failed_tests, total_cycles, total_errors;
  int     tc_cycles, tc_errors, unique_addr_cnt;
  logic [6:0] tc_instr_mask;
  logic [3:0] seen_flags_mask;
  bit         tc_str_seen [0:255], global_addr_seen [0:255];

  task automatic init_sb();
    integer i;
    total_tests = 0; passed_tests = 0; failed_tests = 0;
    total_cycles = 0; total_errors = 0; unique_addr_cnt = 0;
    seen_flags_mask = 4'b0000;
    for (i = 0; i < NUM_BINS; i = i + 1) cov_cnt[i] = 0;
    for (i = 0; i < 256; i = i + 1)      global_addr_seen[i] = 1'b0;

    cov_name[C_ADD]        = "1.1 Lenh ADD";
    cov_name[C_SUB]        = "1.2 Lenh SUB";
    cov_name[C_AND]        = "1.3 Lenh AND";
    cov_name[C_ORR]        = "1.4 Lenh ORR";
    cov_name[C_LDR]        = "1.5 Lenh LD (LDR)";
    cov_name[C_STR]        = "1.6 Lenh ST (STR)";
    cov_name[C_BEQ]        = "1.7 Lenh BEQ";
    cov_name[C_BEQ_T_FWD]  = "2.1 BEQ Taken (nhay tien)";
    cov_name[C_BEQ_T_BWD]  = "2.2 BEQ Taken (nhay lui vong lap)";
    cov_name[C_BEQ_NT]     = "2.3 BEQ Not-Taken";
    cov_name[C_COND_FALSE] = "2.4 Khoa lenh khi CondEx = 0";
    cov_name[C_MEM_MULTI]  = "3.1 Truy cap nhieu dia chi DMEM";
    cov_name[C_MEM_OVR]    = "3.2 Ghi de dia chi cu (Overwrite)";
    cov_name[C_MEM_ZERO]   = "3.3 Du lieu bo nho bang 0";
    cov_name[C_IMM12_BIG]  = "3.4 Dia chi offset lon (>= 0x100)";
    cov_name[C_OP_ZERO]    = "4.1 Toan hang bang 0";
    cov_name[C_OP_EQ]      = "4.2 Hai toan hang bang nhau";
    cov_name[C_OP_NEQ]     = "4.3 Hai toan hang khac nhau";
    cov_name[C_PAT_BITS]   = "4.4 Mau bit FFFFFFFF / 55555555 / AAAAAAAA";
    cov_name[C_FLAG_ALL]   = "4.5 Kich hoat du ca 4 co N, Z, C, V";
    cov_name[C_R15_PC8]    = "5.1 Doc/Ghi thanh ghi R15 (PC + 8)";
    cov_name[C_RST_START]  = "5.2 Reset khoi dong ban dau";
    cov_name[C_RST_MID]    = "5.3 Reset nong giua chung";
    cov_name[C_FULL7]      = "5.4 Chuong trinh tich hop du 7/7 lenh";

    log_fd = $fopen("results/simulation.log", "w");
    log_line("========================================================================");
    log_line("  ARM SINGLE-CYCLE 32-BIT VERIFICATION LOG (18 TEST CASES)");
    log_line("========================================================================");
  endtask

  task automatic log_line(input string s);
    $display("%s", s);
    if (log_fd != 0) $fdisplay(log_fd, "%s", s);
  endtask

  task automatic chk(input string sig, input logic [31:0] exp_v, input logic [31:0] act_v,
                     input logic [31:0] pc, input logic [31:0] instr);
    if (act_v !== exp_v) begin
      tc_errors = tc_errors + 1;
      total_errors = total_errors + 1;
      log_line($sformatf("  [FAIL][%s][Cyc %02d] PC=0x%08h Instr=0x%08h | %s: EXP=0x%08h != ACT=0x%08h",
                         cur_tc, tc_cycles, pc, instr, sig, exp_v, act_v));
    end
  endtask

  task automatic start_test(input string name);
    integer i;
    cur_tc = name; tc_cycles = 0; tc_errors = 0; tc_instr_mask = 7'b0;
    for (i = 0; i < 256; i = i + 1) tc_str_seen[i] = 1'b0;
    if (log_fd != 0) $fdisplay(log_fd, "\n--- START %s ---", cur_tc);
  endtask

  task automatic check_reset(input logic [31:0] pc, input logic [3:0] flg,
                             input logic [31:0] rf[0:14], input bit is_mid);
    integer i;
    int err0;
    err0 = tc_errors;
    chk("RST_PC",    32'h0, pc, 32'h0, 32'h0);
    chk("RST_Flags", 32'h0, {28'b0, flg}, 32'h0, 32'h0);
    for (i = 0; i < 15; i = i + 1)
      chk($sformatf("RST_R%0d", i), 32'h0, rf[i], 32'h0, 32'h0);
    if (tc_errors == err0) begin
      if (is_mid) cov_cnt[C_RST_MID]++;
      else        cov_cnt[C_RST_START]++;
    end
  endtask

  task automatic check_cycle(
    input logic [31:0] pc, instr, adr, wd, rd_val, src_a, src_b, post_pc,
    input logic        cond_ex, pcs_src, reg_w, mem_w,
    input logic [1:0]  flg_w,
    input logic [3:0]  post_flg,
    input logic [31:0] post_rf[0:14],
    input logic [31:0] e_pre_pc, e_alu, e_wd, e_rd, e_post_pc,
    input logic        e_cond, e_pcs, e_reg_w, e_mem_w,
    input logic [1:0]  e_flg_w,
    input logic [3:0]  e_post_flg,
    input logic [31:0] e_post_rf[0:14],
    input bit          verbose
  );
    integer i;
    int err0;
    logic [1:0] op; logic [5:0] funct; logic [3:0] cond, cmd, rn, rd, rm; logic [7:0] widx;

    tc_cycles++; total_cycles++; err0 = tc_errors;

    chk("PRE_PC",   e_pre_pc,       pc,              pc, instr);
    chk("CondEx",   {31'b0,e_cond}, {31'b0,cond_ex}, pc, instr);
    chk("PCSrc",    {31'b0,e_pcs},  {31'b0,pcs_src}, pc, instr);
    chk("RegWrite", {31'b0,e_reg_w},{31'b0,reg_w},   pc, instr);
    chk("MemWrite", {31'b0,e_mem_w},{31'b0,mem_w},   pc, instr);
    chk("FlagW",    {30'b0,e_flg_w},{30'b0,flg_w},   pc, instr);
    chk("DataAdr",  e_alu,          adr,             pc, instr);
    if (e_mem_w)
      chk("WriteData", e_wd, wd, pc, instr);
    if ((instr[27:26]==2'b01) && instr[20] && e_reg_w)
      chk("ReadData", e_rd, rd_val, pc, instr);
    chk("POST_PC",    e_post_pc,         post_pc,           pc, instr);
    chk("POST_Flags", {28'b0,e_post_flg},{28'b0,post_flg},  pc, instr);
    for (i = 0; i < 15; i = i + 1)
      chk($sformatf("R%0d", i), e_post_rf[i], post_rf[i], pc, instr);

    if (log_fd != 0)
      $fdisplay(log_fd, "  [%s][Cyc %02d] PC=0x%08h->0x%08h | Instr=0x%08h | Cond=%b PCSrc=%b RegW=%b MemW=%b | Flags=%4b | %s",
                cur_tc, tc_cycles, pc, post_pc, instr, cond_ex, pcs_src, reg_w, mem_w, post_flg,
                (tc_errors == err0) ? "MATCH" : "MISMATCH");
    if (verbose)
      $display("  [MON][%s][Cyc %02d] PC=0x%08h->0x%08h | Instr=0x%08h | RegW=%b MemW=%b PCSrc=%b Flags=%4b",
               cur_tc, tc_cycles, pc, post_pc, instr, reg_w, mem_w, pcs_src, post_flg);

    // Cap nhat Coverage
    cond = instr[31:28]; op = instr[27:26]; funct = instr[25:20];
    cmd = funct[4:1]; rn = instr[19:16]; rd = instr[15:12]; rm = instr[3:0];

    if (!cond_ex && op != 2'b10) cov_cnt[C_COND_FALSE]++;

    if (op == 2'b00 && cond_ex) begin
      case (cmd)
        4'b0100: begin cov_cnt[C_ADD]++; tc_instr_mask[0]=1; end
        4'b0010: begin cov_cnt[C_SUB]++; tc_instr_mask[1]=1; end
        4'b0000: begin cov_cnt[C_AND]++; tc_instr_mask[2]=1; end
        4'b1100: begin cov_cnt[C_ORR]++; tc_instr_mask[3]=1; end
        default: ;
      endcase
      if (rn == 4'hF || (!funct[5] && rm == 4'hF) || rd == 4'hF) cov_cnt[C_R15_PC8]++;
      if (src_a == 0 || src_b == 0)                              cov_cnt[C_OP_ZERO]++;
      if (src_a == src_b) cov_cnt[C_OP_EQ]++; else               cov_cnt[C_OP_NEQ]++;
      if (src_a == 32'hFFFF_FFFF || src_b == 32'hFFFF_FFFF ||
          src_a == 32'h5555_5555 || src_b == 32'h5555_5555 ||
          src_a == 32'hAAAA_AAAA || src_b == 32'hAAAA_AAAA)      cov_cnt[C_PAT_BITS]++;
    end else if (op == 2'b01 && cond_ex) begin
      widx = adr[9:2];
      if (!global_addr_seen[widx] && widx != 8'h3F) begin // Bo qua Sentinel 0xFC
        global_addr_seen[widx] = 1'b1;
        unique_addr_cnt++;
      end
      if (unique_addr_cnt >= 2) cov_cnt[C_MEM_MULTI] = unique_addr_cnt;
      if (instr[11:8] != 4'b0)  cov_cnt[C_IMM12_BIG]++;
      if (funct[0]) begin
        cov_cnt[C_LDR]++; tc_instr_mask[4]=1;
        if (rd_val == 0) cov_cnt[C_MEM_ZERO]++;
      end else begin
        cov_cnt[C_STR]++; tc_instr_mask[5]=1;
        if (tc_str_seen[widx]) cov_cnt[C_MEM_OVR]++;
        tc_str_seen[widx] = 1'b1;
        if (wd == 0) cov_cnt[C_MEM_ZERO]++;
      end
    end else if (op == 2'b10 && cond == 4'b0000) begin
      cov_cnt[C_BEQ]++; tc_instr_mask[6]=1;
      if (pcs_src) begin
        if (instr[23]) cov_cnt[C_BEQ_T_BWD]++;
        else           cov_cnt[C_BEQ_T_FWD]++;
      end else cov_cnt[C_BEQ_NT]++;
    end

    seen_flags_mask = seen_flags_mask | post_flg;
    if (seen_flags_mask == 4'b1111) cov_cnt[C_FLAG_ALL] = 1;
  endtask

  // Quet kiem tra toan bo 256 tu DMEM khi ket thuc test
  task automatic verify_full_dmem(input logic [31:0] act_ram[0:255], input logic [31:0] exp_ram[0:255]);
    integer i;
    for (i = 0; i < 256; i = i + 1) begin
      if (act_ram[i] !== exp_ram[i]) begin
        tc_errors++; total_errors++;
        log_line($sformatf("  [FAIL][%s][DMEM_DUMP] Addr=0x%03h: EXP=0x%08h != ACT=0x%08h",
                           cur_tc, {i[7:0], 2'b00}, exp_ram[i], act_ram[i]));
      end
    end
  endtask

  task automatic report_timeout(input int max_cyc, input logic [31:0] pc);
    tc_errors++; total_errors++;
    log_line($sformatf("  [FAIL][%s][TIMEOUT] Vuot qua %0d chu ky tai PC=0x%08h", cur_tc, max_cyc, pc));
  endtask

  task automatic end_test();
    total_tests++;
    if (tc_instr_mask == 7'b111_1111) cov_cnt[C_FULL7]++;
    if (tc_errors == 0) begin
      passed_tests++;
      log_line($sformatf("[PASS] %-22s | Cycles=%2d | Errors=0", cur_tc, tc_cycles));
    end else begin
      failed_tests++;
      log_line($sformatf("[FAIL] %-22s | Cycles=%2d | Errors=%0d", cur_tc, tc_cycles, tc_errors));
    end
  endtask

  task automatic report();
    integer i;
    int hits;
    string s;
    hits = 0;

    log_line("========================================================================");
    log_line($sformatf("[SCOREBOARD] SUMMARY: %0d/%0d PASSED | %0d FAILED | Cycles=%0d | Errors=%0d",
                       passed_tests, total_tests, failed_tests, total_cycles, total_errors));
    log_line((total_errors == 0 && failed_tests == 0 && total_tests > 0) ?
             "             VERDICT: >>> ALL PASS <<<" : "             VERDICT: >>> FAIL <<<");
    log_line("========================================================================");

    cov_fd = $fopen("results/coverage_summary.txt", "w");
    s = "========================================================================";
    $display("%s", s); if (cov_fd) $fdisplay(cov_fd, "%s", s);
    s = "  FUNCTIONAL COVERAGE SUMMARY (24 HIT-BINS)  |  Hits | Status";
    $display("%s", s); if (cov_fd) $fdisplay(cov_fd, "%s", s);
    s = "---------------------------------------------+-------+--------";
    $display("%s", s); if (cov_fd) $fdisplay(cov_fd, "%s", s);

    for (i = 0; i < NUM_BINS; i = i + 1) begin
      if (cov_cnt[i] > 0) hits++;
      s = $sformatf("  %-42s | %5d | %s", cov_name[i], cov_cnt[i], (cov_cnt[i]>0) ? "HIT" : "MISS");
      $display("%s", s); if (cov_fd) $fdisplay(cov_fd, "%s", s);
    end

    s = "------------------------------------------------------------------------";
    $display("%s", s); if (cov_fd) $fdisplay(cov_fd, "%s", s);
    s = $sformatf("  TOTAL FUNCTIONAL COVERAGE: %0d / %0d (%.1f%%)", hits, NUM_BINS, (100.0*hits)/NUM_BINS);
    $display("%s", s); if (cov_fd) $fdisplay(cov_fd, "%s", s);
    s = "========================================================================";
    $display("%s", s); if (cov_fd) $fdisplay(cov_fd, "%s", s);

    if (cov_fd) $fclose(cov_fd);
    if (log_fd) $fclose(log_fd);
  endtask

endmodule