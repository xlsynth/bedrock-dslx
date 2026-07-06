module br_flow_mux_lru(
  input wire clk,
  input wire rst,
  output wire push_ready,
  input wire push_valid,
  input wire push_data,
  input wire pop_ready,
  output wire pop_valid_unstable,
  output wire pop_data_unstable
);
  wire push_data_unflattened[1];
  assign push_data_unflattened[0] = push_data;
  reg state;
  wire __xlsynth_assert_0_grant_onehot0_enabled;
  wire and_132;
  wire __xlsynth_assert_1_request_implies_grant_enabled;
  wire __xlsynth_not_reset;
  wire nor_134;
  wire pop_data_c;
  wire state_reset_mux;
  wire state_load_enable;
  wire __xlsynth_assert_2_ready_requires_pop_ready_enabled;
  wire __xlsynth_cover_0_pop_backpressure_enabled;
  assign __xlsynth_assert_0_grant_onehot0_enabled = rst | 1'h1;
  assign and_132 = pop_ready & push_valid;
  assign __xlsynth_assert_1_request_implies_grant_enabled = rst | 1'h1;
  assign __xlsynth_not_reset = ~rst;
  assign nor_134 = ~(~push_valid | pop_ready);
  assign pop_data_c = push_valid & push_data_unflattened[1'h0];
  assign state_reset_mux = rst ? 1'h0 : 1'h0;
  assign state_load_enable = rst | and_132;
  assign __xlsynth_assert_2_ready_requires_pop_ready_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_pop_backpressure_enabled = __xlsynth_not_reset & nor_134;
  always_ff @ (posedge clk) begin
    state <= state_load_enable ? state_reset_mux : state;
  end
  __xlsynth_cover_0_pop_backpressure: cover property (@(posedge clk) __xlsynth_cover_0_pop_backpressure_enabled);
  assign push_ready = pop_ready;
  assign pop_valid_unstable = push_valid;
  assign pop_data_unstable = pop_data_c;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_grant_onehot0: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_grant_onehot0_enabled))) __xlsynth_assert_0_grant_onehot0_enabled) else $fatal(0, "grant_onehot0");
  __xlsynth_assert_1_request_implies_grant: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_request_implies_grant_enabled))) __xlsynth_assert_1_request_implies_grant_enabled) else $fatal(0, "request_implies_grant");
  __xlsynth_assert_2_ready_requires_pop_ready: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_ready_requires_pop_ready_enabled))) __xlsynth_assert_2_ready_requires_pop_ready_enabled) else $fatal(0, "ready_requires_pop_ready");
  `endif  // ASSERT_ON
endmodule
