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
  wire wrapped_ext__2_squeezed_const_lsb_bits;
  wire [1:0] incr_qual;
  wire [4:0] base_ext;
  wire [4:0] incr_ext;
  wire [1:0] decr_qual;
  wire [4:0] add_17;
  wire [4:0] decr_ext;
  wire [4:0] temp;
  wire [4:0] max_ext;
  wire out_of_bounds;
  wire is_net_decr;
  wire would_underflow;
  wire [2:0] lit_10_squeezed;
  wire [2:0] wrapped_ext__2_squeezed;
  wire __xlsynth_assert_0_increment_in_range_enabled;
  wire [2:0] add_29;
  wire __xlsynth_assert_1_decrement_in_range_enabled;
  wire ult_40;
  wire [3:0] wrapped_ext__1;
  wire __xlsynth_assert_2_initial_value_in_range_enabled;
  wire ult_41;
  wire [3:0] next_value;
  wire or_38;
  wire __xlsynth_assert_3_value_in_range_enabled;
  wire ult_42;
  wire __xlsynth_not_reset;
  wire and_43;
  wire and_44;
  wire and_45;
  wire [3:0] value_r_reset_mux;
  wire value_r_load_enable;
  wire __xlsynth_assert_4_value_next_in_range_enabled;
  wire __xlsynth_cover_0_increment_max_enabled;
  wire __xlsynth_cover_1_decrement_max_enabled;
  wire __xlsynth_cover_2_reinit_and_change_enabled;
  assign wrapped_ext__2_squeezed_const_lsb_bits = 1'h0;
  assign incr_qual = incr & {2{incr_valid}};
  assign base_ext = {wrapped_ext__2_squeezed_const_lsb_bits, value_r};
  assign incr_ext = {3'h0, incr_qual};
  assign decr_qual = decr & {2{decr_valid}};
  assign add_17 = base_ext + incr_ext;
  assign decr_ext = {3'h0, decr_qual};
  assign temp = add_17 - decr_ext;
  assign max_ext = 5'h09;
  assign out_of_bounds = temp > max_ext;
  assign is_net_decr = decr_qual > incr_qual;
  assign would_underflow = out_of_bounds & is_net_decr;
  assign lit_10_squeezed = 3'h5;
  assign wrapped_ext__2_squeezed = would_underflow ? lit_10_squeezed : {wrapped_ext__2_squeezed_const_lsb_bits, {2{out_of_bounds}}};
  assign __xlsynth_assert_0_increment_in_range_enabled = rst | 1'h1;
  assign add_29 = temp[3:1] + wrapped_ext__2_squeezed;
  assign __xlsynth_assert_1_decrement_in_range_enabled = rst | 1'h1;
  assign ult_40 = initial_value < 4'ha;
  assign wrapped_ext__1 = {add_29, temp[0]};
  assign __xlsynth_assert_2_initial_value_in_range_enabled = rst | ult_40;
  assign ult_41 = value_r < 4'ha;
  assign next_value = reinit ? initial_value : wrapped_ext__1;
  assign or_38 = reinit | incr_valid | decr_valid;
  assign __xlsynth_assert_3_value_in_range_enabled = rst | ult_41;
  assign ult_42 = next_value < 4'ha;
  assign __xlsynth_not_reset = ~rst;
  assign and_43 = incr_valid & incr == 2'h3;
  assign and_44 = decr_valid & decr == 2'h3;
  assign and_45 = reinit & (incr_valid | decr_valid);
  assign value_r_reset_mux = rst ? initial_value : next_value;
  assign value_r_load_enable = rst | or_38;
  assign __xlsynth_assert_4_value_next_in_range_enabled = rst | ult_42;
  assign __xlsynth_cover_0_increment_max_enabled = __xlsynth_not_reset & and_43;
  assign __xlsynth_cover_1_decrement_max_enabled = __xlsynth_not_reset & and_44;
  assign __xlsynth_cover_2_reinit_and_change_enabled = __xlsynth_not_reset & and_45;
  always_ff @ (posedge clk) begin
    value_r <= value_r_load_enable ? value_r_reset_mux : value_r;
  end
  __xlsynth_cover_0_increment_max: cover property (@(posedge clk) __xlsynth_cover_0_increment_max_enabled);
  __xlsynth_cover_1_decrement_max: cover property (@(posedge clk) __xlsynth_cover_1_decrement_max_enabled);
  __xlsynth_cover_2_reinit_and_change: cover property (@(posedge clk) __xlsynth_cover_2_reinit_and_change_enabled);
  assign value = value_r;
  assign value_next = next_value;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_increment_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_increment_in_range_enabled))) __xlsynth_assert_0_increment_in_range_enabled) else $fatal(0, "increment_in_range");
  __xlsynth_assert_1_decrement_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_decrement_in_range_enabled))) __xlsynth_assert_1_decrement_in_range_enabled) else $fatal(0, "decrement_in_range");
  __xlsynth_assert_2_initial_value_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_initial_value_in_range_enabled))) __xlsynth_assert_2_initial_value_in_range_enabled) else $fatal(0, "initial_value_in_range");
  __xlsynth_assert_3_value_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_3_value_in_range_enabled))) __xlsynth_assert_3_value_in_range_enabled) else $fatal(0, "value_in_range");
  __xlsynth_assert_4_value_next_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_4_value_next_in_range_enabled))) __xlsynth_assert_4_value_next_in_range_enabled) else $fatal(0, "value_next_in_range");
  `endif  // ASSERT_ON
endmodule
