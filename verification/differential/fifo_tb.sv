// SPDX-License-Identifier: Apache-2.0

`timescale 1ns/1ps

module tb;
  localparam int DEPTH = @DEPTH@;
  localparam int WIDTH = @WIDTH@;
  localparam int ENABLE_BYPASS = @ENABLE_BYPASS@;
  localparam int REGISTER_POP_OUTPUTS = @REGISTER_POP_OUTPUTS@;
  localparam int RAM_READ_LATENCY = @RAM_READ_LATENCY@;
  localparam int RAM_DEPTH = @RAM_DEPTH@;
  localparam int ADDR_WIDTH = 2;
  localparam int COUNT_WIDTH = 3;

  logic clk = 1'b0;
  logic rst = 1'b1;
  logic gold_push_ready, gate_push_ready, push_valid;
  logic [WIDTH-1:0] push_data;
  logic pop_ready, gold_pop_valid, gate_pop_valid;
  logic [WIDTH-1:0] gold_pop_data, gate_pop_data;
  logic gold_full, gate_full, gold_full_next, gate_full_next;
  logic [COUNT_WIDTH-1:0] gold_slots, gate_slots;
  logic [COUNT_WIDTH-1:0] gold_slots_next, gate_slots_next;
  logic gold_empty, gate_empty, gold_empty_next, gate_empty_next;
  logic [COUNT_WIDTH-1:0] gold_items, gate_items;
  logic [COUNT_WIDTH-1:0] gold_items_next, gate_items_next;
  logic gold_wr_valid, gate_wr_valid;
  logic [ADDR_WIDTH-1:0] gold_wr_addr, gate_wr_addr;
  logic [WIDTH-1:0] gold_wr_data, gate_wr_data;
  logic gold_rd_valid, gate_rd_valid;
  logic [ADDR_WIDTH-1:0] gold_rd_addr, gate_rd_addr;
  logic [WIDTH-1:0] gold_mem [0:RAM_DEPTH-1];
  logic [WIDTH-1:0] gate_mem [0:RAM_DEPTH-1];
  logic gold_resp_valid_r = 1'b0, gate_resp_valid_r = 1'b0;
  logic [WIDTH-1:0] gold_resp_data_r = '0, gate_resp_data_r = '0;
  wire gold_resp_valid =
      RAM_READ_LATENCY == 0 ? gold_rd_valid : gold_resp_valid_r;
  wire gate_resp_valid =
      RAM_READ_LATENCY == 0 ? gate_rd_valid : gate_resp_valid_r;
  wire [WIDTH-1:0] gold_resp_data =
      RAM_READ_LATENCY == 0 ? gold_mem[gold_rd_addr] : gold_resp_data_r;
  wire [WIDTH-1:0] gate_resp_data =
      RAM_READ_LATENCY == 0 ? gate_mem[gate_rd_addr] : gate_resp_data_r;
  logic [63:0] random_value;
  integer seed;
  integer cycles;
  integer cycle;
  integer ignored_random;
  integer ram_index;

  always #5 clk = ~clk;

  function automatic logic [63:0] random64();
    random64 = {$urandom(), $urandom()};
  endfunction

  `define CHECK_EQ(label, gold, gate) \
    if ((gold) !== (gate)) begin \
      $display("FUZZ_MISMATCH config=@CONFIG@ seed=%0d cycle=%0d signal=%s gold=%0h gate=%0h", seed, cycle, label, gold, gate); \
      $fatal(1); \
    end

  initial begin
    for (ram_index = 0; ram_index < RAM_DEPTH; ram_index = ram_index + 1) begin
      gold_mem[ram_index] = (ram_index * 8'h31) ^ 8'ha5;
      gate_mem[ram_index] = (ram_index * 8'h31) ^ 8'ha5;
    end
  end

  always_ff @(posedge clk) begin
    if (rst) begin
      gold_resp_valid_r <= 1'b0;
      gate_resp_valid_r <= 1'b0;
    end else begin
      if (gold_wr_valid) gold_mem[gold_wr_addr] <= gold_wr_data;
      if (gate_wr_valid) gate_mem[gate_wr_addr] <= gate_wr_data;
      if (RAM_READ_LATENCY == 1) begin
        gold_resp_valid_r <= gold_rd_valid;
        gate_resp_valid_r <= gate_rd_valid;
        if (gold_rd_valid) gold_resp_data_r <= gold_mem[gold_rd_addr];
        if (gate_rd_valid) gate_resp_data_r <= gate_mem[gate_rd_addr];
      end
    end
  end

  br_fifo_ctrl_1r1w #(
    .Depth(DEPTH), .Width(WIDTH), .EnableBypass(ENABLE_BYPASS),
    .RegisterPopOutputs(REGISTER_POP_OUTPUTS),
    .RamReadLatency(RAM_READ_LATENCY), .RamDepth(RAM_DEPTH),
    .EnableAssertFinalNotValid(0)
  ) gold_dut (
    .clk, .rst, .push_ready(gold_push_ready), .push_valid, .push_data,
    .pop_ready, .pop_valid(gold_pop_valid), .pop_data(gold_pop_data),
    .full(gold_full), .full_next(gold_full_next),
    .slots(gold_slots), .slots_next(gold_slots_next),
    .empty(gold_empty), .empty_next(gold_empty_next),
    .items(gold_items), .items_next(gold_items_next),
    .ram_wr_valid(gold_wr_valid), .ram_wr_addr(gold_wr_addr),
    .ram_wr_data(gold_wr_data), .ram_rd_addr_valid(gold_rd_valid),
    .ram_rd_addr(gold_rd_addr), .ram_rd_data_valid(gold_resp_valid),
    .ram_rd_data(gold_resp_data));
  @GATE_MODULE@ gate_dut (
    .clk, .rst, .push_ready(gate_push_ready), .push_valid, .push_data,
    .pop_ready, .pop_valid(gate_pop_valid), .pop_data(gate_pop_data),
    .full(gate_full), .full_next(gate_full_next),
    .slots(gate_slots), .slots_next(gate_slots_next),
    .empty(gate_empty), .empty_next(gate_empty_next),
    .items(gate_items), .items_next(gate_items_next),
    .ram_wr_valid(gate_wr_valid), .ram_wr_addr(gate_wr_addr),
    .ram_wr_data(gate_wr_data), .ram_rd_addr_valid(gate_rd_valid),
    .ram_rd_addr(gate_rd_addr), .ram_rd_data_valid(gate_resp_valid),
    .ram_rd_data(gate_resp_data));

  initial begin
    push_valid = 1'b0;
    push_data = '0;
    pop_ready = 1'b0;
    if (!$value$plusargs("seed=%d", seed)) seed = 1;
    if (!$value$plusargs("cycles=%d", cycles)) cycles = 500;
    ignored_random = $urandom(seed);
    for (cycle = -2; cycle < cycles; cycle = cycle + 1) begin
      @(negedge clk);
      rst = cycle < 0;
      random_value = random64();
      if (rst) begin
        push_valid = 1'b0;
        push_data = '0;
        pop_ready = 1'b0;
      end else begin
        if (!push_valid || (gold_push_ready && gate_push_ready)) begin
          push_valid = random_value[0];
          push_data = random_value[WIDTH:1];
        end
        pop_ready = random_value[32];
      end
      @(posedge clk);
      #1;
      `CHECK_EQ("push_ready", gold_push_ready, gate_push_ready)
      `CHECK_EQ("pop_valid", gold_pop_valid, gate_pop_valid)
      if (gold_pop_valid) `CHECK_EQ("pop_data", gold_pop_data, gate_pop_data)
      `CHECK_EQ("full", gold_full, gate_full)
      `CHECK_EQ("full_next", gold_full_next, gate_full_next)
      `CHECK_EQ("slots", gold_slots, gate_slots)
      `CHECK_EQ("slots_next", gold_slots_next, gate_slots_next)
      `CHECK_EQ("empty", gold_empty, gate_empty)
      `CHECK_EQ("empty_next", gold_empty_next, gate_empty_next)
      `CHECK_EQ("items", gold_items, gate_items)
      `CHECK_EQ("items_next", gold_items_next, gate_items_next)
      `CHECK_EQ("ram_wr_valid", gold_wr_valid, gate_wr_valid)
      if (gold_wr_valid) begin
        `CHECK_EQ("ram_wr_addr", gold_wr_addr, gate_wr_addr)
        `CHECK_EQ("ram_wr_data", gold_wr_data, gate_wr_data)
      end
      `CHECK_EQ("ram_rd_addr_valid", gold_rd_valid, gate_rd_valid)
      if (gold_rd_valid) `CHECK_EQ("ram_rd_addr", gold_rd_addr, gate_rd_addr)
    end
    $display("FUZZ_PASS config=@CONFIG@ seed=%0d cycles=%0d", seed, cycles);
    $finish;
  end
endmodule
