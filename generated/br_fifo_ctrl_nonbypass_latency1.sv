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
  reg [7:0] circ_mem0_r;
  reg [7:0] circ_mem1_r;
  reg circ_read_ptr_r;
  reg circ_write_ptr_r;
  reg circ_maybe_full_r;
  wire circ_ptr_match;
  wire circ_pop_valid;
  wire [1:0] staged_zero;
  wire push_beat;
  wire pop_beat;
  wire nonbypass_space_available;
  wire nonbypass_items_not_staged;
  wire [2:0] add_45;
  wire nonbypass_read_issue;
  wire ult_78;
  wire [2:0] items_next_c;
  wire circ_advance_write;
  wire circ_advance_read;
  wire __xlsynth_assert_0_items_in_range_enabled;
  wire ult_79;
  wire [2:0] count_depth;
  wire [2:0] count_zero;
  wire [1:0] add_56;
  wire eq_59;
  wire __xlsynth_assert_1_items_next_in_range_enabled;
  wire circ_empty;
  wire [7:0] circ_read_data;
  wire or_68;
  wire full_next_c;
  wire empty_next_c;
  wire [1:0] write_addr_next;
  wire [1:0] read_addr_next;
  wire [1:0] staged_items_next;
  wire or_72;
  wire circ_maybe_full_next;
  wire __xlsynth_assert_2_items_plus_slots_enabled;
  wire __xlsynth_not_reset;
  wire and_81;
  wire push_ready_c;
  wire [7:0] circ_pop_data;
  wire [2:0] slots_c;
  wire [2:0] slots_next_c;
  wire and_73;
  wire and_74;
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
  wire circ_read_ptr_r_reset_mux;
  wire circ_read_ptr_r_load_enable;
  wire circ_write_ptr_r_reset_mux;
  wire circ_write_ptr_r_load_enable;
  wire circ_maybe_full_r_reset_mux;
  wire circ_maybe_full_r_load_enable;
  wire __xlsynth_assert_3_full_backpressures_push_enabled;
  wire __xlsynth_cover_0_full_enabled;
  wire __xlsynth_cover_1_pop_backpressure_enabled;
  assign circ_ptr_match = circ_read_ptr_r == circ_write_ptr_r;
  assign circ_pop_valid = ~(circ_ptr_match & ~circ_maybe_full_r & ~ram_rd_data_valid);
  assign staged_zero = 2'h0;
  assign push_beat = ~(full_r | ~push_valid);
  assign pop_beat = pop_ready & circ_pop_valid;
  assign nonbypass_space_available = ~staged_items_r[1] | pop_beat;
  assign nonbypass_items_not_staged = {1'h0, staged_items_r} < items_r;
  assign add_45 = items_r + {staged_zero, push_beat};
  assign nonbypass_read_issue = nonbypass_space_available & nonbypass_items_not_staged;
  assign ult_78 = items_r < 3'h5;
  assign items_next_c = add_45 - {staged_zero, pop_beat};
  assign circ_advance_write = ram_rd_data_valid & ~(circ_ptr_match & ~circ_maybe_full_r & pop_ready);
  assign circ_advance_read = ~(circ_ptr_match & ~circ_maybe_full_r) & pop_ready;
  assign __xlsynth_assert_0_items_in_range_enabled = rst | ult_78;
  assign ult_79 = items_next_c < 3'h5;
  assign count_depth = 3'h4;
  assign count_zero = 3'h0;
  assign add_56 = staged_items_r + {1'h0, nonbypass_read_issue};
  assign eq_59 = circ_advance_write == circ_advance_read;
  assign __xlsynth_assert_1_items_next_in_range_enabled = rst | ult_79;
  assign circ_empty = ~(~circ_ptr_match | circ_maybe_full_r);
  assign circ_read_data = circ_read_ptr_r ? circ_mem1_r : circ_mem0_r;
  assign or_68 = push_beat | pop_beat;
  assign full_next_c = items_next_c == count_depth;
  assign empty_next_c = items_next_c == count_zero;
  assign write_addr_next = write_addr_r + 2'h1;
  assign read_addr_next = read_addr_r + 2'h1;
  assign staged_items_next = add_56 - {1'h0, pop_beat};
  assign or_72 = nonbypass_read_issue | pop_beat;
  assign circ_maybe_full_next = eq_59 ? circ_maybe_full_r : ram_rd_data_valid;
  assign __xlsynth_assert_2_items_plus_slots_enabled = rst | 1'h1;
  assign __xlsynth_not_reset = ~rst;
  assign and_81 = circ_pop_valid & ~pop_ready;
  assign push_ready_c = ~full_r;
  assign circ_pop_data = circ_empty ? ram_rd_data : circ_read_data;
  assign slots_c = count_depth - items_r;
  assign slots_next_c = count_depth - items_next_c;
  assign and_73 = circ_advance_write & ~circ_write_ptr_r;
  assign and_74 = circ_advance_write & circ_write_ptr_r;
  assign items_r_reset_mux = rst ? count_zero : items_next_c;
  assign items_r_load_enable = rst | or_68;
  assign full_r_reset_mux = rst ? 1'h0 : full_next_c;
  assign full_r_load_enable = rst | or_68;
  assign empty_r_reset_mux = rst ? 1'h1 : empty_next_c;
  assign empty_r_load_enable = rst | or_68;
  assign write_addr_r_reset_mux = rst ? staged_zero : write_addr_next;
  assign write_addr_r_load_enable = rst | push_beat;
  assign read_addr_r_reset_mux = rst ? staged_zero : read_addr_next;
  assign read_addr_r_load_enable = rst | nonbypass_read_issue;
  assign staged_items_r_reset_mux = rst ? staged_zero : staged_items_next;
  assign staged_items_r_load_enable = rst | or_72;
  assign circ_read_ptr_r_reset_mux = rst ? 1'h0 : ~circ_read_ptr_r;
  assign circ_read_ptr_r_load_enable = rst | circ_advance_read;
  assign circ_write_ptr_r_reset_mux = rst ? 1'h0 : ~circ_write_ptr_r;
  assign circ_write_ptr_r_load_enable = rst | circ_advance_write;
  assign circ_maybe_full_r_reset_mux = rst ? 1'h0 : circ_maybe_full_next;
  assign circ_maybe_full_r_load_enable = rst | ~eq_59;
  assign __xlsynth_assert_3_full_backpressures_push_enabled = rst | 1'h1;
  assign __xlsynth_cover_0_full_enabled = __xlsynth_not_reset & full_r;
  assign __xlsynth_cover_1_pop_backpressure_enabled = __xlsynth_not_reset & and_81;
  always_ff @ (posedge clk) begin
    items_r <= items_r_load_enable ? items_r_reset_mux : items_r;
    full_r <= full_r_load_enable ? full_r_reset_mux : full_r;
    empty_r <= empty_r_load_enable ? empty_r_reset_mux : empty_r;
    write_addr_r <= write_addr_r_load_enable ? write_addr_r_reset_mux : write_addr_r;
    read_addr_r <= read_addr_r_load_enable ? read_addr_r_reset_mux : read_addr_r;
    staged_items_r <= staged_items_r_load_enable ? staged_items_r_reset_mux : staged_items_r;
    circ_mem0_r <= and_73 ? ram_rd_data : circ_mem0_r;
    circ_mem1_r <= and_74 ? ram_rd_data : circ_mem1_r;
    circ_read_ptr_r <= circ_read_ptr_r_load_enable ? circ_read_ptr_r_reset_mux : circ_read_ptr_r;
    circ_write_ptr_r <= circ_write_ptr_r_load_enable ? circ_write_ptr_r_reset_mux : circ_write_ptr_r;
    circ_maybe_full_r <= circ_maybe_full_r_load_enable ? circ_maybe_full_r_reset_mux : circ_maybe_full_r;
  end
  __xlsynth_cover_0_full: cover property (@(posedge clk) __xlsynth_cover_0_full_enabled);
  __xlsynth_cover_1_pop_backpressure: cover property (@(posedge clk) __xlsynth_cover_1_pop_backpressure_enabled);
  assign push_ready = push_ready_c;
  assign pop_valid = circ_pop_valid;
  assign pop_data = circ_pop_data;
  assign full = full_r;
  assign full_next = full_next_c;
  assign slots = slots_c;
  assign slots_next = slots_next_c;
  assign empty = empty_r;
  assign empty_next = empty_next_c;
  assign items = items_r;
  assign items_next = items_next_c;
  assign ram_wr_valid = push_beat;
  assign ram_wr_addr = write_addr_r;
  assign ram_wr_data = push_data;
  assign ram_rd_addr_valid = nonbypass_read_issue;
  assign ram_rd_addr = read_addr_r;
  `ifdef ASSERT_ON
  __xlsynth_assert_0_items_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_0_items_in_range_enabled))) __xlsynth_assert_0_items_in_range_enabled) else $fatal(0, "items_in_range");
  __xlsynth_assert_1_items_next_in_range: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_1_items_next_in_range_enabled))) __xlsynth_assert_1_items_next_in_range_enabled) else $fatal(0, "items_next_in_range");
  __xlsynth_assert_2_items_plus_slots: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_2_items_plus_slots_enabled))) __xlsynth_assert_2_items_plus_slots_enabled) else $fatal(0, "items_plus_slots");
  __xlsynth_assert_3_full_backpressures_push: assert property (@(posedge clk) disable iff ($sampled(rst !== 1'h0 || $isunknown(__xlsynth_assert_3_full_backpressures_push_enabled))) __xlsynth_assert_3_full_backpressures_push_enabled) else $fatal(0, "full_backpressures_push");
  `endif  // ASSERT_ON
endmodule
