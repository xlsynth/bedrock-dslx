module br_ecc_secded_decoder(
  input wire clk,
  input wire rst,
  input wire rcv_valid,
  input wire [7:0] rcv_data,
  input wire [4:0] rcv_parity,
  output wire dec_valid,
  output wire [12:0] dec_codeword,
  output wire dec_error_ce,
  output wire dec_error_due,
  output wire [4:0] dec_error_syndrome,
  output wire [7:0] dec_data
);
  reg syndrome_valid_r;
  reg [12:0] syndrome_codeword_r;
  reg syndrome_ce_r;
  reg syndrome_due_r;
  reg [4:0] syndrome_r;
  wire xor_406;
  wire xor_407;
  wire xor_408;
  wire xor_409;
  wire xor_410;
  wire nor_414;
  wire nor_417;
  wire nor_418;
  wire nor_421;
  wire nor_422;
  wire h_column_match_squeezed_portion_12_width_1;
  wire and_424;
  wire and_425;
  wire and_426;
  wire and_427;
  wire and_428;
  wire and_429;
  wire and_430;
  wire and_431;
  wire and_432;
  wire and_433;
  wire and_434;
  wire and_435;
  wire syndrome_is_odd;
  wire and_453;
  wire corrected__12;
  wire corrected__11;
  wire corrected__10;
  wire corrected__9;
  wire corrected__8;
  wire corrected__7;
  wire corrected__6;
  wire corrected__5;
  wire corrected__4;
  wire corrected__3;
  wire corrected__2;
  wire [1:0] corrected__1;
  wire due_even;
  wire due_odd;
  wire lit_2_squeezed;
  wire lit_3_squeezed;
  wire nand_475;
  wire __xlsynth_not_reset;
  wire and_476;
  wire and_477;
  wire [12:0] corrected;
  wire ce__1;
  wire due__1;
  wire [4:0] syndrome5;
  wire syndrome_valid_r_reset_mux;
  wire syndrome_valid_r_load_enable;
  wire __xlsynth_assert_0_ce_due_mutually_exclusive_enabled;
  wire __xlsynth_cover_0_correctable_error_enabled;
  wire __xlsynth_cover_1_uncorrectable_error_enabled;
  assign xor_406 = rcv_data[0] ^ rcv_data[3] ^ rcv_data[4] ^ rcv_data[5] ^ rcv_data[7] ^ rcv_parity[2];
  assign xor_407 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[2] ^ rcv_data[6] ^ rcv_data[7] ^ rcv_parity[1];
  assign xor_408 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[2] ^ rcv_data[3] ^ rcv_data[4] ^ rcv_parity[0];
  assign xor_409 = rcv_data[1] ^ rcv_data[4] ^ rcv_data[5] ^ rcv_data[6] ^ rcv_data[7] ^ rcv_parity[3];
  assign xor_410 = rcv_data[2] ^ rcv_data[3] ^ rcv_data[5] ^ rcv_data[6] ^ rcv_parity[4];
  assign nor_414 = ~(xor_408 | xor_407 | xor_406);
  assign nor_417 = ~(xor_408 | xor_407 | ~xor_406);
  assign nor_418 = ~(xor_408 | ~xor_407 | xor_406);
  assign nor_421 = ~(~xor_408 | xor_407 | ~xor_406);
  assign nor_422 = ~(~xor_408 | ~xor_407 | xor_406);
  assign h_column_match_squeezed_portion_12_width_1 = nor_414 & ~xor_409 & xor_410;
  assign and_424 = nor_414 & xor_409 & ~xor_410;
  assign and_425 = nor_417 & ~xor_409 & ~xor_410;
  assign and_426 = nor_418 & ~xor_409 & ~xor_410;
  assign and_427 = ~(~xor_408 | xor_407) & ~xor_406 & ~xor_409 & ~xor_410;
  assign and_428 = ~(xor_408 | ~xor_407) & xor_406 & xor_409 & ~xor_410;
  assign and_429 = nor_418 & xor_409 & xor_410;
  assign and_430 = nor_417 & xor_409 & xor_410;
  assign and_431 = nor_421 & xor_409 & ~xor_410;
  assign and_432 = nor_421 & ~xor_409 & xor_410;
  assign and_433 = nor_422 & ~xor_409 & xor_410;
  assign and_434 = xor_408 & xor_407 & xor_406 & ~xor_409 & ~xor_410;
  assign and_435 = nor_422 & xor_409 & ~xor_410;
  assign syndrome_is_odd = xor_408 ^ xor_407 ^ xor_406 ^ xor_409 ^ xor_410;
  assign and_453 = ~h_column_match_squeezed_portion_12_width_1 & ~and_424 & ~and_425 & ~and_426 & ~and_427 & ~and_428 & ~and_429 & ~and_430 & ~and_431 & ~and_432 & ~and_433 & ~(and_434 | and_435);
  assign corrected__12 = rcv_parity[4] ^ h_column_match_squeezed_portion_12_width_1;
  assign corrected__11 = rcv_parity[3] ^ and_424;
  assign corrected__10 = rcv_parity[2] ^ and_425;
  assign corrected__9 = rcv_parity[1] ^ and_426;
  assign corrected__8 = rcv_parity[0] ^ and_427;
  assign corrected__7 = rcv_data[7] ^ and_428;
  assign corrected__6 = rcv_data[6] ^ and_429;
  assign corrected__5 = rcv_data[5] ^ and_430;
  assign corrected__4 = rcv_data[4] ^ and_431;
  assign corrected__3 = rcv_data[3] ^ and_432;
  assign corrected__2 = rcv_data[2] ^ and_433;
  assign corrected__1 = rcv_data[1:0] ^ {and_435, and_434};
  assign due_even = (xor_408 | xor_407 | xor_406 | xor_409 | xor_410) & ~syndrome_is_odd;
  assign due_odd = syndrome_is_odd & and_453;
  assign lit_2_squeezed = 1'h0;
  assign lit_3_squeezed = 1'h1;
  assign nand_475 = ~(syndrome_valid_r & syndrome_ce_r & syndrome_due_r);
  assign __xlsynth_not_reset = ~rst;
  assign and_476 = syndrome_valid_r & syndrome_ce_r;
  assign and_477 = syndrome_valid_r & syndrome_due_r;
  assign corrected = {corrected__12, corrected__11, corrected__10, corrected__9, corrected__8, corrected__7, corrected__6, corrected__5, corrected__4, corrected__3, corrected__2, corrected__1};
  assign ce__1 = ~(~syndrome_is_odd | and_453);
  assign due__1 = due_even | due_odd;
  assign syndrome5 = {xor_408, xor_407, xor_406, xor_409, xor_410};
  assign syndrome_valid_r_reset_mux = rst ? lit_2_squeezed : rcv_valid;
  assign syndrome_valid_r_load_enable = rst | lit_3_squeezed;
  assign __xlsynth_assert_0_ce_due_mutually_exclusive_enabled = rst | nand_475;
  assign __xlsynth_cover_0_correctable_error_enabled = __xlsynth_not_reset & and_476;
  assign __xlsynth_cover_1_uncorrectable_error_enabled = __xlsynth_not_reset & and_477;
  always_ff @ (posedge clk) begin
    syndrome_valid_r <= syndrome_valid_r_load_enable ? syndrome_valid_r_reset_mux : syndrome_valid_r;
    syndrome_codeword_r <= lit_3_squeezed ? corrected : syndrome_codeword_r;
    syndrome_ce_r <= lit_3_squeezed ? ce__1 : syndrome_ce_r;
    syndrome_due_r <= lit_3_squeezed ? due__1 : syndrome_due_r;
    syndrome_r <= lit_3_squeezed ? syndrome5 : syndrome_r;
  end
  __xlsynth_cover_0_correctable_error: cover property (@(posedge clk) __xlsynth_cover_0_correctable_error_enabled);
  __xlsynth_cover_1_uncorrectable_error: cover property (@(posedge clk) __xlsynth_cover_1_uncorrectable_error_enabled);
  assign dec_valid = syndrome_valid_r;
  assign dec_codeword = syndrome_codeword_r;
  assign dec_error_ce = syndrome_ce_r;
  assign dec_error_due = syndrome_due_r;
  assign dec_error_syndrome = syndrome_r;
  assign dec_data = syndrome_codeword_r[7:0];
  `ifdef ASSERT_ON
  __xlsynth_assert_0_ce_due_mutually_exclusive: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_ce_due_mutually_exclusive_enabled))) __xlsynth_assert_0_ce_due_mutually_exclusive_enabled) else $fatal(0, "ce_due_mutually_exclusive");
  `endif  // ASSERT_ON
endmodule
