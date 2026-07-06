module br_flow_reg_rev(
  input wire clk,
  input wire rst,
  output wire push_ready,
  input wire push_valid,
  input wire [7:0] push_data,
  input wire pop_ready,
  output wire pop_valid,
  output wire [7:0] pop_data
);
  reg push_ready_r;
  reg [7:0] data_r;
  wire [7:0] sel_8;
  wire or_14;
  wire or_17;
  wire __xlsynth_not_reset;
  wire nor_18;
  wire nand_13;
  wire nor_16;
  wire push_ready_r_reset_mux;
  wire push_ready_r_load_enable;
  wire __xlsynth_assert_0_cutthrough_zero_delay_enabled;
  wire __xlsynth_cover_0_push_backpressure_enabled;
  assign sel_8 = push_ready_r ? push_data : data_r;
  assign or_14 = pop_ready | ~(~push_ready_r | push_valid);
  assign or_17 = ~(push_ready_r & push_valid & pop_ready) | sel_8 == push_data;
  assign __xlsynth_not_reset = ~rst;
  assign nor_18 = ~(~push_valid | push_ready_r);
  assign nand_13 = ~(push_ready_r & ~push_valid);
  assign nor_16 = ~(pop_ready | ~push_ready_r | ~push_valid);
  assign push_ready_r_reset_mux = rst ? 1'h1 : or_14;
  assign push_ready_r_load_enable = rst | 1'h1;
  assign __xlsynth_assert_0_cutthrough_zero_delay_enabled = rst | or_17;
  assign __xlsynth_cover_0_push_backpressure_enabled = __xlsynth_not_reset & nor_18;
  always_ff @ (posedge clk) begin
    push_ready_r <= push_ready_r_load_enable ? push_ready_r_reset_mux : push_ready_r;
    data_r <= nor_16 ? push_data : data_r;
  end
  __xlsynth_cover_0_push_backpressure: cover property (@(posedge clk) __xlsynth_cover_0_push_backpressure_enabled);
  assign push_ready = push_ready_r;
  assign pop_valid = nand_13;
  assign pop_data = sel_8;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_cutthrough_zero_delay: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_cutthrough_zero_delay_enabled))) __xlsynth_assert_0_cutthrough_zero_delay_enabled) else $fatal(0, "cutthrough_zero_delay");
  `endif  // ASSERT_ON
endmodule
