================================================================================
KIEM CHUNG THIET KE (DESIGN VERIFICATION) - BO XU LY ARM SINGLE-CYCLE 32-BIT
================================================================================

Du an xay dung moi truong kiem chung chuc nang tu dong tung chu ky
(Cycle-Accurate Self-Checking Verification Environment) bang SystemVerilog thuan
tren ModelSim Intel FPGA (10.5b / 2020.1) cho bo xu ly ARM Single-Cycle 32-bit
ho tro tap 7 lenh co ban (ADD, SUB, AND, ORR, LDR, STR, BEQ), bam sat Chuong 5,
6 va 7 giao trinh Digital Design and Computer Architecture - ARM Edition
(Harris & Harris).

- Sinh vien thuc hien : Pham Quang Huy (MSSV: 24020532) - Nhom 10
- Mon hoc             : Thiet ke so va Vi xu ly (UET - DHQGHN)
- Cong cu & Ngon ngu  : ModelSim Intel FPGA 10.5b / 2020.1 | SystemVerilog
- Ket qua kiem chung  : 18/18 PASSED | 0 FAILED | 144 Cycles | 0 Errors
                        24/24 Functional Coverage Hit-Bins (100.0%)

--------------------------------------------------------------------------------
1. CAU TRUC THU MUC DU AN
--------------------------------------------------------------------------------
CLASS_TKS4.TEAM10/
|-- project/                     # 12 tep RTL (16 module) CPU ARM Single-Cycle
|   |-- building_blocks.sv       # flopr, flopenr, mux2, adder
|   |-- alu.sv, extend.sv, regfile.sv
|   |-- decoder.sv, condlogic.sv, controller.sv, datapath.sv
|   `-- arm.sv, imem.sv, dmem.sv, top.sv
|-- testbench/                   # 5 tep Testbench SystemVerilog (khong dung UVM)
|   |-- tb_top.sv                # Top Testbench dieu phoi 18 Test Cases
|   |-- driver.sv                # Tao clk 10ns, reset, Sentinel HALT (0xFC) & Watchdog
|   |-- monitor.sv               # Lay mau 2 pha (negedge + 1ns & posedge + 1ns)
|   |-- reference_model.sv       # Golden Model doc lap (PC, Flags, R0..R14, DMEM)
|   `-- scoreboard.sv            # Doi chieu tung chu ky, quet 256 tu DMEM & 24 Bins
|-- tests/                       # 18 tep ma may .hex chia 7 nhom chuc nang
|   |-- test_reset_seq/          # TC01 (reset khoi dong), TC02 (reset nong)
|   |-- test_add_sub/            # TC03..TC07 (ADD/SUB co ban, 0, bien Imm8, co NZCV)
|   |-- test_logic/              # TC08 (AND mau bit), TC09 (ORR & bao toan co C, V)
|   |-- test_regfile/            # TC10 (du 15 thanh ghi R0..R14), TC11 (R15 = PC + 8)
|   |-- test_memory/             # TC12 (LDR du lieu 0 & offset >= 0x100), TC13 (STR ghi de)
|   |-- test_branch/             # TC14 (Not-Taken), TC15 (tien), TC16 (lui), TC17 (CondEx=0)
|   `-- test_integration/        # TC18 (chuong trinh tich hop day du 7/7 lenh)
|-- results/                     # Bang chung mo phong & dang song
|   |-- simulation.log           # Nhat ky doi chieu PASS/FAIL tung chu ky
|   |-- coverage_summary.txt     # Bang thong ke 24/24 Functional Coverage Hit-Bins
|   `-- waveforms/               # 6 anh dang song .png va du lieu .wlf
|-- run.do                       # Kich ban chay toan bo 18 TC hoac chay le 1 TC
|-- README.txt                   # Huong dan tai lap mo phong (tep nay)
`-- PhamQuangHuy.pdf             # Bao cao tong ket Project cuoi ky

--------------------------------------------------------------------------------
2. HUONG DAN TAI LAP MO PHONG TREN MODELSIM
--------------------------------------------------------------------------------
Buoc 1: Mo phan mem ModelSim - Intel FPGA Edition (10.5b hoac 2020.1).

Buoc 2: Chuyen thu muc lam viec ve thu muc goc CLASS_TKS4.TEAM10:
  - Giao dien : File -> Change Directory... -> chon thu muc CLASS_TKS4.TEAM10
  - Hoac go trong cua so Transcript:
        cd <duong_dan_toi_thu_muc>/CLASS_TKS4.TEAM10

Buoc 3: Chay mo phong trong cua so Transcript:
  - Chay toan bo 18 Test Cases + tu mo Waveform:
        do run.do

  - Chay le 1 Test Case bat ky (TC01..TC18) kem in log chi tiet tung chu ky:
        do run.do TC05 1
        do run.do TC09 1
        do run.do TC11 1
        do run.do TC13 1
        do run.do TC16 1
        do run.do TC18 1

--------------------------------------------------------------------------------
3. KET QUA KY VONG
--------------------------------------------------------------------------------
- Bien dich : 17/17 tep (12 RTL + 5 TB) thanh cong voi 0 Errors, 0 Warnings.
- Tong ket  :
    [SCOREBOARD] SUMMARY: 18/18 PASSED | 0 FAILED | Cycles=144 | Errors=0
                 VERDICT: >>> ALL PASS <<<
    TOTAL FUNCTIONAL COVERAGE: 24 / 24 (100.0%)
================================================================================
