module br_ecc_secded_encoder(
  input wire clk,
  input wire rst,
  input wire data_valid,
  input wire [3:0] data,
  output wire enc_valid,
  output wire [3:0] enc_data,
  output wire [3:0] enc_parity,
  output wire [7:0] enc_codeword
);
  reg input_valid_r;
  reg [3:0] input_data_r;
  reg output_valid_r;
  reg [3:0] output_data_r;
  reg [3:0] output_parity_r;
  reg [7:0] output_codeword_r;
  wire parity_3;
  wire parity_2;
  wire parity_1;
  wire parity_0;
  wire input_valid_r_reset_mux;
  wire input_valid_r_load_enable;
  wire output_valid_r_reset_mux;
  wire [3:0] parity__1;
  wire [7:0] codeword;
  assign parity_3 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[2];
  assign parity_2 = input_data_r[0] ^ input_data_r[1] ^ input_data_r[3];
  assign parity_1 = input_data_r[0] ^ input_data_r[2] ^ input_data_r[3];
  assign parity_0 = input_data_r[1] ^ input_data_r[2] ^ input_data_r[3];
  assign input_valid_r_reset_mux = ~(rst | ~data_valid);
  assign input_valid_r_load_enable = 1'h1;
  assign output_valid_r_reset_mux = ~(rst | ~input_valid_r);
  assign parity__1 = {parity_3, parity_2, parity_1, parity_0};
  assign codeword = {parity_3, parity_2, parity_1, parity_0, input_data_r};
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
