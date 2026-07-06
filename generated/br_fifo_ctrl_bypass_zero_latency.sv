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
  wire push_beat;
  wire pop_valid_c;
  wire pop_beat;
  wire [2:0] add_26;
  wire ult_48;
  wire [2:0] items_next_c;
  wire __xlsynth_assert_0_items_in_range_enabled;
  wire ult_49;
  wire [2:0] count_depth;
  wire [2:0] count_zero;
  wire __xlsynth_assert_1_items_next_in_range_enabled;
  wire or_43;
  wire full_next_c;
  wire empty_next_c;
  wire [1:0] write_addr_next;
  wire ram_wr_valid_c;
  wire [1:0] read_addr_next;
  wire read_addr_advance;
  wire __xlsynth_assert_2_items_plus_slots_enabled;
  wire __xlsynth_not_reset;
  wire and_51;
  wire push_ready_c;
  wire [7:0] pop_data_c;
  wire [2:0] slots_c;
  wire [2:0] slots_next_c;
  wire ram_rd_addr_valid_c;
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
  wire __xlsynth_assert_3_full_backpressures_push_enabled;
  wire __xlsynth_cover_0_full_enabled;
  wire __xlsynth_cover_1_pop_backpressure_enabled;
  assign push_beat = ~(full_r | ~push_valid);
  assign pop_valid_c = ~(empty_r & ~push_valid);
  assign pop_beat = pop_ready & pop_valid_c;
  assign add_26 = items_r + {2'h0, push_beat};
  assign ult_48 = items_r < 3'h5;
  assign items_next_c = add_26 - {2'h0, pop_beat};
  assign __xlsynth_assert_0_items_in_range_enabled = rst | ult_48;
  assign ult_49 = items_next_c < 3'h5;
  assign count_depth = 3'h4;
  assign count_zero = 3'h0;
  assign __xlsynth_assert_1_items_next_in_range_enabled = rst | ult_49;
  assign or_43 = push_beat | pop_beat;
  assign full_next_c = items_next_c == count_depth;
  assign empty_next_c = items_next_c == count_zero;
  assign write_addr_next = write_addr_r + 2'h1;
  assign ram_wr_valid_c = push_beat & ~(empty_r & pop_ready);
  assign read_addr_next = read_addr_r + 2'h1;
  assign read_addr_advance = ~(~pop_ready | empty_r);
  assign __xlsynth_assert_2_items_plus_slots_enabled = rst | 1'h1;
  assign __xlsynth_not_reset = ~rst;
  assign and_51 = pop_valid_c & ~pop_ready;
  assign push_ready_c = ~full_r;
  assign pop_data_c = empty_r ? push_data : ram_rd_data;
  assign slots_c = count_depth - items_r;
  assign slots_next_c = count_depth - items_next_c;
  assign ram_rd_addr_valid_c = ~empty_r;
  assign items_r_reset_mux = rst ? count_zero : items_next_c;
  assign items_r_load_enable = rst | or_43;
  assign full_r_reset_mux = rst ? 1'h0 : full_next_c;
  assign full_r_load_enable = rst | or_43;
  assign empty_r_reset_mux = rst ? 1'h1 : empty_next_c;
  assign empty_r_load_enable = rst | or_43;
  assign write_addr_r_reset_mux = rst ? 2'h0 : write_addr_next;
  assign write_addr_r_load_enable = rst | ram_wr_valid_c;
  assign read_addr_r_reset_mux = rst ? 2'h0 : read_addr_next;
  assign read_addr_r_load_enable = rst | read_addr_advance;
  assign __xlsynth_assert_3_full_backpressures_push_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_full_enabled = __xlsynth_not_reset & full_r;
  assign __xlsynth_cover_1_pop_backpressure_enabled = __xlsynth_not_reset & and_51;
  always_ff @ (posedge clk) begin
    items_r <= items_r_load_enable ? items_r_reset_mux : items_r;
    full_r <= full_r_load_enable ? full_r_reset_mux : full_r;
    empty_r <= empty_r_load_enable ? empty_r_reset_mux : empty_r;
    write_addr_r <= write_addr_r_load_enable ? write_addr_r_reset_mux : write_addr_r;
    read_addr_r <= read_addr_r_load_enable ? read_addr_r_reset_mux : read_addr_r;
  end
  __xlsynth_cover_0_full: cover property (@(posedge clk) __xlsynth_cover_0_full_enabled);
  __xlsynth_cover_1_pop_backpressure: cover property (@(posedge clk) __xlsynth_cover_1_pop_backpressure_enabled);
  assign push_ready = push_ready_c;
  assign pop_valid = pop_valid_c;
  assign pop_data = pop_data_c;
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
  assign ram_rd_addr_valid = ram_rd_addr_valid_c;
  assign ram_rd_addr = read_addr_r;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_items_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_items_in_range_enabled))) __xlsynth_assert_0_items_in_range_enabled) else $fatal(0, "items_in_range");
  __xlsynth_assert_1_items_next_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_items_next_in_range_enabled))) __xlsynth_assert_1_items_next_in_range_enabled) else $fatal(0, "items_next_in_range");
  __xlsynth_assert_2_items_plus_slots: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_items_plus_slots_enabled))) __xlsynth_assert_2_items_plus_slots_enabled) else $fatal(0, "items_plus_slots");
  __xlsynth_assert_3_full_backpressures_push: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_3_full_backpressures_push_enabled))) __xlsynth_assert_3_full_backpressures_push_enabled) else $fatal(0, "full_backpressures_push");
  `endif  // ASSERT_ON
endmodule
