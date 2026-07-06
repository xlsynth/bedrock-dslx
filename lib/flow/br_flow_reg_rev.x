// SPDX-License-Identifier: Apache-2.0

// One-entry reverse ready/valid skid register. Storage and handshake behavior
// match bedrock-rtl/flow/rtl/br_flow_reg_rev.sv.

pub block br_flow_reg_rev<WIDTH: u32 = {u32:1}>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  output push_ready: bool,
  input push_valid: bool,
  input push_data: uN[WIDTH],
  input pop_ready: bool,
  output pop_valid: bool,
  output pop_data: uN[WIDTH],
) {
  reg push_ready_r: bool {
    init_value: true,
    next: pop_ready || (push_ready_r && !push_valid),
  }
  reg data_r: uN[WIDTH] {
    en: !pop_ready && push_ready_r && push_valid,
    next: push_data,
  }

  cover!(push_valid && !push_ready_r, "push_backpressure");
  assert!(
    !(push_ready_r && push_valid && pop_ready) ||
      ((if push_ready_r { push_data } else { data_r }) == push_data),
    "cutthrough_zero_delay"
  );

  assign push_ready = push_ready_r;
  assign pop_valid = !push_ready_r || push_valid;
  assign pop_data = if push_ready_r { push_data } else { data_r };
}
