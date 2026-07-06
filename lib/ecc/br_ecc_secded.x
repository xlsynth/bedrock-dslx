// SPDX-License-Identifier: Apache-2.0

#![feature(type_inference_v2)]

import std;
import lib.ecc.secded_encoder;

pub fn get_parity_width(data_width: u32) -> u32 {
  if data_width == u32:4 {
    u32:4
  } else if data_width <= u32:11 {
    u32:5
  } else if data_width <= u32:26 {
    u32:6
  } else if data_width <= u32:57 {
    u32:7
  } else if data_width <= u32:120 {
    u32:8
  } else if data_width <= u32:247 {
    u32:9
  } else if data_width <= u32:502 {
    u32:10
  } else if data_width <= u32:1013 {
    u32:11
  } else if data_width <= u32:1024 {
    u32:12
  } else {
    u32:0
  }
}

pub fn get_message_width(data_width: u32) -> u32 {
  let parity_width = get_parity_width(data_width);
  let rounded = std::upow(u32:2, std::clog2(data_width));
  let max_message = std::upow(u32:2, parity_width - u32:1) - parity_width;
  std::min(rounded, max_message)
}

pub fn get_codeword_width(data_width: u32) -> u32 {
  get_message_width(data_width) + get_parity_width(data_width)
}

pub fn encode<DATA_WIDTH: u32>(data: bits[DATA_WIDTH]) -> (
  bits[DATA_WIDTH],
  bits[get_parity_width(DATA_WIDTH)],
  bits[get_codeword_width(DATA_WIDTH)],
) {
  secded_encoder::secded_encoder<
    DATA_WIDTH,
    {get_parity_width(DATA_WIDTH)},
    {get_codeword_width(DATA_WIDTH)},
  >(data)
}

fn small_h_column(data_width: u32, index: u32) -> u5 {
  if data_width == u32:4 {
    match index {
      u32:0 => u5:0b00111,
      u32:1 => u5:0b01011,
      u32:2 => u5:0b01101,
      u32:3 => u5:0b01110,
      u32:4 => u5:0b01000,
      u32:5 => u5:0b00100,
      u32:6 => u5:0b00010,
      u32:7 => u5:0b00001,
      _ => u5:0,
    }
  } else {
    match index {
      u32:0 => u5:0b11100,
      u32:1 => u5:0b11010,
      u32:2 => u5:0b11001,
      u32:3 => u5:0b10101,
      u32:4 => u5:0b10110,
      u32:5 => u5:0b00111,
      u32:6 => u5:0b01011,
      u32:7 => u5:0b01110,
      u32:8 => u5:0b10000,
      u32:9 => u5:0b01000,
      u32:10 => u5:0b00100,
      u32:11 => u5:0b00010,
      u32:12 => u5:0b00001,
      _ => u5:0,
    }
  }
}

pub fn decode<DATA_WIDTH: u32>(
  data: bits[DATA_WIDTH],
  parity: bits[get_parity_width(DATA_WIDTH)],
) -> (
  bits[get_codeword_width(DATA_WIDTH)],
  bool,
  bool,
  bits[get_parity_width(DATA_WIDTH)],
  bits[DATA_WIDTH],
) {
  const_assert!(DATA_WIDTH == u32:4 || DATA_WIDTH == u32:8);
  // The MVP demonstration specializes the two configurations used by its
  // exhaustive/random SECDED proof matrix. The public width calculations
  // remain shared with the complete encoder.
  let cw8 = (parity as u4) ++ (data as u4);
  let syndrome4 =
    (cw8[1+:u1] ^ cw8[2+:u1] ^ cw8[3+:u1] ^ cw8[4+:u1]) ++
    (cw8[0+:u1] ^ cw8[2+:u1] ^ cw8[3+:u1] ^ cw8[5+:u1]) ++
    (cw8[0+:u1] ^ cw8[1+:u1] ^ cw8[3+:u1] ^ cw8[6+:u1]) ++
    (cw8[0+:u1] ^ cw8[1+:u1] ^ cw8[2+:u1] ^ cw8[7+:u1]);
  let cw13 = (parity as u5) ++ (data as u8);
  let syndrome5 =
    (cw13[0+:u1] ^ cw13[1+:u1] ^ cw13[2+:u1] ^ cw13[3+:u1] ^ cw13[4+:u1] ^ cw13[8+:u1]) ++
    (cw13[0+:u1] ^ cw13[1+:u1] ^ cw13[2+:u1] ^ cw13[6+:u1] ^ cw13[7+:u1] ^ cw13[9+:u1]) ++
    (cw13[0+:u1] ^ cw13[3+:u1] ^ cw13[4+:u1] ^ cw13[5+:u1] ^ cw13[7+:u1] ^ cw13[10+:u1]) ++
    (cw13[1+:u1] ^ cw13[4+:u1] ^ cw13[5+:u1] ^ cw13[6+:u1] ^ cw13[7+:u1] ^ cw13[11+:u1]) ++
    (cw13[2+:u1] ^ cw13[3+:u1] ^ cw13[5+:u1] ^ cw13[6+:u1] ^ cw13[12+:u1]);
  let cw = if DATA_WIDTH == u32:4 { cw8 as u13 } else { cw13 };
  let syndrome = if DATA_WIDTH == u32:4 { syndrome4 as u5 } else { syndrome5 };
  let h_column_match = for (i, result): (u32, u13) in u32:0..u32:13 {
    if i < get_codeword_width(DATA_WIDTH) && syndrome == small_h_column(DATA_WIDTH, i) {
      result | (u13:1 << i)
    } else {
      result
    }
  }(u13:0);
  let syndrome_n = syndrome as bits[get_parity_width(DATA_WIDTH)];
  let syndrome_is_zero = syndrome_n == bits[get_parity_width(DATA_WIDTH)]:0;
  let syndrome_is_odd = xor_reduce(syndrome_n);
  let due_even = !syndrome_is_zero && !syndrome_is_odd;
  let due_odd = syndrome_is_odd && h_column_match == u13:0;
  let due = due_even || due_odd;
  let ce = syndrome_is_odd && h_column_match != u13:0;
  let corrected = (cw ^ h_column_match) as bits[get_codeword_width(DATA_WIDTH)];
  (corrected, due, ce, syndrome_n, corrected[0 +: uN[DATA_WIDTH]])
}

pub fn compress_codeword<DATA_WIDTH: u32>(
  codeword: bits[get_codeword_width(DATA_WIDTH)],
) -> bits[DATA_WIDTH + get_parity_width(DATA_WIDTH)] {
  codeword[get_message_width(DATA_WIDTH) +: uN[get_parity_width(DATA_WIDTH)]]
    ++ codeword[0 +: uN[DATA_WIDTH]]
}
