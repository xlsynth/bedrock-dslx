// SPDX-License-Identifier: Apache-2.0

module lec_top(
  input logic clk,
  input logic rst,
  output logic push_ready,
  input logic push_valid,
  input logic [@WIDTH@-1:0] push_data,
  input logic pop_ready,
  output logic pop_valid,
  output logic [@WIDTH@-1:0] pop_data,
  output logic full,
  output logic full_next,
  output logic [2:0] slots,
  output logic [2:0] slots_next,
  output logic empty,
  output logic empty_next,
  output logic [2:0] items,
  output logic [2:0] items_next,
  output logic ram_wr_valid,
  output logic [1:0] ram_wr_addr,
  output logic [@WIDTH@-1:0] ram_wr_data,
  output logic ram_rd_addr_valid,
  output logic [1:0] ram_rd_addr,
  input logic [@WIDTH@-1:0] ram_rd_data,

  // These auxiliary outputs are proof obligations. They expose the state
  // correspondence between structurally different staging-buffer encodings.
  output logic [1:0] lemma_write_addr,
  output logic [1:0] lemma_read_addr,
  output logic [1:0] lemma_staged_items,
  output logic lemma_buffer_valid,
  output logic [@WIDTH@-1:0] lemma_buffer_data,
  output logic lemma_pop_reg_valid,
  output logic [@WIDTH@-1:0] lemma_pop_reg_data,
  output logic [1:0] lemma_circ_read_ptr,
  output logic [1:0] lemma_circ_write_ptr,
  output logic lemma_circ_maybe_full,
  output logic [@WIDTH@-1:0] lemma_circ_mem0,
  output logic [@WIDTH@-1:0] lemma_circ_mem1
);
  logic started = 1'b0;
  logic contract_active = 1'b1;
  logic raw_push_ready;
  logic raw_pop_valid;
  logic [@WIDTH@-1:0] raw_pop_data;
  logic raw_full;
  logic raw_full_next;
  logic [2:0] raw_slots;
  logic [2:0] raw_slots_next;
  logic raw_empty;
  logic raw_empty_next;
  logic [2:0] raw_items;
  logic [2:0] raw_items_next;
  logic raw_ram_wr_valid;
  logic [1:0] raw_ram_wr_addr;
  logic [@WIDTH@-1:0] raw_ram_wr_data;
  logic raw_ram_rd_addr_valid;
  logic [1:0] raw_ram_rd_addr;
  wire visible = started && contract_active;

  // The environment contract requires synchronous reset on the first sampled
  // cycle. It supplies the configured RAM response-valid latency; response
  // data remains arbitrary and identical on the two sides of the proof.
  always_ff @(posedge clk) begin
    if (!started) begin
      started <= 1'b1;
      contract_active <= rst;
    end
  end

  @RAM_RESPONSE_LOGIC@

  @DUT_MODULE@ @DUT_PARAMETERS@ dut (
    .clk, .rst, .push_ready(raw_push_ready), .push_valid, .push_data,
    .pop_ready, .pop_valid(raw_pop_valid), .pop_data(raw_pop_data),
    .full(raw_full), .full_next(raw_full_next),
    .slots(raw_slots), .slots_next(raw_slots_next),
    .empty(raw_empty), .empty_next(raw_empty_next),
    .items(raw_items), .items_next(raw_items_next),
    .ram_wr_valid(raw_ram_wr_valid), .ram_wr_addr(raw_ram_wr_addr),
    .ram_wr_data(raw_ram_wr_data),
    .ram_rd_addr_valid(raw_ram_rd_addr_valid),
    .ram_rd_addr(raw_ram_rd_addr),
    .ram_rd_data_valid(dut_ram_rd_data_valid), .ram_rd_data);

  assign push_ready = visible ? raw_push_ready : 1'b0;
  assign pop_valid = visible ? raw_pop_valid : 1'b0;
  assign pop_data = pop_valid ? raw_pop_data : '0;
  assign full = visible ? raw_full : 1'b0;
  assign full_next = visible ? raw_full_next : 1'b0;
  assign slots = visible ? raw_slots : '0;
  assign slots_next = visible ? raw_slots_next : '0;
  assign empty = visible ? raw_empty : 1'b0;
  assign empty_next = visible ? raw_empty_next : 1'b0;
  assign items = visible ? raw_items : '0;
  assign items_next = visible ? raw_items_next : '0;
  assign ram_wr_valid = visible ? raw_ram_wr_valid : 1'b0;
  assign ram_wr_addr = ram_wr_valid ? raw_ram_wr_addr : '0;
  assign ram_wr_data = ram_wr_valid ? raw_ram_wr_data : '0;
  assign ram_rd_addr_valid = visible ? raw_ram_rd_addr_valid : 1'b0;
  assign ram_rd_addr = ram_rd_addr_valid ? raw_ram_rd_addr : '0;

  assign lemma_write_addr = visible ? raw_ram_wr_addr : '0;
  assign lemma_read_addr = visible ? raw_ram_rd_addr : '0;
  @FIFO_LEMMA_LOGIC@
endmodule
