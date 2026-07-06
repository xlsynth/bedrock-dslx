// SPDX-License-Identifier: Apache-2.0

`timescale 1ns/1ps

module tb;
  localparam int VALUE_WIDTH = @VALUE_WIDTH@;
  localparam int CHANGE_WIDTH = @CHANGE_WIDTH@;

  logic clk = 1'b0;
  logic rst = 1'b1;
  logic reinit;
  logic [VALUE_WIDTH-1:0] initial_value;
  logic incr_valid;
  logic [CHANGE_WIDTH-1:0] incr;
  logic decr_valid;
  logic [CHANGE_WIDTH-1:0] decr;
  logic [VALUE_WIDTH-1:0] gold_value, gate_value;
  logic [VALUE_WIDTH-1:0] gold_value_next, gate_value_next;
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

  br_counter #(
    .MaxValueWidth(8), .MaxChangeWidth(8),
    .MaxValue(8'd@MAX_VALUE@), .MaxChange(8'd@MAX_CHANGE@),
    .MaxIncrement(8'd@MAX_INCREMENT@),
    .MaxDecrement(8'd@MAX_DECREMENT@),
    .EnableWrap(@ENABLE_WRAP@),
    .EnableReinitAndChange(@ENABLE_REINIT_AND_CHANGE@),
    .EnableSaturate(@ENABLE_SATURATE@),
    .EnableAssertFinalNotValid(0),
    .EnableAssertFinalInitialValue(0)
  ) gold_dut (
    .clk, .rst, .reinit, .initial_value, .incr_valid, .incr,
    .decr_valid, .decr, .value(gold_value), .value_next(gold_value_next));
  @GATE_MODULE@ gate_dut (
    .clk, .rst, .reinit, .initial_value, .incr_valid, .incr,
    .decr_valid, .decr, .value(gate_value), .value_next(gate_value_next));

  initial begin
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
    if (!$value$plusargs("cycles=%d", cycles)) cycles = 500;
    ignored_random = $urandom(seed);
    for (cycle = -2; cycle < cycles; cycle = cycle + 1) begin
      @(negedge clk);
      rst = cycle < 0;
      random_value = random64();
      initial_value = random_value[15:8] % @INITIAL_VALUE_MODULUS@;
      reinit = rst ? 1'b0 : random_value[0];
      incr_valid = rst ? 1'b0 : random_value[1];
      decr_valid = rst ? 1'b0 : random_value[2];
      incr = random_value[23:16] % @INCREMENT_MODULUS@;
      decr = random_value[31:24] % @DECREMENT_MODULUS@;
      @(posedge clk);
      #1;
      `CHECK_EQ("value", gold_value, gate_value)
      `CHECK_EQ("value_next", gold_value_next, gate_value_next)
    end
    $display("FUZZ_PASS config=@CONFIG@ seed=%0d cycles=%0d", seed, cycles);
    $finish;
  end
endmodule
