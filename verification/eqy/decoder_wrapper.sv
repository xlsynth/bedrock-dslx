// SPDX-License-Identifier: Apache-2.0

module lec_top(
  input logic clk,
  input logic rst,
  input logic rcv_valid,
  input logic [@DATA_WIDTH@-1:0] rcv_data,
  input logic [@PARITY_WIDTH@-1:0] rcv_parity,
  output logic dec_valid,
  output logic [@CODEWORD_WIDTH@-1:0] dec_codeword,
  output logic dec_error_ce,
  output logic dec_error_due,
  output logic [@PARITY_WIDTH@-1:0] dec_error_syndrome,
  output logic [@DATA_WIDTH@-1:0] dec_data
);
  logic started = 1'b0;
  logic contract_active = 1'b1;
  logic raw_dec_valid;
  logic [@CODEWORD_WIDTH@-1:0] raw_dec_codeword;
  logic raw_dec_error_ce;
  logic raw_dec_error_due;
  logic [@PARITY_WIDTH@-1:0] raw_dec_error_syndrome;
  logic [@DATA_WIDTH@-1:0] raw_dec_data;
  wire visible = started && contract_active;

  // The first sampled cycle must assert synchronous reset.
  always_ff @(posedge clk) begin
    if (!started) begin
      started <= 1'b1;
      contract_active <= rst;
    end
  end

  @DUT_MODULE@ @DUT_PARAMETERS@ dut (
    .clk, .rst, .rcv_valid, .rcv_data, .rcv_parity,
    .dec_valid(raw_dec_valid), .dec_codeword(raw_dec_codeword),
    .dec_error_ce(raw_dec_error_ce), .dec_error_due(raw_dec_error_due),
    .dec_error_syndrome(raw_dec_error_syndrome), .dec_data(raw_dec_data));

  assign dec_valid = visible ? raw_dec_valid : 1'b0;
  assign dec_codeword = dec_valid ? raw_dec_codeword : '0;
  assign dec_error_ce = dec_valid ? raw_dec_error_ce : 1'b0;
  assign dec_error_due = dec_valid ? raw_dec_error_due : 1'b0;
  assign dec_error_syndrome = dec_valid ? raw_dec_error_syndrome : '0;
  assign dec_data = dec_valid ? raw_dec_data : '0;
endmodule
