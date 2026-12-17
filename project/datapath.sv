//==============================================================================
// File: rtl/datapath.sv
// Description: Duong du lieu (Datapath) cho bo xu ly ARM Single-Cycle 32-bit
//==============================================================================

module datapath (
  input  logic        clk,
  input  logic        reset,
  input  logic [1:0]  RegSrc,
  input  logic        RegWrite,
  input  logic [1:0]  ImmSrc,
  input  logic        ALUSrc,
  input  logic [1:0]  ALUControl,
  input  logic        MemtoReg,
  input  logic        PCSrc,
  output logic [3:0]  ALUFlags,
  output logic [31:0] PC,
  input  logic [31:0] Instr,
  output logic [31:0] ALUResult,
  output logic [31:0] WriteData,
  input  logic [31:0] ReadData
);
  logic [31:0] PCNext, PCPlus4, PCPlus8;
  logic [31:0] ExtImm, SrcA, SrcB, Result;
  logic [3:0]  RA1, RA2;

  // Next PC logic
  mux2 #(32) u_pcmux (
    .d0 (PCPlus4),
    .d1 (Result),
    .s  (PCSrc),
    .y  (PCNext)
  );

  flopr #(32) u_pcreg (
    .clk   (clk),
    .reset (reset),
    .d     (PCNext),
    .q     (PC)
  );

  adder #(32) u_pcadd1 (
    .a (PC),
    .b (32'd4),
    .y (PCPlus4)
  );

  adder #(32) u_pcadd2 (
    .a (PCPlus4),
    .b (32'd4),
    .y (PCPlus8)
  );

  // Register File logic
  mux2 #(4) u_ra1mux (
    .d0 (Instr[19:16]),
    .d1 (4'b1111),
    .s  (RegSrc[0]),
    .y  (RA1)
  );

  mux2 #(4) u_ra2mux (
    .d0 (Instr[3:0]),
    .d1 (Instr[15:12]),
    .s  (RegSrc[1]),
    .y  (RA2)
  );

  regfile u_regfile (
    .clk   (clk),
    .reset (reset),
    .we3   (RegWrite),
    .ra1   (RA1),
    .ra2   (RA2),
    .wa3   (Instr[15:12]),
    .wd3   (Result),
    .r15   (PCPlus8),
    .rd1   (SrcA),
    .rd2   (WriteData)
  );

  mux2 #(32) u_resmux (
    .d0 (ALUResult),
    .d1 (ReadData),
    .s  (MemtoReg),
    .y  (Result)
  );

  extend u_extend (
    .Instr  (Instr[23:0]),
    .ImmSrc (ImmSrc),
    .ExtImm (ExtImm)
  );

  // ALU logic
  mux2 #(32) u_srcbmux (
    .d0 (WriteData),
    .d1 (ExtImm),
    .s  (ALUSrc),
    .y  (SrcB)
  );

  alu u_alu (
    .a          (SrcA),
    .b          (SrcB),
    .ALUControl (ALUControl),
    .Result     (ALUResult),
    .ALUFlags   (ALUFlags)
  );
endmodule
