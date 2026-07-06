module br_ecc_secded_encoder(
  input wire clk,
  input wire rst,
  input wire data_valid,
  input wire [7:0] data,
  output wire enc_valid,
  output wire [7:0] enc_data,
  output wire [4:0] enc_parity,
  output wire [12:0] enc_codeword
);
  reg input_valid_r;
  reg [7:0] input_data_r;
  reg output_valid_r;
  reg [7:0] output_data_r;
  reg [4:0] output_parity_r;
  reg [12:0] output_codeword_r;
  wire parity_4;
  wire parity_3__1;
  wire parity_2__1;
  wire parity_1__1;
  wire parity_0__1;
  wire input_valid_r_reset_mux;
  wire input_valid_r_load_enable;
  wire output_valid_r_reset_mux;
  wire [4:0] parity__1;
  wire [12:0] codeword;
  assign parity_4 = input_data_r[2] ^ input_data_r[3] ^ input_data_r[5] ^ input_data_r[6];
  assign parity_3__1 = input_data_r[1] ^ input_data_r[4] ^ input_data_r[5] ^ input_data_r[6] ^ input_data_r[7];
  assign parity_2__1 = input_data_r[0] ^ input_data_r[3] ^ input_data_r[4] ^ input_data_r[5] ^ input_data_r[7];
  assign parity_1__1 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[2] ^ input_data_r[6] ^ input_data_r[7];
  assign parity_0__1 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[2] ^ input_data_r[3] ^ input_data_r[4];
  assign input_valid_r_reset_mux = ~(rst | ~data_valid);
  assign input_valid_r_load_enable = 1'h1;
  assign output_valid_r_reset_mux = ~(rst | ~input_valid_r);
  assign parity__1 = {parity_4, parity_3__1, parity_2__1, parity_1__1, parity_0__1};
  assign codeword = {parity_4, parity_3__1, parity_2__1, parity_1__1, parity_0__1, input_data_r};
  always_ff @ (posedge clk) begin
    input_valid_r <= input_valid_r_load_enable ? input_valid_r_reset_mux : input_valid_r;
    input_data_r <= input_valid_r_load_enable ? data : input_data_r;
    output_valid_r <= input_valid_r_load_enable ? output_valid_r_reset_mux : output_valid_r;
    output_data_r <= input_valid_r_load_enable ? input_data_r : output_data_r;
    output_parity_r <= input_valid_r_load_enable ? parity__1 : output_parity_r;
    output_codeword_r <= input_valid_r_load_enable ? codeword : output_codeword_r;
  end
  assign enc_valid = output_valid_r;
  assign enc_data = output_data_r;
  assign enc_parity = output_parity_r;
  assign enc_codeword = output_codeword_r;
endmodule
