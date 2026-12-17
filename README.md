# ARM Single-Cycle 32-bit Processor — Design Verification

![Language](https://img.shields.io/badge/Language-SystemVerilog-blue)
![Simulator](https://img.shields.io/badge/Simulator-ModelSim%20Intel%20FPGA-0071C5)
![Tests](https://img.shields.io/badge/Tests-18%2F18%20PASSED-brightgreen)
![Coverage](https://img.shields.io/badge/Functional%20Coverage-24%2F24%20(100%25)-brightgreen)
![Errors](https://img.shields.io/badge/Errors%20%26%20Warnings-0-success)

Môi trường **kiểm chứng chức năng tự động từng chu kỳ (Cycle-Accurate Self-Checking Verification Environment)** bằng **SystemVerilog thuần** (không dùng UVM) trên **ModelSim Intel FPGA (10.5b / 2020.1)** cho bộ xử lý **ARM Single-Cycle 32-bit**, bám sát Chương 5–7 giáo trình *Digital Design and Computer Architecture — ARM Edition* (Harris & Harris).

> 📄 **Báo cáo chi tiết:** [báo cáo projects.pdf](b%C3%A1o%20c%C3%A1o%20projects.pdf)  
> 📊 **Log mô phỏng & Coverage:** [simulation.log](results/simulation.log) | [coverage_summary.txt](results/coverage_summary.txt)

---

## 1. Phạm vi thiết kế & Tập lệnh hỗ trợ

Bộ xử lý ARM Single-Cycle 32-bit hỗ trợ **7 lệnh cơ bản** thực thi hoàn tất trong 1 chu kỳ xung nhịp (`10 ns`):

| Nhóm lệnh | Lệnh | Mô tả |
|---|---|---|
| **Data-Processing** | `ADD`, `SUB`, `AND`, `ORR` | Xử lý toán hạng thanh ghi / Immediate 8-bit, cập nhật cờ `N, Z, C, V` khi `S = 1` |
| **Memory** | `LDR`, `STR` | Truy xuất Data Memory 32-bit với địa chỉ cơ sở + Offset 12-bit (`Imm12`) |
| **Branch** | `BEQ` | Rẽ nhánh có điều kiện theo cờ `Z` với địa chỉ đích `PC + 8 + SignExt(Imm24 << 2)` |

---

## 2. Kiến trúc môi trường kiểm chứng (Testbench)

Môi trường kiểm chứng được mô-đun hóa thành 5 thành phần độc lập trong [`testbench/`](testbench/):

| Tệp | Vai trò |
|---|---|
| [`tb_top.sv`](testbench/tb_top.sv) | Điều phối nạp bộ nhớ lệnh `.hex`, chạy tuần tự 18 Test Cases và xuất báo cáo tổng hợp |
| [`driver.sv`](testbench/driver.sv) | Phát xung nhịp `clk` (`10 ns`), tín hiệu `reset`, cơ chế dừng Sentinel HALT (`0xFC`) và Watchdog |
| [`monitor.sv`](testbench/monitor.sv) | Lấy mẫu 2 pha (`negedge + 1ns` & `posedge + 1ns`) thu thập `PC`, `Instr`, tín hiệu điều khiển, cờ `NZCV`, `R0..R14` và bus `DMEM` |
| [`reference_model.sv`](testbench/reference_model.sv) | Golden Model độc lập mô phỏng chính xác trạng thái kiến trúc (`PC`, `Flags`, `R0..R14`, `256` từ `DMEM`) |
| [`scoreboard.sv`](testbench/scoreboard.sv) | So sánh tự động từng chu kỳ giữa DUT và Golden Model, kiểm tra toàn bộ 256 ô nhớ `DMEM` cuối mỗi TC và thống kê 24 Functional Coverage Bins |

---

## 3. Cấu trúc thư mục

```text
ARM-Single-Cycle-Verification/
├── project/                     # 12 tệp RTL (16 module) CPU ARM Single-Cycle
│   ├── building_blocks.sv       # flopr, flopenr, mux2, adder
│   ├── alu.sv, extend.sv, regfile.sv
│   ├── decoder.sv, condlogic.sv, controller.sv, datapath.sv
│   └── arm.sv, imem.sv, dmem.sv, top.sv
├── testbench/                   # 5 tệp Testbench SystemVerilog thuần
│   ├── tb_top.sv, driver.sv, monitor.sv
│   └── reference_model.sv, scoreboard.sv
├── tests/                       # 18 tệp mã máy .hex chia theo 7 nhóm chức năng
│   ├── test_reset_seq/          # TC01..TC02: Boot reset & Hot reset
│   ├── test_add_sub/            # TC03..TC07: ADD/SUB cơ bản, 0, biên Imm8, cờ NZCV
│   ├── test_logic/              # TC08..TC09: AND/ORR mẫu bit & bảo toàn cờ C, V
│   ├── test_regfile/            # TC10..TC11: Độc lập R0..R14 & quy ước R15 = PC + 8
│   ├── test_memory/             # TC12..TC13: LDR offset lớn & STR ghi đè nhiều địa chỉ
│   ├── test_branch/             # TC14..TC17: BEQ not-taken/tiến/lùi (vòng lặp) & CondEx=0
│   └── test_integration/        # TC18: Chương trình tích hợp đầy đủ 7/7 lệnh
├── results/
│   ├── simulation.log           # Nhật ký đối chiếu PASS/FAIL từng chu kỳ
│   ├── coverage_summary.txt     # Thống kê 24/24 Functional Coverage Hit-Bins
│   └── waveforms/               # Ảnh dạng sóng (.png) và dữ liệu sóng (.wlf)
├── run.do                       # Script chạy tự động trên ModelSim
├── README.md                    # Tài liệu giới thiệu dự án
└── báo cáo projects.pdf         # Báo cáo tổng kết Project cuối kỳ
```

---

## 4. Kết quả kiểm chứng

| Nhóm kiểm chứng | Test Cases | Số chu kỳ | Kết quả |
|---|---|---:|---|
| Reset & Tuần tự | `TC01` – `TC02` | 8 | ✅ PASS |
| Số học (`ADD`, `SUB`, cờ `NZCV`) | `TC03` – `TC07` | 30 | ✅ PASS |
| Logic (`AND`, `ORR`, bảo toàn `C, V`) | `TC08` – `TC09` | 15 | ✅ PASS |
| Tập thanh ghi (`R0..R14`, `R15 = PC+8`) | `TC10` – `TC11` | 21 | ✅ PASS |
| Bộ nhớ dữ liệu (`LDR`, `STR`) | `TC12` – `TC13` | 14 | ✅ PASS |
| Rẽ nhánh & Điều kiện (`BEQ`, `CondEx=0`) | `TC14` – `TC17` | 29 | ✅ PASS |
| Tích hợp toàn hệ thống (7/7 lệnh) | `TC18` | 27 | ✅ PASS |
| **Tổng cộng** | **18 / 18 Test Cases** | **144 Cycles** | **✅ 18/18 PASSED \| 0 Errors \| 24/24 Bins (100.0%)** |

---

## 5. Dạng sóng tiêu biểu (Waveforms)

### TC18 — Chương trình tích hợp đầy đủ cả 7 lệnh (`ADD`, `SUB`, `AND`, `ORR`, `LDR`, `STR`, `BEQ`)
![TC18 Integration Waveform](results/waveforms/TC18.png)

### TC16 — Rẽ nhánh lùi `BEQ` tạo vòng lặp 3 lần
![TC16 Backward Branch Loop Waveform](results/waveforms/TC16.png)

### TC05 — Phép cộng `ADDS` kiểm tra đầy đủ cờ trạng thái `N, Z, C, V`
![TC05 ADD Flags Waveform](results/waveforms/TC05.png)

<details>
<summary><b>Xem thêm dạng sóng khác (TC09, TC11, TC13)</b></summary>

#### TC09 — Lệnh `ORRS` và bảo toàn cờ `C, V`
![TC09 ORR Waveform](results/waveforms/TC09.png)

#### TC11 — Quy ước thanh ghi `R15 = PC + 8` và nhảy qua ghi `R15`
![TC11 R15 PC+8 Waveform](results/waveforms/TC11.png)

#### TC13 — Lệnh ghi `STR` nhiều địa chỉ và ghi đè bộ nhớ
![TC13 STR Overwrite Waveform](results/waveforms/TC13.png)

</details>

---

## 6. Hướng dẫn chạy mô phỏng trên ModelSim

1. Mở **ModelSim — Intel FPGA Edition** (`10.5b` hoặc `2020.1`).
2. Chuyển thư mục làm việc về thư mục gốc của dự án (`File → Change Directory...` hoặc lệnh `cd` trong cửa sổ Transcript).
3. Chạy lệnh trong cửa sổ **Transcript**:

```tcl
# Chạy toàn bộ 18 Test Cases + mở Waveform tổng hợp
do run.do

# Chạy riêng 1 Test Case bất kỳ (TC01..TC18) kèm log chi tiết từng chu kỳ
do run.do TC05 1
do run.do TC16 1
do run.do TC18 1

# (Tùy chọn) Demo khả năng phát hiện lỗi của Scoreboard (ép ALUSrc = 0)
do run.do TC01 0 1
```

**Kết quả kỳ vọng trên Transcript:**
```text
[SCOREBOARD] SUMMARY: 18/18 PASSED | 0 FAILED | Cycles=144 | Errors=0
             VERDICT: >>> ALL PASS <<<
TOTAL FUNCTIONAL COVERAGE: 24 / 24 (100.0%)
```

---

## 7. Thông tin tác giả

- **Sinh viên thực hiện:** Phạm Quang Huy (MSSV: `24020532`) — Nhóm 10
- **Ngành:** Kỹ thuật Máy tính (CN2) — Trường Đại học Công nghệ, ĐHQGHN (UET–VNU)
- **Môn học:** Thiết kế số và Vi xử lý
