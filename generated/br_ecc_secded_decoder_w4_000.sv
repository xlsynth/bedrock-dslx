module br_ecc_secded_decoder(
  input wire clk,
  input wire rst,
  input wire rcv_valid,
  input wire [3:0] rcv_data,
  input wire [3:0] rcv_parity,
  output wire dec_valid,
  output wire [7:0] dec_codeword,
  output wire dec_error_ce,
  output wire dec_error_due,
  output wire [3:0] dec_error_syndrome,
  output wire [3:0] dec_data
);
  wire xor_394;
  wire xor_395;
  wire nor_400;
  wire xor_401;
  wire xor_402;
  wire nor_403;
  wire [1:0] lit_2_squeezed;
  wire and_409;
  wire [2:0] lit_4_squeezed;
  wire [3:0] concat_418;
  wire [3:0] lit_8_squeezed;
  wire [4:0] lit_16_squeezed;
  wire [5:0] concat_426;
  wire [5:0] lit_32_squeezed;
  wire nor_428;
  wire [6:0] lit_64_squeezed;
  wire syndrome_is_odd;
  wire [7:0] concat_435;
  wire [7:0] cw8;
  wire [7:0] h_column_match__1;
  wire due_even;
  wire [7:0] corrected;
  wire __xlsynth_not_reset;
  wire and_447;
  wire and_448;
  wire [3:0] syndrome4;
  wire __xlsynth_assert_0_ce_due_mutually_exclusive_enabled;
  wire __xlsynth_cover_0_correctable_error_enabled;
  wire __xlsynth_cover_1_uncorrectable_error_enabled;
  assign xor_394 = rcv_data[0] ^ rcv_data[2] ^ rcv_data[3] ^ rcv_parity[1];
  assign xor_395 = rcv_data[1] ^ rcv_data[2] ^ rcv_data[3] ^ rcv_parity[0];
  assign nor_400 = ~(xor_395 | ~xor_394);
  assign xor_401 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[3] ^ rcv_parity[2];
  assign xor_402 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[2] ^ rcv_parity[3];
  assign nor_403 = ~(~xor_395 | xor_394);
  assign lit_2_squeezed = 2'h2;
  assign and_409 = xor_395 & xor_394;
  assign lit_4_squeezed = 3'h4;
  assign concat_418 = {1'h0, and_409 & ~xor_401 & xor_402 ? lit_4_squeezed : {1'h0, nor_403 & xor_401 & xor_402 ? lit_2_squeezed : {1'h0, nor_400 & xor_401 & xor_402}}};
  assign lit_8_squeezed = 4'h8;
  assign lit_16_squeezed = 5'h10;
  assign concat_426 = {1'h0, nor_403 & ~xor_401 & ~xor_402 ? lit_16_squeezed : {1'h0, and_409 & xor_401 & ~xor_402 ? lit_8_squeezed : concat_418}};
  assign lit_32_squeezed = 6'h20;
  assign nor_428 = ~(xor_395 | xor_394);
  assign lit_64_squeezed = 7'h40;
  assign syndrome_is_odd = xor_395 ^ xor_394 ^ xor_401 ^ xor_402;
  assign concat_435 = {1'h0, nor_428 & xor_401 & ~xor_402 ? lit_64_squeezed : {1'h0, nor_400 & ~xor_401 & ~xor_402 ? lit_32_squeezed : concat_426}};
  assign cw8 = {rcv_parity, rcv_data};
  assign h_column_match__1 = nor_428 & ~xor_401 & xor_402 ? 8'h80 : concat_435;
  assign due_even = (xor_395 | xor_394 | xor_401 | xor_402) & ~syndrome_is_odd;
  assign corrected = cw8 ^ h_column_match__1;
  assign __xlsynth_not_reset = ~rst;
  assign and_447 = rcv_valid & syndrome_is_odd;
  assign and_448 = rcv_valid & due_even;
  assign syndrome4 = {xor_395, xor_394, xor_401, xor_402};
  assign __xlsynth_assert_0_ce_due_mutually_exclusive_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_correctable_error_enabled = __xlsynth_not_reset & and_447;
  assign __xlsynth_cover_1_uncorrectable_error_enabled = __xlsynth_not_reset & and_448;
  __xlsynth_cover_0_correctable_error: cover property (@(posedge clk) __xlsynth_cover_0_correctable_error_enabled);
  __xlsynth_cover_1_uncorrectable_error: cover property (@(posedge clk) __xlsynth_cover_1_uncorrectable_error_enabled);
  assign dec_valid = rcv_valid;
  assign dec_codeword = corrected;
  assign dec_error_ce = syndrome_is_odd;
  assign dec_error_due = due_even;
  assign dec_error_syndrome = syndrome4;
  assign dec_data = corrected[3:0];
  `ifdef ASSERT_ON
  __xlsynth_assert_0_ce_due_mutually_exclusive: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_ce_due_mutually_exclusive_enabled))) __xlsynth_assert_0_ce_due_mutually_exclusive_enabled) else $fatal(0, "ce_due_mutually_exclusive");
  `endif  // ASSERT_ON
endmodule
