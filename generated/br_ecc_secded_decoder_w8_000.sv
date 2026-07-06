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
  wire xor_401;
  wire xor_402;
  wire xor_403;
  wire xor_404;
  wire xor_405;
  wire nor_409;
  wire nor_412;
  wire nor_413;
  wire nor_416;
  wire nor_417;
  wire h_column_match_squeezed_portion_12_width_1;
  wire and_419;
  wire and_420;
  wire and_421;
  wire and_422;
  wire and_423;
  wire and_424;
  wire and_425;
  wire and_426;
  wire and_427;
  wire and_428;
  wire and_429;
  wire and_430;
  wire syndrome_is_odd;
  wire and_446;
  wire due_even;
  wire due_odd;
  wire due;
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
  wire lit_3_squeezed;
  wire __xlsynth_not_reset;
  wire nor_470;
  wire and_471;
  wire [12:0] corrected;
  wire ce;
  wire [4:0] syndrome5;
  wire [7:0] concat_468;
  wire __xlsynth_assert_0_ce_due_mutually_exclusive_enabled;
  wire __xlsynth_cover_0_correctable_error_enabled;
  wire __xlsynth_cover_1_uncorrectable_error_enabled;
  assign xor_401 = rcv_data[0] ^ rcv_data[3] ^ rcv_data[4] ^ rcv_data[5] ^ rcv_data[7] ^ rcv_parity[2];
  assign xor_402 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[2] ^ rcv_data[6] ^ rcv_data[7] ^ rcv_parity[1];
  assign xor_403 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[2] ^ rcv_data[3] ^ rcv_data[4] ^ rcv_parity[0];
  assign xor_404 = rcv_data[1] ^ rcv_data[4] ^ rcv_data[5] ^ rcv_data[6] ^ rcv_data[7] ^ rcv_parity[3];
  assign xor_405 = rcv_data[2] ^ rcv_data[3] ^ rcv_data[5] ^ rcv_data[6] ^ rcv_parity[4];
  assign nor_409 = ~(xor_403 | xor_402 | xor_401);
  assign nor_412 = ~(xor_403 | xor_402 | ~xor_401);
  assign nor_413 = ~(xor_403 | ~xor_402 | xor_401);
  assign nor_416 = ~(~xor_403 | xor_402 | ~xor_401);
  assign nor_417 = ~(~xor_403 | ~xor_402 | xor_401);
  assign h_column_match_squeezed_portion_12_width_1 = nor_409 & ~xor_404 & xor_405;
  assign and_419 = nor_409 & xor_404 & ~xor_405;
  assign and_420 = nor_412 & ~xor_404 & ~xor_405;
  assign and_421 = nor_413 & ~xor_404 & ~xor_405;
  assign and_422 = ~(~xor_403 | xor_402) & ~xor_401 & ~xor_404 & ~xor_405;
  assign and_423 = ~(xor_403 | ~xor_402) & xor_401 & xor_404 & ~xor_405;
  assign and_424 = nor_413 & xor_404 & xor_405;
  assign and_425 = nor_412 & xor_404 & xor_405;
  assign and_426 = nor_416 & xor_404 & ~xor_405;
  assign and_427 = nor_416 & ~xor_404 & xor_405;
  assign and_428 = nor_417 & ~xor_404 & xor_405;
  assign and_429 = xor_403 & xor_402 & xor_401 & ~xor_404 & ~xor_405;
  assign and_430 = nor_417 & xor_404 & ~xor_405;
  assign syndrome_is_odd = xor_403 ^ xor_402 ^ xor_401 ^ xor_404 ^ xor_405;
  assign and_446 = ~h_column_match_squeezed_portion_12_width_1 & ~and_419 & ~and_420 & ~and_421 & ~and_422 & ~and_423 & ~and_424 & ~and_425 & ~and_426 & ~and_427 & ~and_428 & ~(and_429 | and_430);
  assign due_even = (xor_403 | xor_402 | xor_401 | xor_404 | xor_405) & ~syndrome_is_odd;
  assign due_odd = syndrome_is_odd & and_446;
  assign due = due_even | due_odd;
  assign corrected__12 = rcv_parity[4] ^ h_column_match_squeezed_portion_12_width_1;
  assign corrected__11 = rcv_parity[3] ^ and_419;
  assign corrected__10 = rcv_parity[2] ^ and_420;
  assign corrected__9 = rcv_parity[1] ^ and_421;
  assign corrected__8 = rcv_parity[0] ^ and_422;
  assign corrected__7 = rcv_data[7] ^ and_423;
  assign corrected__6 = rcv_data[6] ^ and_424;
  assign corrected__5 = rcv_data[5] ^ and_425;
  assign corrected__4 = rcv_data[4] ^ and_426;
  assign corrected__3 = rcv_data[3] ^ and_427;
  assign corrected__2 = rcv_data[2] ^ and_428;
  assign corrected__1 = rcv_data[1:0] ^ {and_430, and_429};
  assign lit_3_squeezed = 1'h1;
  assign __xlsynth_not_reset = ~rst;
  assign nor_470 = ~(~rcv_valid | ~syndrome_is_odd | and_446);
  assign and_471 = rcv_valid & due;
  assign corrected = {corrected__12, corrected__11, corrected__10, corrected__9, corrected__8, corrected__7, corrected__6, corrected__5, corrected__4, corrected__3, corrected__2, corrected__1};
  assign ce = ~(~syndrome_is_odd | and_446);
  assign syndrome5 = {xor_403, xor_402, xor_401, xor_404, xor_405};
  assign concat_468 = {corrected__7, corrected__6, corrected__5, corrected__4, corrected__3, corrected__2, corrected__1};
  assign __xlsynth_assert_0_ce_due_mutually_exclusive_enabled = rst | lit_3_squeezed;
  assign __xlsynth_cover_0_correctable_error_enabled = __xlsynth_not_reset & nor_470;
  assign __xlsynth_cover_1_uncorrectable_error_enabled = __xlsynth_not_reset & and_471;
  __xlsynth_cover_0_correctable_error: cover property (@(posedge clk) __xlsynth_cover_0_correctable_error_enabled);
  __xlsynth_cover_1_uncorrectable_error: cover property (@(posedge clk) __xlsynth_cover_1_uncorrectable_error_enabled);
  assign dec_valid = rcv_valid;
  assign dec_codeword = corrected;
  assign dec_error_ce = ce;
  assign dec_error_due = due;
  assign dec_error_syndrome = syndrome5;
  assign dec_data = concat_468;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_ce_due_mutually_exclusive: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_ce_due_mutually_exclusive_enabled))) __xlsynth_assert_0_ce_due_mutually_exclusive_enabled) else $fatal(0, "ce_due_mutually_exclusive");
  `endif  // ASSERT_ON
endmodule
