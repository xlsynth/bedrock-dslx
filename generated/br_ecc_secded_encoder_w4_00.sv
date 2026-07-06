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
  wire parity_3;
  wire parity_2;
  wire parity_1;
  wire parity_0;
  wire [3:0] parity__1;
  wire [7:0] codeword;
  assign parity_3 = data[0] ^ data[1] ^ data[2];
  assign parity_2 = data[0] ^ data[1] ^ data[3];
  assign parity_1 = data[0] ^ data[2] ^ data[3];
  assign parity_0 = data[1] ^ data[2] ^ data[3];
  assign parity__1 = {parity_3, parity_2, parity_1, parity_0};
  assign codeword = {parity_3, parity_2, parity_1, parity_0, data};
  assign enc_valid = data_valid;
  assign enc_data = data;
  assign enc_parity = parity__1;
  assign enc_codeword = codeword;
endmodule
