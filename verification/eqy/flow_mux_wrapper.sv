// SPDX-License-Identifier: Apache-2.0

module lec_top(
  input logic clk,
  input logic rst,
  output logic [@NUM_FLOWS@-1:0] push_ready,
  input logic [@NUM_FLOWS@-1:0] push_valid,
  input logic [@NUM_FLOWS@-1:0][@WIDTH@-1:0] push_data,
  input logic pop_ready,
  output logic pop_valid_unstable,
  output logic [@WIDTH@-1:0] pop_data_unstable
);
  logic started = 1'b0;
  logic contract_active = 1'b1;
  logic [@NUM_FLOWS@-1:0] raw_push_ready;
  logic raw_pop_valid_unstable;
  logic [@WIDTH@-1:0] raw_pop_data_unstable;
  wire visible = started && contract_active;

  // The first sampled cycle must assert synchronous reset.
  always_ff @(posedge clk) begin
    if (!started) begin
      started <= 1'b1;
      contract_active <= rst;
    end
  end

  @DUT_MODULE@ @DUT_PARAMETERS@ dut (
    .clk, .rst, .push_ready(raw_push_ready), .push_valid, .push_data,
    .pop_ready, .pop_valid_unstable(raw_pop_valid_unstable),
    .pop_data_unstable(raw_pop_data_unstable));

  assign push_ready = visible ? raw_push_ready : '0;
  assign pop_valid_unstable = visible ? raw_pop_valid_unstable : 1'b0;
  assign pop_data_unstable =
      pop_valid_unstable ? raw_pop_data_unstable : '0;
endmodule
