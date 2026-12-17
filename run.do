# ==============================================================================
# File: run.do
# Usage:
#   do run.do            -> Chay tat ca 18 Test Cases (TC01..TC18)
#   do run.do TC05 1     -> Chay rieng TC05 va in log chi tiet tung chu ky
#   do run.do TC16 1     -> Chay rieng TC16 (vong lap BEQ lui)
# ==============================================================================
catch {quit -sim}
quietly set TEST_NAME "ALL"
quietly set VERBOSE   0
quietly set INJECT    0

if {$argc >= 1} { quietly set TEST_NAME $1 }
if {$argc >= 2} { quietly set VERBOSE   $2 }
if {$argc >= 3} { quietly set INJECT    $3 }

file mkdir results
file mkdir results/waveforms

if {[file exists work]} {
    vdel -lib work -all
}
vlib work
# Luu y: Khong goi 'vmap work work' de tranh loi Permission denied khi ghi vao
# modelsim.ini toan cuc o thu muc cai dat ModelSim (khong can quyen Admin/.mpf).

# 1. Bien dich toan bo 12 tep thiet ke RTL (project/)
vlog -sv -work work project/building_blocks.sv
vlog -sv -work work project/extend.sv
vlog -sv -work work project/alu.sv
vlog -sv -work work project/regfile.sv
vlog -sv -work work project/datapath.sv
vlog -sv -work work project/condlogic.sv
vlog -sv -work work project/decoder.sv
vlog -sv -work work project/controller.sv
vlog -sv -work work project/arm.sv
vlog -sv -work work project/imem.sv
vlog -sv -work work project/dmem.sv
vlog -sv -work work project/top.sv

# 2. Bien dich 5 tep Testbench Verification (testbench/)
vlog -sv -work work testbench/driver.sv
vlog -sv -work work testbench/monitor.sv
vlog -sv -work work testbench/reference_model.sv
vlog -sv -work work testbench/scoreboard.sv
vlog -sv -work work testbench/tb_top.sv

# 3. Khoi chay mo phong & luu file song .wlf rieng cho tung truong hop
quietly set WLF_FILE "results/waveforms/[string tolower $TEST_NAME].wlf"
vsim -voptargs=+acc -wlf $WLF_FILE +TEST=$TEST_NAME +VERBOSE=$VERBOSE +INJECT_BUG=$INJECT work.tb_top

# 4. Cau hinh cua so Wave chuan cho tung truong hop
add wave -noupdate -divider "CLOCK & RESET"
add wave -noupdate -radix binary /tb_top/clk
add wave -noupdate -radix binary /tb_top/reset

add wave -noupdate -divider "SCOREBOARD STATUS"
add wave -noupdate -radix unsigned /tb_top/u_sb/passed_tests
add wave -noupdate -radix unsigned /tb_top/u_sb/failed_tests
add wave -noupdate -radix unsigned /tb_top/u_sb/total_errors

add wave -noupdate -divider "FETCH & DECODE"
add wave -noupdate -radix hexadecimal /tb_top/dut/PC
add wave -noupdate -radix hexadecimal /tb_top/dut/Instr

add wave -noupdate -divider "CONTROL & FLAGS"
add wave -noupdate -radix binary      /tb_top/dut/u_arm/u_controller/u_condlogic/Flags
add wave -noupdate -radix binary      /tb_top/dut/u_arm/u_controller/u_condlogic/CondEx
add wave -noupdate -radix binary      /tb_top/dut/u_arm/u_controller/PCSrc
add wave -noupdate -radix binary      /tb_top/dut/u_arm/u_controller/RegWrite
add wave -noupdate -radix binary      /tb_top/dut/u_arm/u_controller/MemWrite
add wave -noupdate -radix binary      /tb_top/dut/u_arm/u_controller/ALUSrc
add wave -noupdate -radix binary      /tb_top/dut/u_arm/u_controller/MemtoReg

add wave -noupdate -divider "ALU & DATA MEMORY"
add wave -noupdate -radix hexadecimal /tb_top/dut/u_arm/u_datapath/SrcA
add wave -noupdate -radix hexadecimal /tb_top/dut/u_arm/u_datapath/SrcB
add wave -noupdate -radix hexadecimal /tb_top/DataAdr
add wave -noupdate -radix hexadecimal /tb_top/WriteData
add wave -noupdate -radix hexadecimal /tb_top/dut/ReadData

add wave -noupdate -divider "REGISTER FILE (R0..R14)"
add wave -noupdate -radix hexadecimal /tb_top/rf_probe

# 5. Chay mo phong, hien ten tin hieu ngan gon va phong to toan bo dang song
configure wave -signalnamewidth 1
configure wave -namecolwidth 150
configure wave -valuecolwidth 85
configure wave -timelineunits ns
run -all
wave zoom full