// SPDX-License-Identifier: Apache-2.0

#![feature(type_inference_v2)]

import lib.ecc.br_ecc_secded;

pub block br_ecc_secded_decoder<
  DATA_WIDTH: u32 = {u32:4},
  REGISTER_INPUTS: bool = {false},
  REGISTER_SYNDROME: bool = {false},
  REGISTER_OUTPUTS: bool = {false},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input rcv_valid: bool,
  input rcv_data: uN[DATA_WIDTH],
  input rcv_parity: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output dec_valid: bool,
  output dec_codeword:
      uN[DATA_WIDTH + br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output dec_error_ce: bool,
  output dec_error_due: bool,
  output dec_error_syndrome:
      uN[br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output dec_data: uN[DATA_WIDTH],
) {
  if REGISTER_INPUTS {
    reg input_valid_r: bool { init_value: false, next: rcv_valid, }
    reg input_data_r: uN[DATA_WIDTH] { next: rcv_data, }
    reg input_parity_r: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)] {
      next: rcv_parity,
    }
    let valid_d = input_valid_r;
    let data_d = input_data_r;
    let parity_d = input_parity_r;
  } else {
    let valid_d = rcv_valid;
    let data_d = rcv_data;
    let parity_d = rcv_parity;
  }

  let decoded = br_ecc_secded::decode(data_d, parity_d);
  let corrected_codeword = decoded.0;
  let due = decoded.1;
  let ce = decoded.2;
  let syndrome = decoded.3;

  if REGISTER_SYNDROME {
    reg syndrome_valid_r: bool { init_value: false, next: valid_d, }
    reg syndrome_codeword_r: uN[br_ecc_secded::get_codeword_width(DATA_WIDTH)] {
      next: corrected_codeword,
    }
    reg syndrome_ce_r: bool { next: ce, }
    reg syndrome_due_r: bool { next: due, }
    reg syndrome_r: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)] { next: syndrome, }
    let syndrome_valid = syndrome_valid_r;
    let syndrome_codeword = syndrome_codeword_r;
    let syndrome_ce = syndrome_ce_r;
    let syndrome_due = syndrome_due_r;
    let syndrome_value = syndrome_r;
  } else {
    let syndrome_valid = valid_d;
    let syndrome_codeword = corrected_codeword;
    let syndrome_ce = ce;
    let syndrome_due = due;
    let syndrome_value = syndrome;
  }

  let compressed_codeword = br_ecc_secded::compress_codeword<DATA_WIDTH>(syndrome_codeword);

  if REGISTER_OUTPUTS {
    reg output_valid_r: bool { init_value: false, next: syndrome_valid, }
    reg output_codeword_r: uN[DATA_WIDTH + br_ecc_secded::get_parity_width(DATA_WIDTH)] {
      next: compressed_codeword,
    }
    reg output_ce_r: bool { next: syndrome_ce, }
    reg output_due_r: bool { next: syndrome_due, }
    reg output_syndrome_r: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)] {
      next: syndrome_value,
    }
    let final_valid = output_valid_r;
    let final_codeword = output_codeword_r;
    let final_ce = output_ce_r;
    let final_due = output_due_r;
    let final_syndrome = output_syndrome_r;
  } else {
    let final_valid = syndrome_valid;
    let final_codeword = compressed_codeword;
    let final_ce = syndrome_ce;
    let final_due = syndrome_due;
    let final_syndrome = syndrome_value;
  }

  assert!(!final_valid || !(final_ce && final_due), "ce_due_mutually_exclusive");
  cover!(final_valid && final_ce, "correctable_error");
  cover!(final_valid && final_due, "uncorrectable_error");

  assign dec_valid = final_valid;
  assign dec_codeword = final_codeword;
  assign dec_error_ce = final_ce;
  assign dec_error_due = final_due;
  assign dec_error_syndrome = final_syndrome;
  assign dec_data = final_codeword[0 +: uN[DATA_WIDTH]];
}
