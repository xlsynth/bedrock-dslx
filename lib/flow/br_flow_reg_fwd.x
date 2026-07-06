// SPDX-License-Identifier: Apache-2.0

// One-entry forward ready/valid register. Storage and handshake behavior match
// bedrock-rtl/flow/rtl/br_flow_reg_fwd.sv; temporal/final/X checks are tracked
// in docs/block_language_porting_notes.md.

pub block br_flow_reg_fwd<WIDTH: u32 = {u32:1}>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  output push_ready: bool,
  input push_valid: bool,
  input push_data: uN[WIDTH],
  input pop_ready: bool,
  output pop_valid: bool,
  output pop_data: uN[WIDTH],
) {
  reg pop_valid_r: bool {
    init_value: false,
    next: push_valid || !(pop_ready || !pop_valid_r),
  }
  reg pop_data_r: uN[WIDTH] {
    en: (pop_ready || !pop_valid_r) && push_valid,
    next: push_data,
  }

  cover!(push_valid && !(pop_ready || !pop_valid_r), "push_backpressure");
  cover!(pop_valid_r && !pop_ready, "pop_backpressure");
  assert!(!pop_ready || (pop_ready || !pop_valid_r), "backpressure_zero_delay");

  assign push_ready = pop_ready || !pop_valid_r;
  assign pop_valid = pop_valid_r;
  assign pop_data = pop_data_r;
}
