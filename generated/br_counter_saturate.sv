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
  wire [3:0] base;
  wire [1:0] incr_qual;
  wire [4:0] base_ext;
  wire [4:0] incr_ext;
  wire [1:0] decr_qual;
  wire [4:0] add_18;
  wire [4:0] decr_ext;
  wire [4:0] temp;
  wire [4:0] max_ext;
  wire out_of_bounds;
  wire is_net_decr;
  wire __xlsynth_assert_0_increment_in_range_enabled;
  wire __xlsynth_assert_1_decrement_in_range_enabled;
  wire ult_36;
  wire __xlsynth_assert_2_initial_value_in_range_enabled;
  wire ult_37;
  wire [3:0] saturated;
  wire or_35;
  wire __xlsynth_assert_3_value_in_range_enabled;
  wire __xlsynth_not_reset;
  wire and_39;
  wire and_40;
  wire and_41;
  wire [3:0] value_r_reset_mux;
  wire value_r_load_enable;
  wire __xlsynth_assert_4_value_next_in_range_enabled;
  wire __xlsynth_cover_0_increment_max_enabled;
  wire __xlsynth_cover_1_decrement_max_enabled;
  wire __xlsynth_cover_2_reinit_and_change_enabled;
  assign base = reinit ? initial_value : value_r;
  assign incr_qual = incr & {2{incr_valid}};
  assign base_ext = {1'h0, base};
  assign incr_ext = {3'h0, incr_qual};
  assign decr_qual = decr & {2{decr_valid}};
  assign add_18 = base_ext + incr_ext;
  assign decr_ext = {3'h0, decr_qual};
  assign temp = add_18 - decr_ext;
  assign max_ext = 5'h09;
  assign out_of_bounds = temp > max_ext;
  assign is_net_decr = decr_qual > incr_qual;
  assign __xlsynth_assert_0_increment_in_range_enabled = rst | 1'h1;
  assign __xlsynth_assert_1_decrement_in_range_enabled = rst | 1'h1;
  assign ult_36 = initial_value < 4'ha;
  assign __xlsynth_assert_2_initial_value_in_range_enabled = rst | ult_36;
  assign ult_37 = value_r < 4'ha;
  assign saturated = (out_of_bounds ? 4'h9 : temp[3:0]) & {4{~(out_of_bounds & is_net_decr)}};
  assign or_35 = reinit | incr_valid | decr_valid;
  assign __xlsynth_assert_3_value_in_range_enabled = rst | ult_37;
  assign __xlsynth_not_reset = ~rst;
  assign and_39 = incr_valid & incr == 2'h3;
  assign and_40 = decr_valid & decr == 2'h3;
  assign and_41 = reinit & (incr_valid | decr_valid);
  assign value_r_reset_mux = rst ? initial_value : saturated;
  assign value_r_load_enable = rst | or_35;
  assign __xlsynth_assert_4_value_next_in_range_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_increment_max_enabled = __xlsynth_not_reset & and_39;
  assign __xlsynth_cover_1_decrement_max_enabled = __xlsynth_not_reset & and_40;
  assign __xlsynth_cover_2_reinit_and_change_enabled = __xlsynth_not_reset & and_41;
  always_ff @ (posedge clk) begin
    value_r <= value_r_load_enable ? value_r_reset_mux : value_r;
  end
  __xlsynth_cover_0_increment_max: cover property (@(posedge clk) __xlsynth_cover_0_increment_max_enabled);
  __xlsynth_cover_1_decrement_max: cover property (@(posedge clk) __xlsynth_cover_1_decrement_max_enabled);
  __xlsynth_cover_2_reinit_and_change: cover property (@(posedge clk) __xlsynth_cover_2_reinit_and_change_enabled);
  assign value = value_r;
  assign value_next = saturated;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_increment_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_increment_in_range_enabled))) __xlsynth_assert_0_increment_in_range_enabled) else $fatal(0, "increment_in_range");
  __xlsynth_assert_1_decrement_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_decrement_in_range_enabled))) __xlsynth_assert_1_decrement_in_range_enabled) else $fatal(0, "decrement_in_range");
  __xlsynth_assert_2_initial_value_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_initial_value_in_range_enabled))) __xlsynth_assert_2_initial_value_in_range_enabled) else $fatal(0, "initial_value_in_range");
  __xlsynth_assert_3_value_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_3_value_in_range_enabled))) __xlsynth_assert_3_value_in_range_enabled) else $fatal(0, "value_in_range");
  __xlsynth_assert_4_value_next_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_4_value_next_in_range_enabled))) __xlsynth_assert_4_value_next_in_range_enabled) else $fatal(0, "value_next_in_range");
  `endif  // ASSERT_ON
endmodule
