// SPDX-License-Identifier: Apache-2.0

import std;

pub fn clog2(value: u32) -> u32 { std::clog2(value) }

pub fn clamped_clog2(value: u32) -> u32 {
  let width = std::clog2(value);
  if width < u32:1 { u32:1 } else { width }
}

pub fn increment_wrap<N: u32>(value: bits[N], bound: bits[N]) -> bits[N] {
  if value == bound { bits[N]:0 } else { value + bits[N]:1 }
}
