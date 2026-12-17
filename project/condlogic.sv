//==============================================================================
// File: rtl/condlogic.sv
// Description: Luu tru thanh ghi co trang thai NZCV va kiem tra dieu kien Cond
//              de cho phep/chan PCSrc, RegWrite, MemWrite va FlagWrite.
//==============================================================================

module condlogic (
  input  logic       clk,
  input  logic       reset,
  input  logic [3:0] Cond,
  input  logic [3:0] ALUFlags,
  input  logic [1:0] FlagW,
  input  logic       PCS,
  input  logic       RegW,
  input  logic       MemW,
  output logic       PCSrc,
  output logic       RegWrite,
  output logic       MemWrite
);
  logic [1:0] FlagWrite;
  logic [3:0] Flags;
  logic       CondEx;

  flopenr #(2) u_flagreg_nz (
    .clk   (clk),
    .reset (reset),
    .en    (FlagWrite[1]),
    .d     (ALUFlags[3:2]),
    .q     (Flags[3:2])
  );

  flopenr #(2) u_flagreg_cv (
    .clk   (clk),
    .reset (reset),
    .en    (FlagWrite[0]),
    .d     (ALUFlags[1:0]),
    .q     (Flags[1:0])
  );

  condcheck u_condcheck (
    .Cond   (Cond),
    .Flags  (Flags),
    .CondEx (CondEx)
  );

  assign FlagWrite = FlagW & {2{CondEx}};
  assign RegWrite  = RegW  & CondEx;
  assign MemWrite  = MemW  & CondEx;
  assign PCSrc     = PCS   & CondEx;
endmodule

module condcheck (
  input  logic [3:0] Cond,
  input  logic [3:0] Flags,
  output logic       CondEx
);
  logic neg, zero, carry, overflow, ge;

  assign {neg, zero, carry, overflow} = Flags;
  assign ge = (neg == overflow);

  always_comb begin
    case (Cond)
      4'b0000: CondEx = zero;             // EQ: Equal
      4'b0001: CondEx = ~zero;            // NE: Not equal
      4'b0010: CondEx = carry;            // CS/HS: Unsigned >=
      4'b0011: CondEx = ~carry;           // CC/LO: Unsigned <
      4'b0100: CondEx = neg;              // MI: Negative
      4'b0101: CondEx = ~neg;             // PL: Positive or zero
      4'b0110: CondEx = overflow;         // VS: Overflow
      4'b0111: CondEx = ~overflow;        // VC: No overflow
      4'b1000: CondEx = carry & ~zero;    // HI: Unsigned >
      4'b1001: CondEx = ~(carry & ~zero); // LS: Unsigned <=
      4'b1010: CondEx = ge;               // GE: Signed >=
      4'b1011: CondEx = ~ge;              // LT: Signed <
      4'b1100: CondEx = ~zero & ge;       // GT: Signed >
      4'b1101: CondEx = ~(~zero & ge);    // LE: Signed <=
      4'b1110: CondEx = 1'b1;             // AL: Always (Unconditional)
      default: CondEx = 1'b0;             // Undefined
    endcase
  end
endmodule