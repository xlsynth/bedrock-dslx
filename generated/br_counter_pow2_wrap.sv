module br_counter(
  input wire clk,
  input wire rst,
  input wire reinit,
  input wire [3:0] initial_value,
  input wire incr_valid,
  input wire [1:0] incr,
  input wire decr_valid,
  input wire [1:0] decr,
  output wire [3:0] value,
  output wire [3:0] value_next
);
  reg [3:0] value_r;
  wire [1:0] incr_qual;
  wire __xlsynth_assert_0_increment_in_range_enabled;
  wire [3:0] base;
  wire [1:0] decr_qual;
  wire __xlsynth_assert_1_decrement_in_range_enabled;
  wire [3:0] add_17;
  wire __xlsynth_assert_2_initial_value_in_range_enabled;
  wire [3:0] temp__1;
  wire or_23;
  wire __xlsynth_assert_3_value_in_range_enabled;
  wire __xlsynth_not_reset;
  wire and_25;
  wire and_26;
  wire and_27;
  wire [3:0] value_r_reset_mux;
  wire value_r_load_enable;
  wire __xlsynth_assert_4_value_next_in_range_enabled;
  wire __xlsynth_cover_0_increment_max_enabled;
  wire __xlsynth_cover_1_decrement_max_enabled;
  wire __xlsynth_cover_2_reinit_and_change_enabled;
  assign incr_qual = incr & {2{incr_valid}};
  assign __xlsynth_assert_0_increment_in_range_enabled = rst | 1'h1;
  assign base = reinit ? initial_value : value_r;
  assign decr_qual = decr & {2{decr_valid}};
  assign __xlsynth_assert_1_decrement_in_range_enabled = rst | 1'h1;
  assign add_17 = base + {2'h0, incr_qual};
  assign __xlsynth_assert_2_initial_value_in_range_enabled = rst | 1'h1;
  assign temp__1 = add_17 - {2'h0, decr_qual};
  assign or_23 = reinit | incr_valid | decr_valid;
  assign __xlsynth_assert_3_value_in_range_enabled = rst | 1'h1;
  assign __xlsynth_not_reset = ~rst;
  assign and_25 = incr_valid & incr == 2'h3;
  assign and_26 = decr_valid & decr == 2'h3;
  assign and_27 = reinit & (incr_valid | decr_valid);
  assign value_r_reset_mux = rst ? initial_value : temp__1;
  assign value_r_load_enable = rst | or_23;
  assign __xlsynth_assert_4_value_next_in_range_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_increment_max_enabled = __xlsynth_not_reset & and_25;
  assign __xlsynth_cover_1_decrement_max_enabled = __xlsynth_not_reset & and_26;
  assign __xlsynth_cover_2_reinit_and_change_enabled = __xlsynth_not_reset & and_27;
  always_ff @ (posedge clk) begin
    value_r <= value_r_load_enable ? value_r_reset_mux : value_r;
  end
  __xlsynth_cover_0_increment_max: cover property (@(posedge clk) __xlsynth_cover_0_increment_max_enabled);
  __xlsynth_cover_1_decrement_max: cover property (@(posedge clk) __xlsynth_cover_1_decrement_max_enabled);
  __xlsynth_cover_2_reinit_and_change: cover property (@(posedge clk) __xlsynth_cover_2_reinit_and_change_enabled);
  assign value = value_r;
  assign value_next = temp__1;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_increment_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_increment_in_range_enabled))) __xlsynth_assert_0_increment_in_range_enabled) else $fatal(0, "increment_in_range");
  __xlsynth_assert_1_decrement_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_decrement_in_range_enabled))) __xlsynth_assert_1_decrement_in_range_enabled) else $fatal(0, "decrement_in_range");
  __xlsynth_assert_2_initial_value_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_initial_value_in_range_enabled))) __xlsynth_assert_2_initial_value_in_range_enabled) else $fatal(0, "initial_value_in_range");
  __xlsynth_assert_3_value_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_3_value_in_range_enabled))) __xlsynth_assert_3_value_in_range_enabled) else $fatal(0, "value_in_range");
  __xlsynth_assert_4_value_next_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_4_value_next_in_range_enabled))) __xlsynth_assert_4_value_next_in_range_enabled) else $fatal(0, "value_next_in_range");
  `endif  // ASSERT_ON
endmodule
