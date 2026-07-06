// SPDX-License-Identifier: Apache-2.0

`timescale 1ns/1ps

module tb;
  localparam int DATA_WIDTH = @DATA_WIDTH@;
  localparam int PARITY_WIDTH = DATA_WIDTH == 4 ? 4 : 5;
  localparam int CODEWORD_WIDTH = DATA_WIDTH + PARITY_WIDTH;

  logic clk = 1'b0;
  logic rst = 1'b1;
  logic data_valid;
  logic [DATA_WIDTH-1:0] data;
  logic gold_valid, gate_valid;
  logic [DATA_WIDTH-1:0] gold_data, gate_data;
  logic [PARITY_WIDTH-1:0] gold_parity, gate_parity;
  logic [CODEWORD_WIDTH-1:0] gold_codeword, gate_codeword;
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

  br_ecc_secded_encoder #(
    .DataWidth(DATA_WIDTH),
    .RegisterInputs(@REGISTER_INPUTS@),
    .RegisterOutputs(@REGISTER_OUTPUTS@),
    .EnableAssertFinalNotValid(0)
  ) gold_dut (
    .clk, .rst, .data_valid, .data, .enc_valid(gold_valid),
    .enc_data(gold_data), .enc_parity(gold_parity),
    .enc_codeword(gold_codeword));
  @GATE_MODULE@ gate_dut (
    .clk, .rst, .data_valid, .data, .enc_valid(gate_valid),
    .enc_data(gate_data), .enc_parity(gate_parity),
    .enc_codeword(gate_codeword));

  initial begin
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
    if (!$value$plusargs("cycles=%d", cycles)) cycles = 500;
    ignored_random = $urandom(seed);
    for (cycle = -2; cycle < cycles; cycle = cycle + 1) begin
      @(negedge clk);
      rst = cycle < 0;
      random_value = random64();
      data_valid = rst ? 1'b0 : random_value[0];
      data = random_value[DATA_WIDTH:1];
      @(posedge clk);
      #1;
      `CHECK_EQ("enc_valid", gold_valid, gate_valid)
      if (gold_valid) begin
        `CHECK_EQ("enc_data", gold_data, gate_data)
        `CHECK_EQ("enc_parity", gold_parity, gate_parity)
        `CHECK_EQ("enc_codeword", gold_codeword, gate_codeword)
      end
    end
    $display("FUZZ_PASS config=@CONFIG@ seed=%0d cycles=%0d", seed, cycles);
    $finish;
  end
endmodule
