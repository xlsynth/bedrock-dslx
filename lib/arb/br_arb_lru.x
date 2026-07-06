// SPDX-License-Identifier: Apache-2.0

import lib.arb.lru;

pub block br_arb_lru<
  NUM_REQUESTERS: u32 = {u32:1},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input enable_priority_update: bool,
  input request: uN[NUM_REQUESTERS],
  output grant: uN[NUM_REQUESTERS],
) {
  declreg state: bits[NUM_REQUESTERS * NUM_REQUESTERS];

  let can_grant = lru::can_grant<NUM_REQUESTERS>(request, state);
  let grant_c = request & can_grant;

  reg state {
    init_value: lru::initial_state<NUM_REQUESTERS>(request),
    en: enable_priority_update && request != uN[NUM_REQUESTERS]:0,
    next: lru::next_state<NUM_REQUESTERS>(state, grant_c),
  }

  assert!((grant_c & (grant_c - uN[NUM_REQUESTERS]:1)) == uN[NUM_REQUESTERS]:0, "grant_onehot0");
  assert!(request == uN[NUM_REQUESTERS]:0 || grant_c != uN[NUM_REQUESTERS]:0, "always_grant");
  assert!((grant_c & request) == grant_c, "grant_implies_request");
  cover!((request & (request - uN[NUM_REQUESTERS]:1)) != uN[NUM_REQUESTERS]:0, "request_multihot");
  cover!(!enable_priority_update && grant_c != uN[NUM_REQUESTERS]:0, "grant_without_state_update");

  assign grant = grant_c;
}
