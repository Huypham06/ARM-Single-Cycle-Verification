`timescale 1ns/1ps

module driver (
  output logic clk,
  output logic reset,
  output logic monitor_en,
  input  logic MemWrite,
  input  logic [31:0] DataAdr
);
  localparam logic [31:0] HALT_ADDR = 32'h0000_00FC;

  // Tao xung clock chu ky 10 ns (100 MHz)
  initial clk = 1'b0;
  always #5 clk = ~clk;

  // Kich hoat va giu reset = 1 trong so chu ky chi dinh
  task automatic apply_reset(input int cycles);
    int i;
    monitor_en = 1'b0;
    reset      = 1'b1;
    for (i = 0; i < cycles; i = i + 1) begin
      @(posedge clk);
      #2;
    end
  endtask

  // Nha reset = 0 va bat Monitor ngay truoc canh xuong dau tien (bat dung PC = 0)
  task automatic release_reset();
    reset      = 1'b0;
    monitor_en = 1'b1;
  endtask

  // Chay tu do den khi CPU ghi vao HALT_ADDR (0xFC) hoac vuot qua max_cycles
  task automatic run_until_halt(input int max_cycles, output bit timed_out, output int ran_cycles);
    timed_out  = 1'b0;
    ran_cycles = 0;
    forever begin
      @(negedge clk);
      #1;
      ran_cycles = ran_cycles + 1;
      if (MemWrite === 1'b1 && DataAdr === HALT_ADDR) begin
        @(posedge clk);
        #2;
        monitor_en = 1'b0;
        break;
      end
      if (ran_cycles >= max_cycles) begin
        timed_out = 1'b1;
        @(posedge clk);
        #2;
        monitor_en = 1'b0;
        break;
      end
    end
  endtask

  // Chay co dinh N chu ky (dung cho bai test reset nong giua chung)
  task automatic run_fixed_cycles(input int n);
    int i;
    for (i = 0; i < n; i = i + 1) begin
      @(posedge clk);
      #2;
    end
    monitor_en = 1'b0;
  endtask

endmodule