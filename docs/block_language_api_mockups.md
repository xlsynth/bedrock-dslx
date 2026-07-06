# Bedrock DSLX Block API Mockups

These interface-first declarations freeze the functional parameter and port
requirements for the DSLX Block Language MVP. They were transcribed from the
public module headers on the `bedrock-rtl` main branch before compiler
implementation began.

Verification-only enable parameters are intentionally tracked in
`block_language_porting_notes.md` instead of being part of these functional
interfaces. Width helpers referenced in port types are constexpr DSLX
functions declared or imported before the corresponding block.

## `br_arb_lru`

```dslx
pub block br_arb_lru<
  NUM_REQUESTERS: u32 = {u32:1},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input enable_priority_update: bool,
  input request: uN[NUM_REQUESTERS],
  output grant: uN[NUM_REQUESTERS],
) { /* body deferred */ }
```

## `br_counter`

```dslx
pub block br_counter<
  MAX_VALUE_WIDTH: u32 = {u32:32},
  MAX_CHANGE_WIDTH: u32 = {u32:32},
  MAX_VALUE: uN[MAX_VALUE_WIDTH] = {uN[MAX_VALUE_WIDTH]:1},
  MAX_CHANGE: uN[MAX_CHANGE_WIDTH] = {uN[MAX_CHANGE_WIDTH]:1},
  MAX_INCREMENT: uN[MAX_CHANGE_WIDTH] = {MAX_CHANGE},
  MAX_DECREMENT: uN[MAX_CHANGE_WIDTH] = {MAX_CHANGE},
  ENABLE_WRAP: bool = {true},
  ENABLE_REINIT_AND_CHANGE: bool = {true},
  ENABLE_SATURATE: bool = {false},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input reinit: bool,
  input initial_value: uN[clog2_value_plus_one(MAX_VALUE)],
  input incr_valid: bool,
  input incr: uN[clog2_value_plus_one(MAX_CHANGE)],
  input decr_valid: bool,
  input decr: uN[clog2_value_plus_one(MAX_CHANGE)],
  output value: uN[clog2_value_plus_one(MAX_VALUE)],
  output value_next: uN[clog2_value_plus_one(MAX_VALUE)],
) { /* body deferred */ }
```

## `br_flow_reg_fwd`

```dslx
pub block br_flow_reg_fwd<WIDTH: u32 = {u32:1}>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  output push_ready: bool,
  input push_valid: bool,
  input push_data: uN[WIDTH],
  input pop_ready: bool,
  output pop_valid: bool,
  output pop_data: uN[WIDTH],
) { /* body deferred */ }
```

## `br_flow_reg_rev`

```dslx
pub block br_flow_reg_rev<WIDTH: u32 = {u32:1}>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  output push_ready: bool,
  input push_valid: bool,
  input push_data: uN[WIDTH],
  input pop_ready: bool,
  output pop_valid: bool,
  output pop_data: uN[WIDTH],
) { /* body deferred */ }
```

## `br_flow_mux_lru`

```dslx
pub block br_flow_mux_lru<
  NUM_FLOWS: u32 = {u32:1},
  WIDTH: u32 = {u32:1},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  output push_ready: uN[NUM_FLOWS],
  input push_valid: uN[NUM_FLOWS],
  input push_data: uN[WIDTH][NUM_FLOWS],
  input pop_ready: bool,
  output pop_valid_unstable: bool,
  output pop_data_unstable: uN[WIDTH],
) { /* body deferred */ }
```

## `br_ecc_secded_encoder`

```dslx
pub block br_ecc_secded_encoder<
  DATA_WIDTH: u32 = {u32:4},
  REGISTER_INPUTS: bool = {false},
  REGISTER_OUTPUTS: bool = {false},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input data_valid: bool,
  input data: uN[DATA_WIDTH],
  output enc_valid: bool,
  output enc_data: uN[DATA_WIDTH],
  output enc_parity: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output enc_codeword: uN[br_ecc_secded::get_codeword_width(DATA_WIDTH)],
) { /* body deferred */ }
```

## `br_ecc_secded_decoder`

```dslx
pub block br_ecc_secded_decoder<
  DATA_WIDTH: u32 = {u32:4},
  REGISTER_INPUTS: bool = {false},
  REGISTER_SYNDROME: bool = {false},
  REGISTER_OUTPUTS: bool = {false},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,
  input rcv_valid: bool,
  input rcv_data: uN[DATA_WIDTH],
  input rcv_parity: uN[br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output dec_valid: bool,
  output dec_codeword:
      uN[DATA_WIDTH + br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output dec_error_ce: bool,
  output dec_error_due: bool,
  output dec_error_syndrome:
      uN[br_ecc_secded::get_parity_width(DATA_WIDTH)],
  output dec_data: uN[DATA_WIDTH],
) { /* body deferred */ }
```

## `br_fifo_ctrl_1r1w`

```dslx
pub block br_fifo_ctrl_1r1w<
  DEPTH: u32 = {u32:2},
  WIDTH: u32 = {u32:1},
  ENABLE_BYPASS: bool = {true},
  REGISTER_POP_OUTPUTS: bool = {false},
  RAM_READ_LATENCY: u32 = {u32:0},
  RAM_DEPTH: u32 = {DEPTH},
>(
  input clk: clock,
  input rst: reset<active_high, sync>,

  output push_ready: bool,
  input push_valid: bool,
  input push_data: uN[WIDTH],

  input pop_ready: bool,
  output pop_valid: bool,
  output pop_data: uN[WIDTH],

  output full: bool,
  output full_next: bool,
  output slots: uN[br_math::clog2(DEPTH + u32:1)],
  output slots_next: uN[br_math::clog2(DEPTH + u32:1)],

  output empty: bool,
  output empty_next: bool,
  output items: uN[br_math::clog2(DEPTH + u32:1)],
  output items_next: uN[br_math::clog2(DEPTH + u32:1)],

  output ram_wr_valid: bool,
  output ram_wr_addr: uN[br_math::clamped_clog2(RAM_DEPTH)],
  output ram_wr_data: uN[WIDTH],
  output ram_rd_addr_valid: bool,
  output ram_rd_addr: uN[br_math::clamped_clog2(RAM_DEPTH)],
  input ram_rd_data_valid: bool,
  input ram_rd_data: uN[WIDTH],
) { /* body deferred */ }
```
