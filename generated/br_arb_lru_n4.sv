module br_arb_lru(
  input wire clk,
  input wire rst,
  input wire enable_priority_update,
  input wire [3:0] request,
  output wire [3:0] grant
);
  reg [15:0] state;
  wire can_i__3;
  wire can_i__2;
  wire can_i__1;
  wire can_i;
  wire [3:0] can_grant;
  wire [3:0] grant_c;
  wire lit_3_squeezed;
  wire ne_170;
  wire eq_171;
  wire [3:0] add_160;
  wire lit_2_squeezed;
  wire __xlsynth_assert_0_grant_onehot0_enabled;
  wire nand_176;
  wire [15:0] concat_173;
  wire and_174;
  wire __xlsynth_assert_1_always_grant_enabled;
  wire __xlsynth_not_reset;
  wire ne_178;
  wire nor_179;
  wire [15:0] state_reset_mux;
  wire state_load_enable;
  wire __xlsynth_assert_2_grant_implies_request_enabled;
  wire __xlsynth_cover_0_request_multihot_enabled;
  wire __xlsynth_cover_1_grant_without_state_update_enabled;
  assign can_i__3 = ~(request[0] & state[3]) & ~(request[1] & state[7]) & ~(request[2] & state[11]);
  assign can_i__2 = ~(request[0] & state[2]) & ~(request[1] & state[6]) & ~(request[3] & ~state[11]);
  assign can_i__1 = ~(request[0] & state[1]) & ~(request[2] & ~state[6]) & ~(request[3] & ~state[7]);
  assign can_i = ~(request[1] & ~state[1]) & ~(request[2] & ~state[2]) & ~(request[3] & ~state[3]);
  assign can_grant = {can_i__3, can_i__2, can_i__1, can_i};
  assign grant_c = request & can_grant;
  assign lit_3_squeezed = 1'h1;
  assign ne_170 = request != 4'h0;
  assign eq_171 = grant_c == 4'h0;
  assign add_160 = request + 4'hf;
  assign lit_2_squeezed = 1'h0;
  assign __xlsynth_assert_0_grant_onehot0_enabled = rst | lit_3_squeezed;
  assign nand_176 = ~(ne_170 & eq_171);
  assign concat_173 = {4'h0, ~grant_c[2] & (grant_c[3] | state[11]), 3'h0, ~grant_c[1] & (grant_c[3] | state[7]), ~grant_c[1] & (grant_c[2] | state[6]), 2'h0, ~grant_c[0] & (grant_c[3] | state[3]), ~grant_c[0] & (grant_c[2] | state[2]), ~grant_c[0] & (grant_c[1] | state[1]), lit_2_squeezed};
  assign and_174 = enable_priority_update & ne_170;
  assign __xlsynth_assert_1_always_grant_enabled = rst | nand_176;
  assign __xlsynth_not_reset = ~rst;
  assign ne_178 = (request & add_160) != 4'h0;
  assign nor_179 = ~(enable_priority_update | eq_171);
  assign state_reset_mux = rst ? 16'h08ce : concat_173;
  assign state_load_enable = rst | and_174;
  assign __xlsynth_assert_2_grant_implies_request_enabled = rst | lit_3_squeezed;
  assign __xlsynth_cover_0_request_multihot_enabled = __xlsynth_not_reset & ne_178;
  assign __xlsynth_cover_1_grant_without_state_update_enabled = __xlsynth_not_reset & nor_179;
  always_ff @ (posedge clk) begin
    state <= state_load_enable ? state_reset_mux : state;
  end
  __xlsynth_cover_0_request_multihot: cover property (@(posedge clk) __xlsynth_cover_0_request_multihot_enabled);
  __xlsynth_cover_1_grant_without_state_update: cover property (@(posedge clk) __xlsynth_cover_1_grant_without_state_update_enabled);
  assign grant = grant_c;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_grant_onehot0: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_grant_onehot0_enabled))) __xlsynth_assert_0_grant_onehot0_enabled) else $fatal(0, "grant_onehot0");
  __xlsynth_assert_1_always_grant: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_always_grant_enabled))) __xlsynth_assert_1_always_grant_enabled) else $fatal(0, "always_grant");
  __xlsynth_assert_2_grant_implies_request: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_grant_implies_request_enabled))) __xlsynth_assert_2_grant_implies_request_enabled) else $fatal(0, "grant_implies_request");
  `endif  // ASSERT_ON
endmodule
