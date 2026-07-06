// SPDX-License-Identifier: Apache-2.0

#![feature(type_inference_v2)]

import lib.ecc.br_ecc_secded;

pub block br_ecc_secded_encoder<
  DATA_WIDTH: u32 = {u32:4},
  REGISTER_INPUTS: bool = {false},
  REGISTER_OUTPUTS: bool = {false},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input data_valid: bool,
  input data: uN[DATA_WIDTH],
  output enc_valid: bool,
  output enc_data: uN[DATA_WIDTH],
  output enc_parity: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output enc_codeword: uN[br_ecc_secded::get_codeword_width(DATA_WIDTH)],
) {
  if REGISTER_INPUTS {
    reg input_valid_r: bool {
      init_value: false,
      next: data_valid,
    }
    reg input_data_r: uN[DATA_WIDTH] {
      next: data,
    }
    let data_valid_d = input_valid_r;
    let data_d = input_data_r;
  } else {
    let data_valid_d = data_valid;
    let data_d = data;
  }

  let encoded = br_ecc_secded::encode(data_d);
  let encoded_data = encoded.0;
  let encoded_parity = encoded.1;
  let encoded_codeword = encoded.2;

  if REGISTER_OUTPUTS {
    reg output_valid_r: bool {
      init_value: false,
      next: data_valid_d,
    }
    reg output_data_r: uN[DATA_WIDTH] {
      next: encoded_data,
    }
    reg output_parity_r: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)] {
      next: encoded_parity,
    }
    reg output_codeword_r: uN[br_ecc_secded::get_codeword_width(DATA_WIDTH)] {
      next: encoded_codeword,
    }
    assign enc_valid = output_valid_r;
    assign enc_data = output_data_r;
    assign enc_parity = output_parity_r;
    assign enc_codeword = output_codeword_r;
  } else {
    assign enc_valid = data_valid_d;
    assign enc_data = encoded_data;
    assign enc_parity = encoded_parity;
    assign enc_codeword = encoded_codeword;
  }
}
