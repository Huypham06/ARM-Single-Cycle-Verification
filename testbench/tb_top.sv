//==============================================================================
// File: tb/tb_top.sv
// Description: Top-level Testbench dieu phoi DUT + Driver + Monitor +
//              Reference Model + Scoreboard cho 18 Test Cases doc lap.
//==============================================================================
`timescale 1ns/1ps

module tb_top;
  logic        clk, reset, monitor_en;
  logic [31:0] WriteData, DataAdr;
  logic        MemWrite;
  logic [31:0] rf_probe [0:14];

  // 1. Khoi tao DUT (rtl/top.sv)
  top #(.IMEM_DEPTH(256), .DMEM_DEPTH(256), .MEM_FILE("")) dut (
    .clk       (clk),
    .reset     (reset),
    .WriteData (WriteData),
    .DataAdr   (DataAdr),
    .MemWrite  (MemWrite)
  );

  genvar g;
  generate
    for (g = 0; g < 15; g = g + 1) begin : gen_rf_probe
      assign rf_probe[g] = dut.u_arm.u_datapath.u_regfile.rf[g];
    end
  endgenerate

  // 2. Khoi tao 4 thanh phan Verification
  driver u_drv (
    .clk        (clk),
    .reset      (reset),
    .monitor_en (monitor_en),
    .MemWrite   (MemWrite),
    .DataAdr    (DataAdr)
  );

  monitor u_mon (
    .clk        (clk),
    .reset      (reset),
    .monitor_en (monitor_en),
    .PC         (dut.u_arm.PC),
    .Instr      (dut.u_arm.Instr),
    .DataAdr    (DataAdr),
    .WriteData  (WriteData),
    .ReadData   (dut.u_arm.ReadData),
    .SrcA       (dut.u_arm.u_datapath.SrcA),
    .SrcB       (dut.u_arm.u_datapath.SrcB),
    .MemWrite   (MemWrite),
    .RegWrite   (dut.u_arm.u_controller.RegWrite),
    .PCSrc      (dut.u_arm.u_controller.PCSrc),
    .CondEx     (dut.u_arm.u_controller.u_condlogic.CondEx),
    .FlagWrite  (dut.u_arm.u_controller.u_condlogic.FlagWrite),
    .Flags      (dut.u_arm.u_controller.u_condlogic.Flags),
    .rf         (rf_probe)
  );

  reference_model u_ref ();
  scoreboard      u_sb  ();

  // 3. Dong bo kiem tra moi chu ky
  bit verbose = 1'b0;
  always @(u_mon.sample_done) begin
    u_ref.step(u_mon.instr);
    u_sb.check_cycle(
      u_mon.pc, u_mon.instr, u_mon.data_adr, u_mon.write_data, u_mon.read_data,
      u_mon.src_a, u_mon.src_b, u_mon.post_pc,
      u_mon.cond_ex, u_mon.pcs_src, u_mon.reg_write, u_mon.mem_write,
      u_mon.flag_write, u_mon.post_flags, u_mon.post_rf,
      u_ref.pre_pc, u_ref.exp_alu_res, u_ref.exp_write_data, u_ref.exp_read_data, u_ref.ref_pc,
      u_ref.exp_cond_ex, u_ref.exp_pcs_src, u_ref.exp_reg_write, u_ref.exp_mem_write,
      u_ref.exp_flag_write, u_ref.ref_flags, u_ref.ref_rf, verbose
    );
  end

  // 4. Cac ham tien ich nap test & chay tu dong
  string test_filter;
  int    cur_tid = 0;

  function automatic bit want(input string name);
    return (test_filter == "ALL" || test_filter == name);
  endfunction

  task automatic load_test(input int id, input string name, input string hex_file, input int n_words);
    integer i;
    cur_tid = id;
    u_sb.start_test(name);
    u_drv.apply_reset(2);
    for (i = 0; i < 256; i = i + 1) begin
      dut.u_imem.RAM[i] = 32'h0;
      dut.u_dmem.RAM[i] = 32'h0;
    end
    u_ref.clear_dmem();
    u_ref.reset_cpu();
    $readmemh(hex_file, dut.u_imem.RAM, 0, n_words - 1);
  endtask

  task automatic preload(input logic [31:0] byte_addr, input logic [31:0] val);
    dut.u_dmem.RAM[byte_addr[9:2]] = val;
    u_ref.preload_dmem(byte_addr, val);
  endtask

  task automatic execute_until_halt(input int max_cyc, input bit check_init_rst = 1'b1);
    bit timed_out;
    int ran_cyc;
    if (check_init_rst)
      u_sb.check_reset(dut.u_arm.PC, dut.u_arm.u_controller.u_condlogic.Flags, rf_probe, 0);
    u_drv.release_reset();
    u_drv.run_until_halt(max_cyc, timed_out, ran_cyc);
    if (timed_out)
      u_sb.report_timeout(max_cyc, dut.u_arm.PC);
    u_sb.verify_full_dmem(dut.u_dmem.RAM, u_ref.ref_dmem);
    u_sb.end_test();
  endtask

  // 5. Kich ban chay 18 Test Cases doc lap ("1 file = 1 muc tieu")
  int v_arg, bug_arg;
  initial begin
    $timeformat(-9, 1, " ns", 6);
    if (!$value$plusargs("TEST=%s", test_filter)) test_filter = "ALL";
    if ($value$plusargs("VERBOSE=%d", v_arg))     verbose = (v_arg != 0);
    if (!$value$plusargs("INJECT_BUG=%d", bug_arg)) bug_arg = 0;

    if (bug_arg == 1) begin
      $display("[DEMO BUG] Tiem loi co tinh: ep ALUSrc = 0 trong datapath!");
      force dut.u_arm.u_datapath.ALUSrc = 1'b0;
    end

    u_sb.init_sb();
    @(posedge clk);

    // Nhom 1: Reset & Tuan tu
    if (want("TC01")) begin
      load_test(1, "TC01_RST_BOOT", "tests/test_reset_seq/tc01_rst_boot.hex", 4);
      execute_until_halt(30);
    end

    if (want("TC02")) begin
      load_test(2, "TC02_RST_HOT", "tests/test_reset_seq/tc02_rst_hot.hex", 4);
      u_sb.check_reset(dut.u_arm.PC, dut.u_arm.u_controller.u_condlogic.Flags, rf_probe, 0);
      u_drv.release_reset();
      u_drv.run_fixed_cycles(2);
      u_drv.apply_reset(2);
      u_ref.reset_cpu();
      u_sb.check_reset(dut.u_arm.PC, dut.u_arm.u_controller.u_condlogic.Flags, rf_probe, 1);
      execute_until_halt(30, 1'b0);
    end

    // Nhom 2: So hoc (ADD, SUB)
    if (want("TC03")) begin
      load_test(3, "TC03_ADD_IMM_REG", "tests/test_add_sub/tc03_add_imm_reg.hex", 5);
      execute_until_halt(30);
    end

    if (want("TC04")) begin
      load_test(4, "TC04_ADD_ZERO_EDGE", "tests/test_add_sub/tc04_add_zero_edge.hex", 6);
      execute_until_halt(30);
    end

    if (want("TC05")) begin
      load_test(5, "TC05_ADD_OVF_FLAGS", "tests/test_add_sub/tc05_add_ovf_flags.hex", 7);
      preload(32'h00, 32'h7FFF_FFFF);
      preload(32'h04, 32'hFFFF_FFFF);
      execute_until_halt(30);
    end

    if (want("TC06")) begin
      load_test(6, "TC06_SUB_BASIC_ZERO", "tests/test_add_sub/tc06_sub_basic_zero.hex", 5);
      execute_until_halt(30);
    end

    if (want("TC07")) begin
      load_test(7, "TC07_SUB_NEG_OVF", "tests/test_add_sub/tc07_sub_neg_ovf.hex", 6);
      preload(32'h08, 32'h8000_0000);
      execute_until_halt(30);
    end

    // Nhom 3: Logic (AND, ORR)
    if (want("TC08")) begin
      load_test(8, "TC08_AND_PATTERNS", "tests/test_logic/tc08_and_patterns.hex", 7);
      preload(32'h00, 32'h0000_0000);
      preload(32'h04, 32'hFFFF_FFFF);
      preload(32'h08, 32'h5555_5555);
      preload(32'h0C, 32'hAAAA_AAAA);
      execute_until_halt(30);
    end

    if (want("TC09")) begin
      load_test(9, "TC09_ORR_PATTERNS", "tests/test_logic/tc09_orr_patterns.hex", 8);
      preload(32'h04, 32'hFFFF_FFFF);
      preload(32'h08, 32'h5555_5555);
      preload(32'h0C, 32'hAAAA_AAAA);
      execute_until_halt(30);
    end

    // Nhom 4: Tap thanh ghi (R0..R14 & R15 = PC + 8)
    if (want("TC10")) begin
      load_test(10, "TC10_REG_ALL15", "tests/test_regfile/tc10_reg_all15.hex", 18);
      execute_until_halt(40);
    end

    if (want("TC11")) begin
      load_test(11, "TC11_R15_PC8", "tests/test_regfile/tc11_r15_pc8.hex", 6);
      execute_until_halt(30);
    end

    // Nhom 5: Bo nho du lieu (LDR, STR)
    if (want("TC12")) begin
      load_test(12, "TC12_LDR_BASIC", "tests/test_memory/tc12_ldr_basic.hex", 6);
      preload(32'h00,  32'h0000_0000);
      preload(32'h10,  32'h1234_5678);
      preload(32'h104, 32'hABCD_EF01);
      execute_until_halt(30);
    end

    if (want("TC13")) begin
      load_test(13, "TC13_STR_OVERWRITE", "tests/test_memory/tc13_str_overwrite.hex", 7);
      execute_until_halt(30);
    end

    // Nhom 6: Re nhanh BEQ & Dieu kien CondEx
    if (want("TC14")) begin
      load_test(14, "TC14_BEQ_NOTAKEN", "tests/test_branch/tc14_beq_notaken.hex", 6);
      execute_until_halt(30);
    end

    if (want("TC15")) begin
      load_test(15, "TC15_BEQ_FWD", "tests/test_branch/tc15_beq_fwd.hex", 6);
      execute_until_halt(30);
    end

    if (want("TC16")) begin
      load_test(16, "TC16_BEQ_BWD_LOOP", "tests/test_branch/tc16_beq_bwd_loop.hex", 10);
      execute_until_halt(80);
    end

    if (want("TC17")) begin
      load_test(17, "TC17_COND_ILLEGAL", "tests/test_branch/tc17_cond_illegal.hex", 9);
      preload(32'h20, 32'h0000_0099);
      execute_until_halt(30);
    end

    // Nhom 7: Chuong trinh tich hop 7/7 lenh
    if (want("TC18")) begin
      load_test(18, "TC18_INTEGRATION", "tests/test_integration/tc18_integration.hex", 17);
      execute_until_halt(80);
    end

    u_sb.report();
    $display("[TB_TOP] Hoan tat mo phong 18 Test Cases tai %0t.", $time);
    $stop;
  end

endmodule