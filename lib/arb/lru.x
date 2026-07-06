// SPDX-License-Identifier: Apache-2.0

pub fn initial_state<N: u32>(_request: bits[N]) -> bits[N * N] {
  for (i, state): (u32, bits[N * N]) in u32:0..N {
    for (j, state): (u32, bits[N * N]) in u32:0..N {
      if i < j { state | (bits[N * N]:1 << (i * N + j)) } else { state }
    }(state)
  }(bits[N * N]:0)
}

fn priority<N: u32>(state: bits[N * N], i: u32, j: u32) -> bool {
  if i < j {
    state[i * N + j +: u1]
  } else if i > j {
    !state[j * N + i +: u1]
  } else {
    false
  }
}

pub fn can_grant<N: u32>(request: bits[N], state: bits[N * N]) -> bits[N] {
  for (i, result): (u32, bits[N]) in u32:0..N {
    let can_i = for (j, can_i): (u32, bool) in u32:0..N {
      if i != j {
        can_i && (!request[j +: u1] || priority(state, i, j))
      } else {
        can_i
      }
    }(true);
    if can_i { result | (bits[N]:1 << i) } else { result }
  }(bits[N]:0)
}

pub fn next_state<N: u32>(state: bits[N * N], grant: bits[N]) -> bits[N * N] {
  for (i, next_state): (u32, bits[N * N]) in u32:0..N {
    for (j, next_state): (u32, bits[N * N]) in u32:0..N {
      if i < j {
        bit_slice_update(next_state, i * N + j, if grant[i +: u1] { false } else if grant[j +: u1] { true } else { state[i * N + j +: u1] })
      } else {
        next_state
      }
    }(next_state)
  }(bits[N * N]:0)
}
