module br_flow_reg_fwd(
  input wire clk,
  input wire rst,
  output wire push_ready,
  input wire push_valid,
  input wire [7:0] push_data,
  input wire pop_ready,
  output wire pop_valid,
  output wire [7:0] pop_data
);
  reg pop_valid_r;
  reg [7:0] pop_data_r;
  wire nor_9;
  wire nand_10;
  wire or_12;
  wire __xlsynth_not_reset;
  wire nor_16;
  wire and_14;
  wire pop_valid_r_reset_mux;
  wire pop_valid_r_load_enable;
  wire __xlsynth_assert_0_backpressure_zero_delay_enabled;
  wire __xlsynth_cover_0_push_backpressure_enabled;
  wire __xlsynth_cover_1_pop_backpressure_enabled;
  assign nor_9 = ~(pop_ready | ~pop_valid_r);
  assign nand_10 = ~(~pop_ready & pop_valid_r);
  assign or_12 = push_valid | nor_9;
  assign __xlsynth_not_reset = ~rst;
  assign nor_16 = ~(~push_valid | pop_ready | ~pop_valid_r);
  assign and_14 = nand_10 & push_valid;
  assign pop_valid_r_reset_mux = rst ? 1'h0 : or_12;
  assign pop_valid_r_load_enable = rst | 1'h1;
  assign __xlsynth_assert_0_backpressure_zero_delay_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_push_backpressure_enabled = __xlsynth_not_reset & nor_16;
  assign __xlsynth_cover_1_pop_backpressure_enabled = __xlsynth_not_reset & nor_9;
  always_ff @ (posedge clk) begin
    pop_valid_r <= pop_valid_r_load_enable ? pop_valid_r_reset_mux : pop_valid_r;
    pop_data_r <= and_14 ? push_data : pop_data_r;
  end
  __xlsynth_cover_0_push_backpressure: cover property (@(posedge clk) __xlsynth_cover_0_push_backpressure_enabled);
  __xlsynth_cover_1_pop_backpressure: cover property (@(posedge clk) __xlsynth_cover_1_pop_backpressure_enabled);
  assign push_ready = nand_10;
  assign pop_valid = pop_valid_r;
  assign pop_data = pop_data_r;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_backpressure_zero_delay: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_backpressure_zero_delay_enabled))) __xlsynth_assert_0_backpressure_zero_delay_enabled) else $fatal(0, "backpressure_zero_delay");
  `endif  // ASSERT_ON
endmodule
