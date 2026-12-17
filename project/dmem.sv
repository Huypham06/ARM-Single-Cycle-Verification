//==============================================================================
// File: rtl/dmem.sv
// Description: Bo nho du lieu (Data Memory) - Word-aligned.
//              Doc to hop (combinational), ghi dong bo theo canh len clk.
//==============================================================================

module dmem #(
  parameter int DEPTH = 256
) (
  input  logic        clk,
  input  logic        we,
  input  logic [31:0] a,
  input  logic [31:0] wd,
  output logic [31:0] rd
);
  localparam int ADDR_WIDTH = $clog2(DEPTH);

  logic [31:0] RAM[0:DEPTH-1];
  integer i;

  initial begin
    for (i = 0; i < DEPTH; i = i + 1)
      RAM[i] = 32'h0000_0000;
  end

  assign rd = RAM[a[ADDR_WIDTH+1:2]];

  always_ff @(posedge clk) begin
    if (we)
      RAM[a[ADDR_WIDTH+1:2]] <= wd;
  end
endmodule
