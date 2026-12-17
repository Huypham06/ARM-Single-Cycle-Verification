//==============================================================================
// File: rtl/regfile.sv
// Description: Tap 16 thanh ghi 32-bit (2 cong doc to hop, 1 cong ghi dong bo)
//              Doc R15 (4'd15) tra ve PC+8. Co reset de dam bao trang thai
//              khoi dong xac dinh (khong bi X) khi chay Verification.
//==============================================================================

module regfile (
  input  logic        clk,
  input  logic        reset,
  input  logic        we3,
  input  logic [3:0]  ra1,
  input  logic [3:0]  ra2,
  input  logic [3:0]  wa3,
  input  logic [31:0] wd3,
  input  logic [31:0] r15,
  output logic [31:0] rd1,
  output logic [31:0] rd2
);
  logic [31:0] rf[0:14];
  integer i;

  always_ff @(posedge clk, posedge reset) begin
    if (reset) begin
      for (i = 0; i < 15; i = i + 1)
        rf[i] <= 32'b0;
    end else if (we3 && (wa3 != 4'b1111)) begin
      rf[wa3] <= wd3;
    end
  end

  assign rd1 = (ra1 == 4'b1111) ? r15 : rf[ra1];
  assign rd2 = (ra2 == 4'b1111) ? r15 : rf[ra2];
endmodule
