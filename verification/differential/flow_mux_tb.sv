// SPDX-License-Identifier: Apache-2.0

`timescale 1ns/1ps

module tb;
  localparam int NUM_FLOWS = @NUM_FLOWS@;
  localparam int WIDTH = @WIDTH@;

  logic clk = 1'b0;
  logic rst = 1'b1;
  logic [NUM_FLOWS-1:0] gold_push_ready, gate_push_ready;
  logic [NUM_FLOWS-1:0] push_valid;
  logic [NUM_FLOWS-1:0][WIDTH-1:0] push_data;
  logic pop_ready;
  logic gold_pop_valid, gate_pop_valid;
  logic [WIDTH-1:0] gold_pop_data, gate_pop_data;
  logic [63:0] random_value;
  integer seed;
  integer cycles;
  integer cycle;
  integer ignored_random;
  integer flow;

  always #5 clk = ~clk;

  function automatic logic [63:0] random64();
    random64 = {$urandom(), $urandom()};
  endfunction

  `define CHECK_EQ(label, gold, gate) \
    if ((gold) !== (gate)) begin \
      $display("FUZZ_MISMATCH config=@CONFIG@ seed=%0d cycle=%0d signal=%s gold=%0h gate=%0h", seed, cycle, label, gold, gate); \
      $fatal(1); \
    end

  br_flow_mux_lru #(
    .NumFlows(NUM_FLOWS), .Width(WIDTH), .EnableAssertFinalNotValid(0)
  ) gold_dut (
    .clk, .rst, .push_ready(gold_push_ready), .push_valid, .push_data,
    .pop_ready, .pop_valid_unstable(gold_pop_valid),
    .pop_data_unstable(gold_pop_data));
  @GATE_MODULE@ gate_dut (
    .clk, .rst, .push_ready(gate_push_ready), .push_valid, .push_data,
    .pop_ready, .pop_valid_unstable(gate_pop_valid),
    .pop_data_unstable(gate_pop_data));

  initial begin
    push_valid = '0;
    push_data = '0;
    pop_ready = 1'b0;
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
    if (!$value$plusargs("cycles=%d", cycles)) cycles = 500;
    ignored_random = $urandom(seed);
    for (cycle = -2; cycle < cycles; cycle = cycle + 1) begin
      @(negedge clk);
      rst = cycle < 0;
      random_value = random64();
      if (rst) begin
        push_valid = '0;
        push_data = '0;
        pop_ready = 1'b0;
      end else begin
        for (flow = 0; flow < NUM_FLOWS; flow = flow + 1) begin
          if (!push_valid[flow] ||
              (gold_push_ready[flow] && gate_push_ready[flow])) begin
            push_valid[flow] = random_value[flow];
            push_data[flow] = random64();
          end
        end
        pop_ready = random_value[32];
      end
      @(posedge clk);
      #1;
      `CHECK_EQ("push_ready", gold_push_ready, gate_push_ready)
      `CHECK_EQ("pop_valid_unstable", gold_pop_valid, gate_pop_valid)
      if (gold_pop_valid)
        `CHECK_EQ("pop_data_unstable", gold_pop_data, gate_pop_data)
    end
    $display("FUZZ_PASS config=@CONFIG@ seed=%0d cycles=%0d", seed, cycles);
    $finish;
  end
endmodule
