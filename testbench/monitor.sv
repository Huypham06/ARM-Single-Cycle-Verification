//==============================================================================
// File: tb/monitor.sv
// Description: Lay mau tin hieu to hop tai negedge clk (Pha A) va trang thai
//              thanh ghi/PC sau posedge clk + 1ns (Pha B).
//==============================================================================
`timescale 1ns/1ps

module monitor (
  input logic        clk,
  input logic        reset,
  input logic        monitor_en,
  input logic [31:0] PC,
  input logic [31:0] Instr,
  input logic [31:0] DataAdr,
  input logic [31:0] WriteData,
  input logic [31:0] ReadData,
  input logic [31:0] SrcA,
  input logic [31:0] SrcB,
  input logic        MemWrite,
  input logic        RegWrite,
  input logic        PCSrc,
  input logic        CondEx,
  input logic [1:0]  FlagWrite,
  input logic [3:0]  Flags,
  input var logic [31:0] rf [0:14]
);
  logic [31:0] pc, instr, data_adr, write_data, read_data, src_a, src_b;
  logic        mem_write, reg_write, pcs_src, cond_ex;
  logic [1:0]  flag_write;
  logic [31:0] post_pc;
  logic [3:0]  post_flags;
  logic [31:0] post_rf [0:14];

  event sample_done;
  integer r;

  initial begin
    forever begin
      @(negedge clk);
      #1; // Doi mach to hop on dinh sau canh xuong
      if (reset === 1'b0 && monitor_en === 1'b1) begin
        pc         = PC;
        instr      = Instr;
        data_adr   = DataAdr;
        write_data = WriteData;
        read_data  = ReadData;
        src_a      = SrcA;
        src_b      = SrcB;
        mem_write  = MemWrite;
        reg_write  = RegWrite;
        pcs_src    = PCSrc;
        cond_ex    = CondEx;
        flag_write = FlagWrite;

        // Doi canh len clock de thanh ghi chot du lieu
        @(posedge clk);
        #1;
        post_pc    = PC;
        post_flags = Flags;
        for (r = 0; r < 15; r = r + 1)
          post_rf[r] = rf[r];

        -> sample_done;
      end
    end
  end

endmodule