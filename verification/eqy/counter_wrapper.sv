// SPDX-License-Identifier: Apache-2.0

module lec_top(
  input logic clk,
  input logic rst,
  input logic reinit,
  input logic [@VALUE_WIDTH@-1:0] initial_value,
  input logic incr_valid,
  input logic [@CHANGE_WIDTH@-1:0] incr,
  input logic decr_valid,
  input logic [@CHANGE_WIDTH@-1:0] decr,
  output logic [@VALUE_WIDTH@-1:0] value,
  output logic [@VALUE_WIDTH@-1:0] value_next
);
  logic started = 1'b0;
  logic contract_active = 1'b1;
  logic [@VALUE_WIDTH@-1:0] raw_value;
  logic [@VALUE_WIDTH@-1:0] raw_value_next;
  wire local_legal = initial_value <= @VALUE_WIDTH@'d@MAX_VALUE@;
  wire visible = started && contract_active && local_legal;

  // The proof contract requires reset on the first sampled cycle and a legal
  // initial_value on every observed cycle. A violation permanently disables
  // observation; the DUT input is never sanitized or rewritten.
  always_ff @(posedge clk) begin
    if (!started) begin
      started <= 1'b1;
      contract_active <= rst;
    end else begin
      contract_active <= contract_active && local_legal;
    end
  end

  @DUT_MODULE@ @DUT_PARAMETERS@ dut (
    .clk, .rst, .reinit, .initial_value, .incr_valid, .incr,
    .decr_valid, .decr, .value(raw_value), .value_next(raw_value_next));

  assign value = visible ? raw_value : '0;
  assign value_next = visible ? raw_value_next : '0;
endmodule
