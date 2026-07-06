// SPDX-License-Identifier: Apache-2.0

module lec_top(
  input logic clk,
  input logic rst,
  input logic data_valid,
  input logic [@DATA_WIDTH@-1:0] data,
  output logic enc_valid,
  output logic [@DATA_WIDTH@-1:0] enc_data,
  output logic [@PARITY_WIDTH@-1:0] enc_parity,
  output logic [@CODEWORD_WIDTH@-1:0] enc_codeword
);
  logic started = 1'b0;
  logic contract_active = 1'b1;
  logic raw_enc_valid;
  logic [@DATA_WIDTH@-1:0] raw_enc_data;
  logic [@PARITY_WIDTH@-1:0] raw_enc_parity;
  logic [@CODEWORD_WIDTH@-1:0] raw_enc_codeword;
  wire visible = started && contract_active;

  // The first sampled cycle must assert synchronous reset.
  always_ff @(posedge clk) begin
    if (!started) begin
      started <= 1'b1;
      contract_active <= rst;
    end
  end

  @DUT_MODULE@ @DUT_PARAMETERS@ dut (
    .clk, .rst, .data_valid, .data, .enc_valid(raw_enc_valid),
    .enc_data(raw_enc_data), .enc_parity(raw_enc_parity),
    .enc_codeword(raw_enc_codeword));

  assign enc_valid = visible ? raw_enc_valid : 1'b0;
  assign enc_data = enc_valid ? raw_enc_data : '0;
  assign enc_parity = enc_valid ? raw_enc_parity : '0;
  assign enc_codeword = enc_valid ? raw_enc_codeword : '0;
endmodule
