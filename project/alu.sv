//==============================================================================
// File: rtl/alu.sv
// Description: 32-bit ALU ho tro ADD, SUB, AND, ORR va xuat 4 co {N, Z, C, V}
// ALUControl:  00 = ADD, 01 = SUB, 10 = AND, 11 = ORR
//==============================================================================

module alu (
  input  logic [31:0] a,
  input  logic [31:0] b,
  input  logic [1:0]  ALUControl,
  output logic [31:0] Result,
  output logic [3:0]  ALUFlags
);
  logic        neg, zero, carry, overflow;
  logic [31:0] condinvb;
  logic [32:0] sum;

  // Khi ALUControl[0] = 1 (SUB): a + (~b) + 1
  assign condinvb = ALUControl[0] ? ~b : b;
  assign sum      = {1'b0, a} + {1'b0, condinvb} + {32'b0, ALUControl[0]};

  always_comb begin
    case (ALUControl)
      2'b00:   Result = sum[31:0]; // ADD
      2'b01:   Result = sum[31:0]; // SUB / CMP
      2'b10:   Result = a & b;     // AND
      2'b11:   Result = a | b;     // ORR
      default: Result = 32'b0;
    endcase
  end

  // Tinh toan 4 co trang thai NZCV chuan ARM (Figure 5.15)
  assign neg      = Result[31];
  assign zero     = (Result == 32'b0);
  assign carry    = (~ALUControl[1]) & sum[32];
  assign overflow = (~ALUControl[1]) &
                    ~(ALUControl[0] ^ a[31] ^ b[31]) &
                    (a[31] ^ sum[31]);

  assign ALUFlags = {neg, zero, carry, overflow};
endmodule
