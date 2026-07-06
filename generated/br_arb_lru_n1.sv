module br_arb_lru(
  input wire clk,
  input wire rst,
  input wire enable_priority_update,
  input wire request,
  output wire grant
);
  reg state;
  wire __xlsynth_assert_0_grant_onehot0_enabled;
  wire and_112;
  wire __xlsynth_assert_1_always_grant_enabled;
  wire __xlsynth_not_reset;
  wire nor_115;
  wire state_reset_mux;
  wire state_load_enable;
  wire __xlsynth_assert_2_grant_implies_request_enabled;
  wire __xlsynth_cover_0_request_multihot_enabled;
  wire __xlsynth_cover_1_grant_without_state_update_enabled;
  assign __xlsynth_assert_0_grant_onehot0_enabled = rst | 1'h1;
  assign and_112 = enable_priority_update & request;
  assign __xlsynth_assert_1_always_grant_enabled = rst | 1'h1;
  assign __xlsynth_not_reset = ~rst;
  assign nor_115 = ~(enable_priority_update | ~request);
  assign state_reset_mux = rst ? 1'h0 : 1'h0;
  assign state_load_enable = rst | and_112;
  assign __xlsynth_assert_2_grant_implies_request_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_request_multihot_enabled = __xlsynth_not_reset & 1'h0;
  assign __xlsynth_cover_1_grant_without_state_update_enabled = __xlsynth_not_reset & nor_115;
  always_ff @ (posedge clk) begin
    state <= state_load_enable ? state_reset_mux : state;
  end
  __xlsynth_cover_0_request_multihot: cover property (@(posedge clk) __xlsynth_cover_0_request_multihot_enabled);
  __xlsynth_cover_1_grant_without_state_update: cover property (@(posedge clk) __xlsynth_cover_1_grant_without_state_update_enabled);
  assign grant = request;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_grant_onehot0: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_grant_onehot0_enabled))) __xlsynth_assert_0_grant_onehot0_enabled) else $fatal(0, "grant_onehot0");
  __xlsynth_assert_1_always_grant: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_always_grant_enabled))) __xlsynth_assert_1_always_grant_enabled) else $fatal(0, "always_grant");
  __xlsynth_assert_2_grant_implies_request: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_grant_implies_request_enabled))) __xlsynth_assert_2_grant_implies_request_enabled) else $fatal(0, "grant_implies_request");
  `endif  // ASSERT_ON
endmodule
