// SPDX-License-Identifier: Apache-2.0

import std;

fn clog2_value_plus_one<N: u32>(value: uN[N]) -> u32 {
  // Match the RTL's N+1-bit cast before adding one. In particular, this avoids
  // narrowing a legal u64 value such as 2^32 through u32.
  std::clog2((value as uN[N + u32:1]) + uN[N + u32:1]:1) as u32
}

pub block br_counter<
  MAX_VALUE_WIDTH: u32 = {u32:32},
  MAX_CHANGE_WIDTH: u32 = {u32:32},
  MAX_VALUE: uN[MAX_VALUE_WIDTH] = {uN[MAX_VALUE_WIDTH]:1},
  MAX_CHANGE: uN[MAX_CHANGE_WIDTH] = {uN[MAX_CHANGE_WIDTH]:1},
  MAX_INCREMENT: uN[MAX_CHANGE_WIDTH] = {MAX_CHANGE},
  MAX_DECREMENT: uN[MAX_CHANGE_WIDTH] = {MAX_CHANGE},
  ENABLE_WRAP: bool = {true},
  ENABLE_REINIT_AND_CHANGE: bool = {true},
  ENABLE_SATURATE: bool = {false},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input reinit: bool,
  input initial_value: uN[clog2_value_plus_one(MAX_VALUE)],
  input incr_valid: bool,
  input incr: uN[clog2_value_plus_one(MAX_CHANGE)],
  input decr_valid: bool,
  input decr: uN[clog2_value_plus_one(MAX_CHANGE)],
  output value: uN[clog2_value_plus_one(MAX_VALUE)],
  output value_next: uN[clog2_value_plus_one(MAX_VALUE)],
) {
  const_assert!(MAX_VALUE >= uN[MAX_VALUE_WIDTH]:1);
  const_assert!(MAX_CHANGE >= uN[MAX_CHANGE_WIDTH]:1);
  const_assert!(
      (MAX_CHANGE as uN[MAX_VALUE_WIDTH + MAX_CHANGE_WIDTH]) <=
      (MAX_VALUE as uN[MAX_VALUE_WIDTH + MAX_CHANGE_WIDTH]));
  const_assert!(MAX_INCREMENT >= uN[MAX_CHANGE_WIDTH]:1);
  const_assert!(MAX_INCREMENT <= MAX_CHANGE);
  const_assert!(MAX_DECREMENT >= uN[MAX_CHANGE_WIDTH]:1);
  const_assert!(MAX_DECREMENT <= MAX_CHANGE);
  const_assert!(!(ENABLE_WRAP && ENABLE_SATURATE));

  declreg value_r: uN[clog2_value_plus_one(MAX_VALUE)];

  let incr_qual = if incr_valid { incr } else { uN[clog2_value_plus_one(MAX_CHANGE)]:0 };
  let decr_qual = if decr_valid { decr } else { uN[clog2_value_plus_one(MAX_CHANGE)]:0 };
  let base = if reinit && ENABLE_REINIT_AND_CHANGE { initial_value } else { value_r };
  let base_ext = base as uN[clog2_value_plus_one(MAX_VALUE) + u32:1];
  let incr_ext = incr_qual as uN[clog2_value_plus_one(MAX_VALUE) + u32:1];
  let decr_ext = decr_qual as uN[clog2_value_plus_one(MAX_VALUE) + u32:1];
  let temp = base_ext + incr_ext - decr_ext;
  let max_ext = MAX_VALUE as uN[clog2_value_plus_one(MAX_VALUE) + u32:1];
  let max_p1 = max_ext + uN[clog2_value_plus_one(MAX_VALUE) + u32:1]:1;
  let is_max_p1_power_of_two = (max_p1 & (max_p1 - uN[clog2_value_plus_one(MAX_VALUE) + u32:1]:1)) == uN[clog2_value_plus_one(MAX_VALUE) + u32:1]:0;
  let is_net_decr = decr_qual > incr_qual;
  let out_of_bounds = temp > max_ext;
  let would_underflow = out_of_bounds && is_net_decr;
  let would_overflow = out_of_bounds && !is_net_decr;
  let saturated = if would_underflow {
    uN[clog2_value_plus_one(MAX_VALUE)]:0
  } else if would_overflow {
    MAX_VALUE as uN[clog2_value_plus_one(MAX_VALUE)]
  } else {
    temp as uN[clog2_value_plus_one(MAX_VALUE)]
  };
  let wrapped_ext = if would_underflow {
    temp + max_p1
  } else if would_overflow {
    temp - max_p1
  } else {
    temp
  };
  let wrapped = wrapped_ext as uN[clog2_value_plus_one(MAX_VALUE)];
  let changed_value = if ENABLE_SATURATE {
    saturated
  } else if ENABLE_WRAP && !is_max_p1_power_of_two {
    wrapped
  } else {
    temp as uN[clog2_value_plus_one(MAX_VALUE)]
  };
  let next_value = if reinit && !ENABLE_REINIT_AND_CHANGE {
    initial_value
  } else {
    changed_value
  };

  reg value_r {
    init_value: initial_value,
    en: reinit || incr_valid || decr_valid,
    next: next_value,
  }

  assert!(!incr_valid || incr <= (MAX_INCREMENT as uN[clog2_value_plus_one(MAX_CHANGE)]), "increment_in_range");
  assert!(!decr_valid || decr <= (MAX_DECREMENT as uN[clog2_value_plus_one(MAX_CHANGE)]), "decrement_in_range");
  assert!(initial_value <= (MAX_VALUE as uN[clog2_value_plus_one(MAX_VALUE)]), "initial_value_in_range");
  assert!(value_r <= (MAX_VALUE as uN[clog2_value_plus_one(MAX_VALUE)]), "value_in_range");
  assert!(next_value <= (MAX_VALUE as uN[clog2_value_plus_one(MAX_VALUE)]), "value_next_in_range");
  cover!(incr_valid && incr == (MAX_INCREMENT as uN[clog2_value_plus_one(MAX_CHANGE)]), "increment_max");
  cover!(decr_valid && decr == (MAX_DECREMENT as uN[clog2_value_plus_one(MAX_CHANGE)]), "decrement_max");
  cover!(reinit && (incr_valid || decr_valid), "reinit_and_change");

  assign value = value_r;
  assign value_next = next_value;
}
