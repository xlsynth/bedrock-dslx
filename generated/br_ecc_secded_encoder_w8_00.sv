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
  wire parity_4;
  wire parity_3__1;
  wire parity_2__1;
  wire parity_1__1;
  wire parity_0__1;
  wire [4:0] parity__1;
  wire [12:0] codeword;
  assign parity_4 = data[2] ^ data[3] ^ data[5] ^ data[6];
  assign parity_3__1 = data[1] ^ data[4] ^ data[5] ^ data[6] ^ data[7];
  assign parity_2__1 = data[0] ^ data[3] ^ data[4] ^ data[5] ^ data[7];
  assign parity_1__1 = data[0] ^ data[1] ^ data[2] ^ data[6] ^ data[7];
  assign parity_0__1 = data[0] ^ data[1] ^ data[2] ^ data[3] ^ data[4];
  assign parity__1 = {parity_4, parity_3__1, parity_2__1, parity_1__1, parity_0__1};
  assign codeword = {parity_4, parity_3__1, parity_2__1, parity_1__1, parity_0__1, data};
  assign enc_valid = data_valid;
  assign enc_data = data;
  assign enc_parity = parity__1;
  assign enc_codeword = codeword;
endmodule
