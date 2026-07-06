// SPDX-License-Identifier: Apache-2.0

import lib.arb.lru;

fn mux_onehot<N: u32, W: u32>(select: bits[N], data: bits[W][N]) -> bits[W] {
  for (i, result): (u32, bits[W]) in u32:0..N {
    if select[i +: u1] { result | data[i] } else { result }
  }(bits[W]:0)
}

pub block br_flow_mux_lru<
  NUM_FLOWS: u32 = {u32:1},
  WIDTH: u32 = {u32:1},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  output push_ready: uN[NUM_FLOWS],
  input push_valid: uN[NUM_FLOWS],
  input push_data: uN[WIDTH][NUM_FLOWS],
  input pop_ready: bool,
  output pop_valid_unstable: bool,
  output pop_data_unstable: uN[WIDTH],
) {
  declreg state: bits[NUM_FLOWS * NUM_FLOWS];

  let can_grant = lru::can_grant<NUM_FLOWS>(push_valid, state);
  let grant = push_valid & can_grant;
  let push_ready_c = if pop_ready { can_grant } else { uN[NUM_FLOWS]:0 };
  let pop_valid_c = push_valid != uN[NUM_FLOWS]:0;
  let pop_data_c = mux_onehot(grant, push_data);

  reg state {
    init_value: lru::initial_state<NUM_FLOWS>(push_valid),
    en: pop_ready && push_valid != uN[NUM_FLOWS]:0,
    next: lru::next_state<NUM_FLOWS>(state, grant),
  }

  assert!((grant & (grant - uN[NUM_FLOWS]:1)) == uN[NUM_FLOWS]:0, "grant_onehot0");
  assert!(push_valid == uN[NUM_FLOWS]:0 || grant != uN[NUM_FLOWS]:0, "request_implies_grant");
  assert!(push_ready_c == (if pop_ready { can_grant } else { uN[NUM_FLOWS]:0 }), "ready_requires_pop_ready");
  cover!(pop_valid_c && !pop_ready, "pop_backpressure");

  assign push_ready = push_ready_c;
  assign pop_valid_unstable = pop_valid_c;
  assign pop_data_unstable = pop_data_c;
}
