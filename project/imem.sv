//==============================================================================
// File: rtl/imem.sv
// Description: Bo nho lenh (Instruction Memory) - Word-aligned, doc to hop.
//              Ho tro nap file hex qua tham so MEM_FILE hoac nap truc tiep tu
//              Driver trong giai doan Testbench.
//==============================================================================

module imem #(
  parameter int    DEPTH    = 256,
  parameter string MEM_FILE = ""
) (
  input  logic [31:0] a,
  output logic [31:0] rd
);
  localparam int ADDR_WIDTH = $clog2(DEPTH);

  logic [31:0] RAM[0:DEPTH-1];
  integer i;

  initial begin
    for (i = 0; i < DEPTH; i = i + 1)
      RAM[i] = 32'h0000_0000;
    if (MEM_FILE != "")
      $readmemh(MEM_FILE, RAM);
  end

  // Dia chi word-aligned (bo 2 bit thap a[1:0])
  assign rd = RAM[a[ADDR_WIDTH+1:2]];
endmodule
