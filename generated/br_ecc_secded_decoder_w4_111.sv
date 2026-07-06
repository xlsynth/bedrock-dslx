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
  reg input_valid_r;
  reg [3:0] input_data_r;
  reg [3:0] input_parity_r;
  reg syndrome_valid_r;
  reg [7:0] syndrome_codeword_r;
  reg syndrome_ce_r;
  reg syndrome_due_r;
  reg [3:0] syndrome_r;
  reg output_valid_r;
  reg [7:0] output_codeword_r;
  reg output_ce_r;
  reg output_due_r;
  reg [3:0] output_syndrome_r;
  wire xor_407;
  wire xor_408;
  wire nor_413;
  wire xor_414;
  wire xor_415;
  wire nor_416;
  wire [1:0] lit_2_squeezed;
  wire and_422;
  wire [2:0] lit_4_squeezed;
  wire [3:0] concat_431;
  wire [3:0] lit_8_squeezed;
  wire [4:0] lit_16_squeezed;
  wire [5:0] concat_439;
  wire [5:0] lit_32_squeezed;
  wire nor_441;
  wire [6:0] lit_64_squeezed;
  wire [7:0] concat_448;
  wire syndrome_is_odd;
  wire [7:0] cw8;
  wire [7:0] h_column_match__1;
  wire literal_459;
  wire nand_460;
  wire __xlsynth_not_reset;
  wire and_461;
  wire and_462;
  wire [7:0] corrected;
  wire due_even;
  wire [3:0] syndrome4;
  wire input_valid_r_reset_mux;
  wire input_valid_r_load_enable;
  wire syndrome_valid_r_reset_mux;
  wire syndrome_valid_r_load_enable;
  wire output_valid_r_reset_mux;
  wire output_valid_r_load_enable;
  wire __xlsynth_assert_0_ce_due_mutually_exclusive_enabled;
  wire __xlsynth_cover_0_correctable_error_enabled;
  wire __xlsynth_cover_1_uncorrectable_error_enabled;
  assign xor_407 = input_data_r[0] ^ input_data_r[2] ^ input_data_r[3] ^ input_parity_r[1];
  assign xor_408 = input_data_r[1] ^ input_data_r[2] ^ input_data_r[3] ^ input_parity_r[0];
  assign nor_413 = ~(xor_408 | ~xor_407);
  assign xor_414 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[3] ^ input_parity_r[2];
  assign xor_415 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[2] ^ input_parity_r[3];
  assign nor_416 = ~(~xor_408 | xor_407);
  assign lit_2_squeezed = 2'h2;
  assign and_422 = xor_408 & xor_407;
  assign lit_4_squeezed = 3'h4;
  assign concat_431 = {1'h0, and_422 & ~xor_414 & xor_415 ? lit_4_squeezed : {1'h0, nor_416 & xor_414 & xor_415 ? lit_2_squeezed : {1'h0, nor_413 & xor_414 & xor_415}}};
  assign lit_8_squeezed = 4'h8;
  assign lit_16_squeezed = 5'h10;
  assign concat_439 = {1'h0, nor_416 & ~xor_414 & ~xor_415 ? lit_16_squeezed : {1'h0, and_422 & xor_414 & ~xor_415 ? lit_8_squeezed : concat_431}};
  assign lit_32_squeezed = 6'h20;
  assign nor_441 = ~(xor_408 | xor_407);
  assign lit_64_squeezed = 7'h40;
  assign concat_448 = {1'h0, nor_441 & xor_414 & ~xor_415 ? lit_64_squeezed : {1'h0, nor_413 & ~xor_414 & ~xor_415 ? lit_32_squeezed : concat_439}};
  assign syndrome_is_odd = xor_408 ^ xor_407 ^ xor_414 ^ xor_415;
  assign cw8 = {input_parity_r, input_data_r};
  assign h_column_match__1 = nor_441 & ~xor_414 & xor_415 ? 8'h80 : concat_448;
  assign literal_459 = 1'h1;
  assign nand_460 = ~(output_valid_r & output_ce_r & output_due_r);
  assign __xlsynth_not_reset = ~rst;
  assign and_461 = output_valid_r & output_ce_r;
  assign and_462 = output_valid_r & output_due_r;
  assign corrected = cw8 ^ h_column_match__1;
  assign due_even = (xor_408 | xor_407 | xor_414 | xor_415) & ~syndrome_is_odd;
  assign syndrome4 = {xor_408, xor_407, xor_414, xor_415};
  assign input_valid_r_reset_mux = rst ? 1'h0 : rcv_valid;
  assign input_valid_r_load_enable = rst | literal_459;
  assign syndrome_valid_r_reset_mux = rst ? 1'h0 : input_valid_r;
  assign syndrome_valid_r_load_enable = rst | literal_459;
  assign output_valid_r_reset_mux = rst ? 1'h0 : syndrome_valid_r;
  assign output_valid_r_load_enable = rst | literal_459;
  assign __xlsynth_assert_0_ce_due_mutually_exclusive_enabled = rst | nand_460;
  assign __xlsynth_cover_0_correctable_error_enabled = __xlsynth_not_reset & and_461;
  assign __xlsynth_cover_1_uncorrectable_error_enabled = __xlsynth_not_reset & and_462;
  always_ff @ (posedge clk) begin
    input_valid_r <= input_valid_r_load_enable ? input_valid_r_reset_mux : input_valid_r;
    input_data_r <= literal_459 ? rcv_data : input_data_r;
    input_parity_r <= literal_459 ? rcv_parity : input_parity_r;
    syndrome_valid_r <= syndrome_valid_r_load_enable ? syndrome_valid_r_reset_mux : syndrome_valid_r;
    syndrome_codeword_r <= literal_459 ? corrected : syndrome_codeword_r;
    syndrome_ce_r <= literal_459 ? syndrome_is_odd : syndrome_ce_r;
    syndrome_due_r <= literal_459 ? due_even : syndrome_due_r;
    syndrome_r <= literal_459 ? syndrome4 : syndrome_r;
    output_valid_r <= output_valid_r_load_enable ? output_valid_r_reset_mux : output_valid_r;
    output_codeword_r <= literal_459 ? syndrome_codeword_r : output_codeword_r;
    output_ce_r <= literal_459 ? syndrome_ce_r : output_ce_r;
    output_due_r <= literal_459 ? syndrome_due_r : output_due_r;
    output_syndrome_r <= literal_459 ? syndrome_r : output_syndrome_r;
  end
  __xlsynth_cover_0_correctable_error: cover property (@(posedge clk) __xlsynth_cover_0_correctable_error_enabled);
  __xlsynth_cover_1_uncorrectable_error: cover property (@(posedge clk) __xlsynth_cover_1_uncorrectable_error_enabled);
  assign dec_valid = output_valid_r;
  assign dec_codeword = output_codeword_r;
  assign dec_error_ce = output_ce_r;
  assign dec_error_due = output_due_r;
  assign dec_error_syndrome = output_syndrome_r;
  assign dec_data = output_codeword_r[3:0];
  `ifdef ASSERT_ON
  __xlsynth_assert_0_ce_due_mutually_exclusive: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_ce_due_mutually_exclusive_enabled))) __xlsynth_assert_0_ce_due_mutually_exclusive_enabled) else $fatal(0, "ce_due_mutually_exclusive");
  `endif  // ASSERT_ON
endmodule
