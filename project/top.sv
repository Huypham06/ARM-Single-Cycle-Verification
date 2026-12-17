//==============================================================================
// File: rtl/top.sv
// Description: Module dinh (Top-Level) ghep noi CPU ARM voi IMEM va DMEM
//==============================================================================

module top #(
  parameter int    IMEM_DEPTH = 256,
  parameter int    DMEM_DEPTH = 256,
  parameter string MEM_FILE   = ""
) (
  input  logic        clk,
  input  logic        reset,
  output logic [31:0] WriteData,
  output logic [31:0] DataAdr,
  output logic        MemWrite
);
  logic [31:0] PC, Instr, ReadData;

  arm u_arm (
    .clk       (clk),
    .reset     (reset),
    .PC        (PC),
    .Instr     (Instr),
    .MemWrite  (MemWrite),
    .ALUResult (DataAdr),
    .WriteData (WriteData),
    .ReadData  (ReadData)
  );

  imem #(
    .DEPTH    (IMEM_DEPTH),
    .MEM_FILE (MEM_FILE)
  ) u_imem (
    .a  (PC),
    .rd (Instr)
  );

  dmem #(
    .DEPTH (DMEM_DEPTH)
  ) u_dmem (
    .clk (clk),
    .we  (MemWrite),
    .a   (DataAdr),
    .wd  (WriteData),
    .rd  (ReadData)
  );
endmodule
