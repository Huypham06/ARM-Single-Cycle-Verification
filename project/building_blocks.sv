//==============================================================================
// File: rtl/building_blocks.sv
// Description: Cac khoi co ban (Flip-Flop, Flip-Flop co Enable, MUX 2-1, Adder)
// Reference: Harris & Harris - DDCA ARM Edition (Chapter 5 & 7)
//==============================================================================

module flopr #(
  parameter int WIDTH = 8
) (
  input  logic             clk,
  input  logic             reset,
  input  logic [WIDTH-1:0] d,
  output logic [WIDTH-1:0] q
);
  always_ff @(posedge clk, posedge reset) begin
    if (reset) q <= {WIDTH{1'b0}};
    else       q <= d;
  end
endmodule

module flopenr #(
  parameter int WIDTH = 8
) (
  input  logic             clk,
  input  logic             reset,
  input  logic             en,
  input  logic [WIDTH-1:0] d,
  output logic [WIDTH-1:0] q
);
  always_ff @(posedge clk, posedge reset) begin
    if (reset)   q <= {WIDTH{1'b0}};
    else if (en) q <= d;
  end
endmodule

module mux2 #(
  parameter int WIDTH = 8
) (
  input  logic [WIDTH-1:0] d0,
  input  logic [WIDTH-1:0] d1,
  input  logic             s,
  output logic [WIDTH-1:0] y
);
  assign y = s ? d1 : d0;
endmodule

module adder #(
  parameter int WIDTH = 8
) (
  input  logic [WIDTH-1:0] a,
  input  logic [WIDTH-1:0] b,
  output logic [WIDTH-1:0] y
);
  assign y = a + b;
endmodule
