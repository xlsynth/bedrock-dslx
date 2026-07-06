module br_flow_mux_lru(
  input wire clk,
  input wire rst,
  output wire [3:0] push_ready,
  input wire [3:0] push_valid,
  input wire [31:0] push_data,
  input wire pop_ready,
  output wire pop_valid_unstable,
  output wire [7:0] pop_data_unstable
);
  wire [7:0] push_data_unflattened[4];
  assign push_data_unflattened[0] = push_data[7:0];
  assign push_data_unflattened[1] = push_data[15:8];
  assign push_data_unflattened[2] = push_data[23:16];
  assign push_data_unflattened[3] = push_data[31:24];
  reg [15:0] state;
  wire can_i__3;
  wire can_i__2;
  wire can_i__1;
  wire can_i;
  wire [3:0] can_grant;
  wire [3:0] grant;
  wire lit_3_squeezed;
  wire pop_valid_c;
  wire lit_2_squeezed;
  wire __xlsynth_assert_0_grant_onehot0_enabled;
  wire nand_205;
  wire [15:0] concat_202;
  wire and_203;
  wire __xlsynth_assert_1_request_implies_grant_enabled;
  wire __xlsynth_not_reset;
  wire nor_207;
  wire [3:0] push_ready_c;
  wire [7:0] pop_data_c;
  wire [15:0] state_reset_mux;
  wire state_load_enable;
  wire __xlsynth_assert_2_ready_requires_pop_ready_enabled;
  wire __xlsynth_cover_0_pop_backpressure_enabled;
  assign can_i__3 = ~(push_valid[0] & state[3]) & ~(push_valid[1] & state[7]) & ~(push_valid[2] & state[11]);
  assign can_i__2 = ~(push_valid[0] & state[2]) & ~(push_valid[1] & state[6]) & ~(push_valid[3] & ~state[11]);
  assign can_i__1 = ~(push_valid[0] & state[1]) & ~(push_valid[2] & ~state[6]) & ~(push_valid[3] & ~state[7]);
  assign can_i = ~(push_valid[1] & ~state[1]) & ~(push_valid[2] & ~state[2]) & ~(push_valid[3] & ~state[3]);
  assign can_grant = {can_i__3, can_i__2, can_i__1, can_i};
  assign grant = push_valid & can_grant;
  assign lit_3_squeezed = 1'h1;
  assign pop_valid_c = push_valid != 4'h0;
  assign lit_2_squeezed = 1'h0;
  assign __xlsynth_assert_0_grant_onehot0_enabled = rst | lit_3_squeezed;
  assign nand_205 = ~(pop_valid_c & grant == 4'h0);
  assign concat_202 = {4'h0, ~grant[2] & (grant[3] | state[11]), 3'h0, ~grant[1] & (grant[3] | state[7]), ~grant[1] & (grant[2] | state[6]), 2'h0, ~grant[0] & (grant[3] | state[3]), ~grant[0] & (grant[2] | state[2]), ~grant[0] & (grant[1] | state[1]), lit_2_squeezed};
  assign and_203 = pop_ready & pop_valid_c;
  assign __xlsynth_assert_1_request_implies_grant_enabled = rst | nand_205;
  assign __xlsynth_not_reset = ~rst;
  assign nor_207 = ~(~pop_valid_c | pop_ready);
  assign push_ready_c = can_grant & {4{pop_ready}};
  assign pop_data_c = grant[3] ? push_data_unflattened[2'h3] : (grant[2] ? push_data_unflattened[2'h2] : (grant[1] ? push_data_unflattened[2'h1] : push_data_unflattened[2'h0] & {8{grant[0]}}));
  assign state_reset_mux = rst ? 16'h08ce : concat_202;
  assign state_load_enable = rst | and_203;
  assign __xlsynth_assert_2_ready_requires_pop_ready_enabled = rst | lit_3_squeezed;
  assign __xlsynth_cover_0_pop_backpressure_enabled = __xlsynth_not_reset & nor_207;
  always_ff @ (posedge clk) begin
    state <= state_load_enable ? state_reset_mux : state;
  end
  __xlsynth_cover_0_pop_backpressure: cover property (@(posedge clk) __xlsynth_cover_0_pop_backpressure_enabled);
  assign push_ready = push_ready_c;
  assign pop_valid_unstable = pop_valid_c;
  assign pop_data_unstable = pop_data_c;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_grant_onehot0: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_grant_onehot0_enabled))) __xlsynth_assert_0_grant_onehot0_enabled) else $fatal(0, "grant_onehot0");
  __xlsynth_assert_1_request_implies_grant: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_request_implies_grant_enabled))) __xlsynth_assert_1_request_implies_grant_enabled) else $fatal(0, "request_implies_grant");
  __xlsynth_assert_2_ready_requires_pop_ready: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_ready_requires_pop_ready_enabled))) __xlsynth_assert_2_ready_requires_pop_ready_enabled) else $fatal(0, "ready_requires_pop_ready");
  `endif  // ASSERT_ON
endmodule
