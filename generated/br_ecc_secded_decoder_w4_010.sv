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
  reg syndrome_valid_r;
  reg [7:0] syndrome_codeword_r;
  reg syndrome_ce_r;
  reg syndrome_due_r;
  reg [3:0] syndrome_r;
  wire xor_399;
  wire xor_400;
  wire nor_405;
  wire xor_406;
  wire xor_407;
  wire nor_408;
  wire [1:0] lit_2_squeezed;
  wire and_414;
  wire [2:0] lit_4_squeezed;
  wire [3:0] concat_423;
  wire [3:0] lit_8_squeezed;
  wire [4:0] lit_16_squeezed;
  wire [5:0] concat_431;
  wire [5:0] lit_32_squeezed;
  wire nor_433;
  wire [6:0] lit_64_squeezed;
  wire [7:0] concat_440;
  wire syndrome_is_odd;
  wire [7:0] cw8;
  wire [7:0] h_column_match__1;
  wire literal_451;
  wire nand_452;
  wire __xlsynth_not_reset;
  wire and_453;
  wire and_454;
  wire [7:0] corrected;
  wire due_even;
  wire [3:0] syndrome4;
  wire syndrome_valid_r_reset_mux;
  wire syndrome_valid_r_load_enable;
  wire __xlsynth_assert_0_ce_due_mutually_exclusive_enabled;
  wire __xlsynth_cover_0_correctable_error_enabled;
  wire __xlsynth_cover_1_uncorrectable_error_enabled;
  assign xor_399 = rcv_data[0] ^ rcv_data[2] ^ rcv_data[3] ^ rcv_parity[1];
  assign xor_400 = rcv_data[1] ^ rcv_data[2] ^ rcv_data[3] ^ rcv_parity[0];
  assign nor_405 = ~(xor_400 | ~xor_399);
  assign xor_406 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[3] ^ rcv_parity[2];
  assign xor_407 = rcv_data[0] ^ rcv_data[1] ^ rcv_data[2] ^ rcv_parity[3];
  assign nor_408 = ~(~xor_400 | xor_399);
  assign lit_2_squeezed = 2'h2;
  assign and_414 = xor_400 & xor_399;
  assign lit_4_squeezed = 3'h4;
  assign concat_423 = {1'h0, and_414 & ~xor_406 & xor_407 ? lit_4_squeezed : {1'h0, nor_408 & xor_406 & xor_407 ? lit_2_squeezed : {1'h0, nor_405 & xor_406 & xor_407}}};
  assign lit_8_squeezed = 4'h8;
  assign lit_16_squeezed = 5'h10;
  assign concat_431 = {1'h0, nor_408 & ~xor_406 & ~xor_407 ? lit_16_squeezed : {1'h0, and_414 & xor_406 & ~xor_407 ? lit_8_squeezed : concat_423}};
  assign lit_32_squeezed = 6'h20;
  assign nor_433 = ~(xor_400 | xor_399);
  assign lit_64_squeezed = 7'h40;
  assign concat_440 = {1'h0, nor_433 & xor_406 & ~xor_407 ? lit_64_squeezed : {1'h0, nor_405 & ~xor_406 & ~xor_407 ? lit_32_squeezed : concat_431}};
  assign syndrome_is_odd = xor_400 ^ xor_399 ^ xor_406 ^ xor_407;
  assign cw8 = {rcv_parity, rcv_data};
  assign h_column_match__1 = nor_433 & ~xor_406 & xor_407 ? 8'h80 : concat_440;
  assign literal_451 = 1'h1;
  assign nand_452 = ~(syndrome_valid_r & syndrome_ce_r & syndrome_due_r);
  assign __xlsynth_not_reset = ~rst;
  assign and_453 = syndrome_valid_r & syndrome_ce_r;
  assign and_454 = syndrome_valid_r & syndrome_due_r;
  assign corrected = cw8 ^ h_column_match__1;
  assign due_even = (xor_400 | xor_399 | xor_406 | xor_407) & ~syndrome_is_odd;
  assign syndrome4 = {xor_400, xor_399, xor_406, xor_407};
  assign syndrome_valid_r_reset_mux = rst ? 1'h0 : rcv_valid;
  assign syndrome_valid_r_load_enable = rst | literal_451;
  assign __xlsynth_assert_0_ce_due_mutually_exclusive_enabled = rst | nand_452;
  assign __xlsynth_cover_0_correctable_error_enabled = __xlsynth_not_reset & and_453;
  assign __xlsynth_cover_1_uncorrectable_error_enabled = __xlsynth_not_reset & and_454;
  always_ff @ (posedge clk) begin
    syndrome_valid_r <= syndrome_valid_r_load_enable ? syndrome_valid_r_reset_mux : syndrome_valid_r;
    syndrome_codeword_r <= literal_451 ? corrected : syndrome_codeword_r;
    syndrome_ce_r <= literal_451 ? syndrome_is_odd : syndrome_ce_r;
    syndrome_due_r <= literal_451 ? due_even : syndrome_due_r;
    syndrome_r <= literal_451 ? syndrome4 : syndrome_r;
  end
  __xlsynth_cover_0_correctable_error: cover property (@(posedge clk) __xlsynth_cover_0_correctable_error_enabled);
  __xlsynth_cover_1_uncorrectable_error: cover property (@(posedge clk) __xlsynth_cover_1_uncorrectable_error_enabled);
  assign dec_valid = syndrome_valid_r;
  assign dec_codeword = syndrome_codeword_r;
  assign dec_error_ce = syndrome_ce_r;
  assign dec_error_due = syndrome_due_r;
  assign dec_error_syndrome = syndrome_r;
  assign dec_data = syndrome_codeword_r[3:0];
  `ifdef ASSERT_ON
  __xlsynth_assert_0_ce_due_mutually_exclusive: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_ce_due_mutually_exclusive_enabled))) __xlsynth_assert_0_ce_due_mutually_exclusive_enabled) else $fatal(0, "ce_due_mutually_exclusive");
  `endif  // ASSERT_ON
endmodule
