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
  reg input_valid_r;
  reg [7:0] input_data_r;
  reg [4:0] input_parity_r;
  reg syndrome_valid_r;
  reg [12:0] syndrome_codeword_r;
  reg syndrome_ce_r;
  reg syndrome_due_r;
  reg [4:0] syndrome_r;
  reg output_valid_r;
  reg [12:0] output_codeword_r;
  reg output_ce_r;
  reg output_due_r;
  reg [4:0] output_syndrome_r;
  wire xor_414;
  wire xor_415;
  wire xor_416;
  wire xor_417;
  wire xor_418;
  wire nor_422;
  wire nor_425;
  wire nor_426;
  wire nor_429;
  wire nor_430;
  wire h_column_match_squeezed_portion_12_width_1;
  wire and_432;
  wire and_433;
  wire and_434;
  wire and_435;
  wire and_436;
  wire and_437;
  wire and_438;
  wire and_439;
  wire and_440;
  wire and_441;
  wire and_442;
  wire and_443;
  wire syndrome_is_odd;
  wire and_461;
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
  wire nand_483;
  wire __xlsynth_not_reset;
  wire and_484;
  wire and_485;
  wire [12:0] corrected;
  wire ce__1;
  wire due__1;
  wire [4:0] syndrome5;
  wire input_valid_r_reset_mux;
  wire input_valid_r_load_enable;
  wire syndrome_valid_r_reset_mux;
  wire syndrome_valid_r_load_enable;
  wire output_valid_r_reset_mux;
  wire output_valid_r_load_enable;
  wire __xlsynth_assert_0_ce_due_mutually_exclusive_enabled;
  wire __xlsynth_cover_0_correctable_error_enabled;
  wire __xlsynth_cover_1_uncorrectable_error_enabled;
  assign xor_414 = input_data_r[0] ^ input_data_r[3] ^ input_data_r[4] ^ input_data_r[5] ^ input_data_r[7] ^ input_parity_r[2];
  assign xor_415 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[2] ^ input_data_r[6] ^ input_data_r[7] ^ input_parity_r[1];
  assign xor_416 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[2] ^ input_data_r[3] ^ input_data_r[4] ^ input_parity_r[0];
  assign xor_417 = input_data_r[1] ^ input_data_r[4] ^ input_data_r[5] ^ input_data_r[6] ^ input_data_r[7] ^ input_parity_r[3];
  assign xor_418 = input_data_r[2] ^ input_data_r[3] ^ input_data_r[5] ^ input_data_r[6] ^ input_parity_r[4];
  assign nor_422 = ~(xor_416 | xor_415 | xor_414);
  assign nor_425 = ~(xor_416 | xor_415 | ~xor_414);
  assign nor_426 = ~(xor_416 | ~xor_415 | xor_414);
  assign nor_429 = ~(~xor_416 | xor_415 | ~xor_414);
  assign nor_430 = ~(~xor_416 | ~xor_415 | xor_414);
  assign h_column_match_squeezed_portion_12_width_1 = nor_422 & ~xor_417 & xor_418;
  assign and_432 = nor_422 & xor_417 & ~xor_418;
  assign and_433 = nor_425 & ~xor_417 & ~xor_418;
  assign and_434 = nor_426 & ~xor_417 & ~xor_418;
  assign and_435 = ~(~xor_416 | xor_415) & ~xor_414 & ~xor_417 & ~xor_418;
  assign and_436 = ~(xor_416 | ~xor_415) & xor_414 & xor_417 & ~xor_418;
  assign and_437 = nor_426 & xor_417 & xor_418;
  assign and_438 = nor_425 & xor_417 & xor_418;
  assign and_439 = nor_429 & xor_417 & ~xor_418;
  assign and_440 = nor_429 & ~xor_417 & xor_418;
  assign and_441 = nor_430 & ~xor_417 & xor_418;
  assign and_442 = xor_416 & xor_415 & xor_414 & ~xor_417 & ~xor_418;
  assign and_443 = nor_430 & xor_417 & ~xor_418;
  assign syndrome_is_odd = xor_416 ^ xor_415 ^ xor_414 ^ xor_417 ^ xor_418;
  assign and_461 = ~h_column_match_squeezed_portion_12_width_1 & ~and_432 & ~and_433 & ~and_434 & ~and_435 & ~and_436 & ~and_437 & ~and_438 & ~and_439 & ~and_440 & ~and_441 & ~(and_442 | and_443);
  assign corrected__12 = input_parity_r[4] ^ h_column_match_squeezed_portion_12_width_1;
  assign corrected__11 = input_parity_r[3] ^ and_432;
  assign corrected__10 = input_parity_r[2] ^ and_433;
  assign corrected__9 = input_parity_r[1] ^ and_434;
  assign corrected__8 = input_parity_r[0] ^ and_435;
  assign corrected__7 = input_data_r[7] ^ and_436;
  assign corrected__6 = input_data_r[6] ^ and_437;
  assign corrected__5 = input_data_r[5] ^ and_438;
  assign corrected__4 = input_data_r[4] ^ and_439;
  assign corrected__3 = input_data_r[3] ^ and_440;
  assign corrected__2 = input_data_r[2] ^ and_441;
  assign corrected__1 = input_data_r[1:0] ^ {and_443, and_442};
  assign due_even = (xor_416 | xor_415 | xor_414 | xor_417 | xor_418) & ~syndrome_is_odd;
  assign due_odd = syndrome_is_odd & and_461;
  assign lit_2_squeezed = 1'h0;
  assign lit_3_squeezed = 1'h1;
  assign nand_483 = ~(output_valid_r & output_ce_r & output_due_r);
  assign __xlsynth_not_reset = ~rst;
  assign and_484 = output_valid_r & output_ce_r;
  assign and_485 = output_valid_r & output_due_r;
  assign corrected = {corrected__12, corrected__11, corrected__10, corrected__9, corrected__8, corrected__7, corrected__6, corrected__5, corrected__4, corrected__3, corrected__2, corrected__1};
  assign ce__1 = ~(~syndrome_is_odd | and_461);
  assign due__1 = due_even | due_odd;
  assign syndrome5 = {xor_416, xor_415, xor_414, xor_417, xor_418};
  assign input_valid_r_reset_mux = rst ? lit_2_squeezed : rcv_valid;
  assign input_valid_r_load_enable = rst | lit_3_squeezed;
  assign syndrome_valid_r_reset_mux = rst ? lit_2_squeezed : input_valid_r;
  assign syndrome_valid_r_load_enable = rst | lit_3_squeezed;
  assign output_valid_r_reset_mux = rst ? lit_2_squeezed : syndrome_valid_r;
  assign output_valid_r_load_enable = rst | lit_3_squeezed;
  assign __xlsynth_assert_0_ce_due_mutually_exclusive_enabled = rst | nand_483;
  assign __xlsynth_cover_0_correctable_error_enabled = __xlsynth_not_reset & and_484;
  assign __xlsynth_cover_1_uncorrectable_error_enabled = __xlsynth_not_reset & and_485;
  always_ff @ (posedge clk) begin
    input_valid_r <= input_valid_r_load_enable ? input_valid_r_reset_mux : input_valid_r;
    input_data_r <= lit_3_squeezed ? rcv_data : input_data_r;
    input_parity_r <= lit_3_squeezed ? rcv_parity : input_parity_r;
    syndrome_valid_r <= syndrome_valid_r_load_enable ? syndrome_valid_r_reset_mux : syndrome_valid_r;
    syndrome_codeword_r <= lit_3_squeezed ? corrected : syndrome_codeword_r;
    syndrome_ce_r <= lit_3_squeezed ? ce__1 : syndrome_ce_r;
    syndrome_due_r <= lit_3_squeezed ? due__1 : syndrome_due_r;
    syndrome_r <= lit_3_squeezed ? syndrome5 : syndrome_r;
    output_valid_r <= output_valid_r_load_enable ? output_valid_r_reset_mux : output_valid_r;
    output_codeword_r <= lit_3_squeezed ? syndrome_codeword_r : output_codeword_r;
    output_ce_r <= lit_3_squeezed ? syndrome_ce_r : output_ce_r;
    output_due_r <= lit_3_squeezed ? syndrome_due_r : output_due_r;
    output_syndrome_r <= lit_3_squeezed ? syndrome_r : output_syndrome_r;
  end
  __xlsynth_cover_0_correctable_error: cover property (@(posedge clk) __xlsynth_cover_0_correctable_error_enabled);
  __xlsynth_cover_1_uncorrectable_error: cover property (@(posedge clk) __xlsynth_cover_1_uncorrectable_error_enabled);
  assign dec_valid = output_valid_r;
  assign dec_codeword = output_codeword_r;
  assign dec_error_ce = output_ce_r;
  assign dec_error_due = output_due_r;
  assign dec_error_syndrome = output_syndrome_r;
  assign dec_data = output_codeword_r[7:0];
  `ifdef ASSERT_ON
  __xlsynth_assert_0_ce_due_mutually_exclusive: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_ce_due_mutually_exclusive_enabled))) __xlsynth_assert_0_ce_due_mutually_exclusive_enabled) else $fatal(0, "ce_due_mutually_exclusive");
  `endif  // ASSERT_ON
endmodule
