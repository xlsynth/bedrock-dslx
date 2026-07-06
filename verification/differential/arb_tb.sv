// SPDX-License-Identifier: Apache-2.0

`timescale 1ns/1ps

module tb;
  localparam int N = @NUM_REQUESTERS@;

  logic clk = 1'b0;
  logic rst = 1'b1;
  logic enable_priority_update;
  logic [N-1:0] request;
  logic [N-1:0] gold_grant;
  logic [N-1:0] gate_grant;
  logic [63:0] random_value;
  integer seed;
  integer cycles;
  integer cycle;
  integer ignored_random;

  always #5 clk = ~clk;

  function automatic logic [63:0] random64();
    random64 = {$urandom(), $urandom()};
  endfunction

  `define CHECK_EQ(label, gold, gate) \
    if ((gold) !== (gate)) begin \
      $display("FUZZ_MISMATCH config=@CONFIG@ seed=%0d cycle=%0d signal=%s gold=%0h gate=%0h", seed, cycle, label, gold, gate); \
      $fatal(1); \
    end

  br_arb_lru #(.NumRequesters(N)) gold_dut (
    .clk, .rst, .enable_priority_update, .request, .grant(gold_grant));
  @GATE_MODULE@ gate_dut (
    .clk, .rst, .enable_priority_update, .request, .grant(gate_grant));

  initial begin
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
    if (!$value$plusargs("cycles=%d", cycles)) cycles = 500;
    ignored_random = $urandom(seed);
    for (cycle = -2; cycle < cycles; cycle = cycle + 1) begin
      @(negedge clk);
      rst = cycle < 0;
      random_value = random64();
      enable_priority_update = rst ? 1'b0 : random_value[0];
      request = rst ? '0 : random_value[N:1];
      @(posedge clk);
      #1;
      `CHECK_EQ("grant", gold_grant, gate_grant)
    end
    $display("FUZZ_PASS config=@CONFIG@ seed=%0d cycles=%0d", seed, cycles);
    $finish;
  end
endmodule
