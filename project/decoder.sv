//==============================================================================
// File: rtl/decoder.sv
// Description: Main Decoder, ALU Decoder (ADD, SUB, AND, ORR) va PC Logic
// Reference: Harris & Harris - DDCA ARM Edition (Chapter 7)
//==============================================================================

module decoder (
  input  logic [1:0] Op,
  input  logic [5:0] Funct,
  input  logic [3:0] Rd,
  output logic [1:0] FlagW,
  output logic       PCS,
  output logic       RegW,
  output logic       MemW,
  output logic       MemtoReg,
  output logic       ALUSrc,
  output logic [1:0] ImmSrc,
  output logic [1:0] RegSrc,
  output logic [1:0] ALUControl
);
  logic [9:0] controls;
  logic       Branch, ALUOp;

  // Main Decoder
  // controls = {Branch, MemtoReg, MemW, ALUSrc, ImmSrc[1:0], RegW, RegSrc[1:0], ALUOp}
  always_comb begin
    case (Op)
      2'b00: begin
        if (Funct[5]) controls = 10'b0_0_0_1_00_1_00_1; // Data-processing Immediate
        else          controls = 10'b0_0_0_0_00_1_00_1; // Data-processing Register
      end
      2'b01: begin
        if (Funct[0]) controls = 10'b0_1_0_1_01_1_00_0; // LDR
        else          controls = 10'b0_0_1_1_01_0_10_0; // STR
      end
      2'b10:          controls = 10'b1_0_0_1_10_0_01_0; // B / BEQ
      default:        controls = 10'b0_0_0_0_00_0_00_0; // Unimplemented
    endcase
  end

  assign {Branch, MemtoReg, MemW, ALUSrc, ImmSrc, RegW, RegSrc, ALUOp} = controls;

  // ALU Decoder
  always_comb begin
    if (ALUOp) begin
      case (Funct[4:1])
        4'b0100: ALUControl = 2'b00; // ADD
        4'b0010: ALUControl = 2'b01; // SUB
        4'b0000: ALUControl = 2'b10; // AND
        4'b1100: ALUControl = 2'b11; // ORR
        default: ALUControl = 2'b00; // Unimplemented
      endcase

      // FlagW[1]: luu N, Z neu S=1; FlagW[0]: luu C, V neu S=1 va la ADD/SUB
      FlagW[1] = Funct[0];
      FlagW[0] = Funct[0] & (~ALUControl[1]);
    end else begin
      ALUControl = 2'b00; // Cong dia chi cho LDR, STR, B/BEQ
      FlagW      = 2'b00; // Khong cap nhat co
    end
  end

  // PC Logic
  assign PCS = ((Rd == 4'b1111) & RegW) | Branch;
endmodule
