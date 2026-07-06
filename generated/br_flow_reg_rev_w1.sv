module br_flow_reg_rev(
  input wire clk,
  input wire rst,
  output wire push_ready,
  input wire push_valid,
  input wire push_data,
  input wire pop_ready,
  output wire pop_valid,
  output wire pop_data
);
  reg push_ready_r;
  reg data_r;
  wire or_12;
  wire __xlsynth_not_reset;
  wire nor_15;
  wire nand_10;
  wire sel_11;
  wire nor_13;
  wire push_ready_r_reset_mux;
  wire push_ready_r_load_enable;
  wire __xlsynth_assert_0_cutthrough_zero_delay_enabled;
  wire __xlsynth_cover_0_push_backpressure_enabled;
  assign or_12 = pop_ready | ~(~push_ready_r | push_valid);
  assign __xlsynth_not_reset = ~rst;
  assign nor_15 = ~(~push_valid | push_ready_r);
  assign nand_10 = ~(push_ready_r & ~push_valid);
  assign sel_11 = push_ready_r ? push_data : data_r;
  assign nor_13 = ~(pop_ready | ~push_ready_r | ~push_valid);
  assign push_ready_r_reset_mux = rst ? 1'h1 : or_12;
  assign push_ready_r_load_enable = rst | 1'h1;
  assign __xlsynth_assert_0_cutthrough_zero_delay_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_push_backpressure_enabled = __xlsynth_not_reset & nor_15;
  always_ff @ (posedge clk) begin
    push_ready_r <= push_ready_r_load_enable ? push_ready_r_reset_mux : push_ready_r;
    data_r <= nor_13 ? push_data : data_r;
  end
  __xlsynth_cover_0_push_backpressure: cover property (@(posedge clk) __xlsynth_cover_0_push_backpressure_enabled);
  assign push_ready = push_ready_r;
  assign pop_valid = nand_10;
  assign pop_data = sel_11;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_cutthrough_zero_delay: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_cutthrough_zero_delay_enabled))) __xlsynth_assert_0_cutthrough_zero_delay_enabled) else $fatal(0, "cutthrough_zero_delay");
  `endif  // ASSERT_ON
endmodule
