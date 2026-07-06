// SPDX-License-Identifier: Apache-2.0

`timescale 1ns/1ps

module tb;
  localparam int DATA_WIDTH = @DATA_WIDTH@;
  localparam int PARITY_WIDTH = DATA_WIDTH == 4 ? 4 : 5;
  localparam int CODEWORD_WIDTH = DATA_WIDTH + PARITY_WIDTH;

  logic clk = 1'b0;
  logic rst = 1'b1;
  logic rcv_valid;
  logic [DATA_WIDTH-1:0] rcv_data;
  logic [PARITY_WIDTH-1:0] rcv_parity;
  logic gold_valid, gate_valid;
  logic [CODEWORD_WIDTH-1:0] gold_codeword, gate_codeword;
  logic gold_ce, gate_ce, gold_due, gate_due;
  logic [PARITY_WIDTH-1:0] gold_syndrome, gate_syndrome;
  logic [DATA_WIDTH-1:0] gold_data, gate_data;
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

  br_ecc_secded_decoder #(
    .DataWidth(DATA_WIDTH),
    .RegisterInputs(@REGISTER_INPUTS@),
    .RegisterSyndrome(@REGISTER_SYNDROME@),
    .RegisterOutputs(@REGISTER_OUTPUTS@),
    .EnableAssertFinalNotValid(0)
  ) gold_dut (
    .clk, .rst, .rcv_valid, .rcv_data, .rcv_parity,
    .dec_valid(gold_valid), .dec_codeword(gold_codeword),
    .dec_error_ce(gold_ce), .dec_error_due(gold_due),
    .dec_error_syndrome(gold_syndrome), .dec_data(gold_data));
  @GATE_MODULE@ gate_dut (
    .clk, .rst, .rcv_valid, .rcv_data, .rcv_parity,
    .dec_valid(gate_valid), .dec_codeword(gate_codeword),
    .dec_error_ce(gate_ce), .dec_error_due(gate_due),
    .dec_error_syndrome(gate_syndrome), .dec_data(gate_data));

  initial begin
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
    if (!$value$plusargs("cycles=%d", cycles)) cycles = 500;
    ignored_random = $urandom(seed);
    for (cycle = -2; cycle < cycles; cycle = cycle + 1) begin
      @(negedge clk);
      rst = cycle < 0;
      random_value = random64();
      rcv_valid = rst ? 1'b0 : 1'b1;
      if (!rst && DATA_WIDTH == 4 && cycle < 256) begin
        {rcv_parity, rcv_data} = cycle[CODEWORD_WIDTH-1:0];
      end else begin
        {rcv_parity, rcv_data} = random_value[CODEWORD_WIDTH-1:0];
      end
      @(posedge clk);
      #1;
      `CHECK_EQ("dec_valid", gold_valid, gate_valid)
      if (gold_valid) begin
        `CHECK_EQ("dec_codeword", gold_codeword, gate_codeword)
        `CHECK_EQ("dec_error_ce", gold_ce, gate_ce)
        `CHECK_EQ("dec_error_due", gold_due, gate_due)
        `CHECK_EQ("dec_error_syndrome", gold_syndrome, gate_syndrome)
        `CHECK_EQ("dec_data", gold_data, gate_data)
      end
    end
    $display("FUZZ_PASS config=@CONFIG@ seed=%0d cycles=%0d", seed, cycles);
    $finish;
  end
endmodule
