module br_fifo_ctrl_1r1w(
  input wire clk,
  input wire rst,
  output wire push_ready,
  input wire push_valid,
  input wire [7:0] push_data,
  input wire pop_ready,
  output wire pop_valid,
  output wire [7:0] pop_data,
  output wire full,
  output wire full_next,
  output wire [2:0] slots,
  output wire [2:0] slots_next,
  output wire empty,
  output wire empty_next,
  output wire [2:0] items,
  output wire [2:0] items_next,
  output wire ram_wr_valid,
  output wire [1:0] ram_wr_addr,
  output wire [7:0] ram_wr_data,
  output wire ram_rd_addr_valid,
  output wire [1:0] ram_rd_addr,
  input wire ram_rd_data_valid,
  input wire [7:0] ram_rd_data
);
  reg [2:0] items_r;
  reg full_r;
  reg empty_r;
  reg [1:0] write_addr_r;
  reg [1:0] read_addr_r;
  reg [1:0] staged_items_r;
  reg buffer_valid_r;
  reg [7:0] buffer_data_r;
  reg pop_reg_valid_r;
  reg [7:0] pop_reg_data_r;
  wire pop_beat;
  wire registered_space_available;
  wire registered_bypass_ready;
  wire [1:0] staged_zero;
  wire push_beat;
  wire registered_items_not_staged;
  wire registered_bypass_beat;
  wire registered_read_issue;
  wire [2:0] add_56;
  wire registered_push_valid;
  wire nor_49;
  wire staged_items_incr;
  wire ult_91;
  wire [2:0] items_next_c;
  wire pop_reg_ready;
  wire __xlsynth_assert_0_items_in_range_enabled;
  wire ult_92;
  wire [2:0] count_depth;
  wire [2:0] count_zero;
  wire [1:0] add_67;
  wire registered_internal_valid;
  wire __xlsynth_assert_1_items_next_in_range_enabled;
  wire registered_buffer_valid_next;
  wire [7:0] registered_push_data;
  wire or_80;
  wire full_next_c;
  wire empty_next_c;
  wire [1:0] write_addr_next;
  wire ram_wr_valid_c;
  wire [1:0] read_addr_next;
  wire [1:0] staged_items_next;
  wire or_85;
  wire pop_reg_valid_next;
  wire __xlsynth_assert_2_items_plus_slots_enabled;
  wire __xlsynth_not_reset;
  wire push_ready_c;
  wire [2:0] slots_c;
  wire [2:0] slots_next_c;
  wire [7:0] registered_buffer_data_next;
  wire registered_buffer_load;
  wire [7:0] registered_internal_data;
  wire pop_reg_data_load;
  wire [2:0] items_r_reset_mux;
  wire items_r_load_enable;
  wire full_r_reset_mux;
  wire full_r_load_enable;
  wire empty_r_reset_mux;
  wire empty_r_load_enable;
  wire [1:0] write_addr_r_reset_mux;
  wire write_addr_r_load_enable;
  wire [1:0] read_addr_r_reset_mux;
  wire read_addr_r_load_enable;
  wire [1:0] staged_items_r_reset_mux;
  wire staged_items_r_load_enable;
  wire buffer_valid_r_reset_mux;
  wire buffer_valid_r_load_enable;
  wire pop_reg_valid_r_reset_mux;
  wire pop_reg_valid_r_load_enable;
  wire __xlsynth_assert_3_full_backpressures_push_enabled;
  wire __xlsynth_cover_0_full_enabled;
  wire __xlsynth_cover_1_pop_backpressure_enabled;
  assign pop_beat = pop_ready & pop_reg_valid_r;
  assign registered_space_available = ~staged_items_r[1] | pop_beat;
  assign registered_bypass_ready = registered_space_available & (~(items_r[1] | items_r[2]) | items_r == 3'h2 & pop_ready);
  assign staged_zero = 2'h0;
  assign push_beat = ~(full_r | ~push_valid);
  assign registered_items_not_staged = {1'h0, staged_items_r} < items_r;
  assign registered_bypass_beat = push_valid & registered_bypass_ready;
  assign registered_read_issue = registered_space_available & registered_items_not_staged & ~registered_bypass_ready;
  assign add_56 = items_r + {staged_zero, push_beat};
  assign registered_push_valid = ram_rd_data_valid | registered_bypass_beat;
  assign nor_49 = ~(~pop_reg_valid_r | pop_ready);
  assign staged_items_incr = registered_read_issue | registered_bypass_beat;
  assign ult_91 = items_r < 3'h5;
  assign items_next_c = add_56 - {staged_zero, pop_beat};
  assign pop_reg_ready = ~(pop_reg_valid_r & ~pop_ready);
  assign __xlsynth_assert_0_items_in_range_enabled = rst | ult_91;
  assign ult_92 = items_next_c < 3'h5;
  assign count_depth = 3'h4;
  assign count_zero = 3'h0;
  assign add_67 = staged_items_r + {1'h0, staged_items_incr};
  assign registered_internal_valid = buffer_valid_r | registered_push_valid;
  assign __xlsynth_assert_1_items_next_in_range_enabled = rst | ult_92;
  assign registered_buffer_valid_next = buffer_valid_r ? registered_push_valid | nor_49 : registered_push_valid & nor_49 | ram_rd_data_valid & registered_bypass_beat;
  assign registered_push_data = ram_rd_data_valid ? ram_rd_data : push_data;
  assign or_80 = push_beat | pop_beat;
  assign full_next_c = items_next_c == count_depth;
  assign empty_next_c = items_next_c == count_zero;
  assign write_addr_next = write_addr_r + 2'h1;
  assign ram_wr_valid_c = push_beat & ~registered_bypass_ready;
  assign read_addr_next = read_addr_r + 2'h1;
  assign staged_items_next = add_67 - {1'h0, pop_beat};
  assign or_85 = staged_items_incr | pop_beat;
  assign pop_reg_valid_next = registered_internal_valid | nor_49;
  assign __xlsynth_assert_2_items_plus_slots_enabled = rst | 1'h1;
  assign __xlsynth_not_reset = ~rst;
  assign push_ready_c = ~full_r;
  assign slots_c = count_depth - items_r;
  assign slots_next_c = count_depth - items_next_c;
  assign registered_buffer_data_next = pop_reg_ready & ~buffer_valid_r | ~ram_rd_data_valid ? push_data : ram_rd_data;
  assign registered_buffer_load = registered_buffer_valid_next & ~(buffer_valid_r & pop_reg_valid_r & ~pop_ready);
  assign registered_internal_data = buffer_valid_r ? buffer_data_r : registered_push_data;
  assign pop_reg_data_load = pop_reg_ready & registered_internal_valid;
  assign items_r_reset_mux = rst ? count_zero : items_next_c;
  assign items_r_load_enable = rst | or_80;
  assign full_r_reset_mux = rst ? 1'h0 : full_next_c;
  assign full_r_load_enable = rst | or_80;
  assign empty_r_reset_mux = rst ? 1'h1 : empty_next_c;
  assign empty_r_load_enable = rst | or_80;
  assign write_addr_r_reset_mux = rst ? staged_zero : write_addr_next;
  assign write_addr_r_load_enable = rst | ram_wr_valid_c;
  assign read_addr_r_reset_mux = rst ? staged_zero : read_addr_next;
  assign read_addr_r_load_enable = rst | registered_read_issue;
  assign staged_items_r_reset_mux = rst ? staged_zero : staged_items_next;
  assign staged_items_r_load_enable = rst | or_85;
  assign buffer_valid_r_reset_mux = rst ? 1'h0 : registered_buffer_valid_next;
  assign buffer_valid_r_load_enable = rst | 1'h1;
  assign pop_reg_valid_r_reset_mux = rst ? 1'h0 : pop_reg_valid_next;
  assign pop_reg_valid_r_load_enable = rst | pop_reg_ready;
  assign __xlsynth_assert_3_full_backpressures_push_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_full_enabled = __xlsynth_not_reset & full_r;
  assign __xlsynth_cover_1_pop_backpressure_enabled = __xlsynth_not_reset & nor_49;
  always_ff @ (posedge clk) begin
    items_r <= items_r_load_enable ? items_r_reset_mux : items_r;
    full_r <= full_r_load_enable ? full_r_reset_mux : full_r;
    empty_r <= empty_r_load_enable ? empty_r_reset_mux : empty_r;
    write_addr_r <= write_addr_r_load_enable ? write_addr_r_reset_mux : write_addr_r;
    read_addr_r <= read_addr_r_load_enable ? read_addr_r_reset_mux : read_addr_r;
    staged_items_r <= staged_items_r_load_enable ? staged_items_r_reset_mux : staged_items_r;
    buffer_valid_r <= buffer_valid_r_load_enable ? buffer_valid_r_reset_mux : buffer_valid_r;
    buffer_data_r <= registered_buffer_load ? registered_buffer_data_next : buffer_data_r;
    pop_reg_valid_r <= pop_reg_valid_r_load_enable ? pop_reg_valid_r_reset_mux : pop_reg_valid_r;
    pop_reg_data_r <= pop_reg_data_load ? registered_internal_data : pop_reg_data_r;
  end
  __xlsynth_cover_0_full: cover property (@(posedge clk) __xlsynth_cover_0_full_enabled);
  __xlsynth_cover_1_pop_backpressure: cover property (@(posedge clk) __xlsynth_cover_1_pop_backpressure_enabled);
  assign push_ready = push_ready_c;
  assign pop_valid = pop_reg_valid_r;
  assign pop_data = pop_reg_data_r;
  assign full = full_r;
  assign full_next = full_next_c;
  assign slots = slots_c;
  assign slots_next = slots_next_c;
  assign empty = empty_r;
  assign empty_next = empty_next_c;
  assign items = items_r;
  assign items_next = items_next_c;
  assign ram_wr_valid = ram_wr_valid_c;
  assign ram_wr_addr = write_addr_r;
  assign ram_wr_data = push_data;
  assign ram_rd_addr_valid = registered_read_issue;
  assign ram_rd_addr = read_addr_r;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_items_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_items_in_range_enabled))) __xlsynth_assert_0_items_in_range_enabled) else $fatal(0, "items_in_range");
  __xlsynth_assert_1_items_next_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_items_next_in_range_enabled))) __xlsynth_assert_1_items_next_in_range_enabled) else $fatal(0, "items_next_in_range");
  __xlsynth_assert_2_items_plus_slots: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_items_plus_slots_enabled))) __xlsynth_assert_2_items_plus_slots_enabled) else $fatal(0, "items_plus_slots");
  __xlsynth_assert_3_full_backpressures_push: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_3_full_backpressures_push_enabled))) __xlsynth_assert_3_full_backpressures_push_enabled) else $fatal(0, "full_backpressures_push");
  `endif  // ASSERT_ON
endmodule
