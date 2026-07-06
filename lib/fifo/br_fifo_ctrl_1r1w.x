// SPDX-License-Identifier: Apache-2.0

import lib.br_math as br_math;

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
) {
  const_assert!(DEPTH >= u32:2);
  const_assert!(WIDTH >= u32:1);
  const_assert!(
      (RAM_READ_LATENCY == u32:0 && !REGISTER_POP_OUTPUTS) ||
      (RAM_READ_LATENCY == u32:1 && ENABLE_BYPASS && REGISTER_POP_OUTPUTS) ||
      (RAM_READ_LATENCY == u32:1 && !ENABLE_BYPASS && !REGISTER_POP_OUTPUTS));
  const_assert!(RAM_DEPTH >= if ENABLE_BYPASS {
    if RAM_READ_LATENCY == u32:0 && !REGISTER_POP_OUTPUTS {
      DEPTH
    } else if DEPTH > RAM_READ_LATENCY + u32:1 {
      DEPTH - RAM_READ_LATENCY - u32:1
    } else {
      u32:1
    }
  } else {
    DEPTH
  });

  declreg items_r: uN[br_math::clog2(DEPTH + u32:1)];
  declreg full_r: bool;
  declreg empty_r: bool;
  declreg write_addr_r: uN[br_math::clamped_clog2(RAM_DEPTH)];
  declreg read_addr_r: uN[br_math::clamped_clog2(RAM_DEPTH)];

  if RAM_READ_LATENCY == u32:0 && !REGISTER_POP_OUTPUTS {
    // Zero-latency operation has no internal staging state. These constants
    // keep the shared combinational equations uniform and optimize away.
    let staged_items_r = uN[2]:0;
    let buffer_valid_r = false;
    let buffer_data_r = uN[WIDTH]:0;
    let pop_reg_valid_r = false;
    let pop_reg_data_r = uN[WIDTH]:0;
    let circ_mem0_r = uN[WIDTH]:0;
    let circ_mem1_r = uN[WIDTH]:0;
    let circ_read_ptr_r = false;
    let circ_write_ptr_r = false;
    let circ_maybe_full_r = false;
  } else {
    if RAM_READ_LATENCY == u32:1 && ENABLE_BYPASS && REGISTER_POP_OUTPUTS {
      // Registered bypass uses a one-entry internal buffer followed by a flow
      // register at the public pop interface.
      declreg staged_items_r: uN[2];
      declreg buffer_valid_r: bool;
      declreg buffer_data_r: uN[WIDTH];
      declreg pop_reg_valid_r: bool;
      declreg pop_reg_data_r: uN[WIDTH];
      let circ_mem0_r = uN[WIDTH]:0;
      let circ_mem1_r = uN[WIDTH]:0;
      let circ_read_ptr_r = false;
      let circ_write_ptr_r = false;
      let circ_maybe_full_r = false;
    } else {
      if RAM_READ_LATENCY == u32:1 && !ENABLE_BYPASS && !REGISTER_POP_OUTPUTS {
        // Non-bypass one-cycle reads use the two-entry circular buffer from
        // br_fifo_staging_buffer. A one-bit pointer is equivalent to its
        // two-bit one-hot pointer for this fixed internal depth.
        declreg staged_items_r: uN[2];
        let buffer_valid_r = false;
        let buffer_data_r = uN[WIDTH]:0;
        let pop_reg_valid_r = false;
        let pop_reg_data_r = uN[WIDTH]:0;
        declreg circ_mem0_r: uN[WIDTH];
        declreg circ_mem1_r: uN[WIDTH];
        declreg circ_read_ptr_r: bool;
        declreg circ_write_ptr_r: bool;
        declreg circ_maybe_full_r: bool;
      } else {
        // Unsupported configurations are rejected by const_assert! below.
        // Keep elaboration state-free until that diagnostic is evaluated.
        let staged_items_r = uN[2]:0;
        let buffer_valid_r = false;
        let buffer_data_r = uN[WIDTH]:0;
        let pop_reg_valid_r = false;
        let pop_reg_data_r = uN[WIDTH]:0;
        let circ_mem0_r = uN[WIDTH]:0;
        let circ_mem1_r = uN[WIDTH]:0;
        let circ_read_ptr_r = false;
        let circ_write_ptr_r = false;
        let circ_maybe_full_r = false;
      }
    }
  }

  let count_zero = uN[br_math::clog2(DEPTH + u32:1)]:0;
  let count_depth = DEPTH as uN[br_math::clog2(DEPTH + u32:1)];
  let staged_depth = uN[2]:2;
  if RAM_READ_LATENCY == u32:1 {
    let staged_zero = uN[2]:0;
  }
  let zero_latency_mode = RAM_READ_LATENCY == u32:0 && !REGISTER_POP_OUTPUTS;
  let registered_bypass_mode =
      RAM_READ_LATENCY == u32:1 && ENABLE_BYPASS && REGISTER_POP_OUTPUTS;
  let nonbypass_buffer_mode =
      RAM_READ_LATENCY == u32:1 && !ENABLE_BYPASS && !REGISTER_POP_OUTPUTS;

  let circ_ptr_match = circ_read_ptr_r == circ_write_ptr_r;
  let circ_empty = circ_ptr_match && !circ_maybe_full_r;
  let circ_read_data = if circ_read_ptr_r { circ_mem1_r } else { circ_mem0_r };
  let circ_pop_valid = !circ_empty || ram_rd_data_valid;
  let circ_pop_data = if circ_empty { ram_rd_data } else { circ_read_data };

  let pop_reg_ready = !pop_reg_valid_r || pop_ready;
  let registered_space_available =
      staged_items_r < staged_depth || (pop_ready && pop_reg_valid_r);
  let registered_bypass_ready = registered_space_available &&
      (items_r < (uN[br_math::clog2(DEPTH + u32:1)]:2) ||
       (items_r == (uN[br_math::clog2(DEPTH + u32:1)]:2) && pop_ready));
  let registered_bypass_beat = push_valid && registered_bypass_ready;
  if RAM_READ_LATENCY == u32:1 && ENABLE_BYPASS && REGISTER_POP_OUTPUTS {
    let registered_push_valid = ram_rd_data_valid || registered_bypass_beat;
    let registered_push_data =
        if ram_rd_data_valid { ram_rd_data } else { push_data };
    let registered_internal_valid = buffer_valid_r || registered_push_valid;
    let registered_internal_data =
        if buffer_valid_r { buffer_data_r } else { registered_push_data };
    let registered_buffer_valid_next = if buffer_valid_r {
      registered_push_valid || !pop_reg_ready
    } else {
      (registered_push_valid && !pop_reg_ready) ||
      (ram_rd_data_valid && registered_bypass_beat)
    };
    let registered_buffer_data_next =
        if pop_reg_ready && !buffer_valid_r { push_data } else { registered_push_data };
    let registered_buffer_load =
        registered_buffer_valid_next && (!buffer_valid_r || pop_reg_ready);
  }

  let nonbypass_space_available =
      staged_items_r < staged_depth || (pop_ready && circ_pop_valid);
  let registered_items_not_staged =
      (staged_items_r as uN[br_math::clog2(DEPTH + u32:1)]) < items_r;
  let nonbypass_items_not_staged =
      (staged_items_r as uN[br_math::clog2(DEPTH + u32:1)]) < items_r;
  let registered_read_issue = registered_space_available &&
      registered_items_not_staged && !registered_bypass_ready;
  let nonbypass_read_issue = nonbypass_space_available && nonbypass_items_not_staged;

  let pop_valid_c = if zero_latency_mode {
    if ENABLE_BYPASS { !empty_r || push_valid } else { !empty_r }
  } else if registered_bypass_mode {
    pop_reg_valid_r
  } else {
    circ_pop_valid
  };
  let pop_data_c = if zero_latency_mode {
    if ENABLE_BYPASS && empty_r { push_data } else { ram_rd_data }
  } else if registered_bypass_mode {
    pop_reg_data_r
  } else {
    circ_pop_data
  };
  let pop_beat = pop_ready && pop_valid_c;

  let bypass_ready_c = if zero_latency_mode {
    ENABLE_BYPASS && empty_r && pop_ready
  } else if registered_bypass_mode {
    registered_bypass_ready
  } else {
    false
  };
  let push_ready_c = !full_r;
  let push_beat = push_ready_c && push_valid;
  let ram_wr_valid_c =
      if ENABLE_BYPASS { push_beat && !bypass_ready_c } else { push_beat };

  let items_next_c = items_r +
      (push_beat as uN[br_math::clog2(DEPTH + u32:1)]) -
      (pop_beat as uN[br_math::clog2(DEPTH + u32:1)]);
  let full_next_c = items_next_c == count_depth;
  let empty_next_c = items_next_c == count_zero;
  let slots_c = count_depth - items_r;
  let slots_next_c = count_depth - items_next_c;

  let write_bound =
      (RAM_DEPTH - u32:1) as uN[br_math::clamped_clog2(RAM_DEPTH)];
  let write_addr_next = br_math::increment_wrap(write_addr_r, write_bound);
  let read_bound =
      (RAM_DEPTH - u32:1) as uN[br_math::clamped_clog2(RAM_DEPTH)];
  let read_addr_next = br_math::increment_wrap(read_addr_r, read_bound);
  let ram_rd_addr_valid_c = if zero_latency_mode {
    !empty_r
  } else if registered_bypass_mode {
    registered_read_issue
  } else {
    nonbypass_read_issue
  };
  let read_addr_advance = if zero_latency_mode {
    pop_beat && !empty_r
  } else {
    ram_rd_addr_valid_c
  };

  let staged_items_incr = if registered_bypass_mode {
    registered_read_issue || registered_bypass_beat
  } else if nonbypass_buffer_mode {
    nonbypass_read_issue
  } else {
    false
  };
  if RAM_READ_LATENCY == u32:1 {
    let staged_items_next = staged_items_r +
        (staged_items_incr as uN[2]) - (pop_beat as uN[2]);
  }

  if RAM_READ_LATENCY == u32:1 && ENABLE_BYPASS && REGISTER_POP_OUTPUTS {
    let pop_reg_valid_next =
        if pop_reg_ready { registered_internal_valid } else { pop_reg_valid_r };
    let pop_reg_data_load = pop_reg_ready && registered_internal_valid;
  }

  let circ_advance_write =
      nonbypass_buffer_mode && ram_rd_data_valid && !(circ_empty && pop_ready);
  let circ_advance_read = nonbypass_buffer_mode && !circ_empty && pop_ready;
  if RAM_READ_LATENCY == u32:1 && !ENABLE_BYPASS && !REGISTER_POP_OUTPUTS {
    let circ_maybe_full_next = if circ_advance_write == circ_advance_read {
      circ_maybe_full_r
    } else {
      circ_advance_write
    };
  }

  reg items_r {
    init_value: count_zero,
    en: push_beat || pop_beat,
    next: items_next_c,
  }
  reg full_r {
    init_value: false,
    en: push_beat || pop_beat,
    next: full_next_c,
  }
  reg empty_r {
    init_value: true,
    en: push_beat || pop_beat,
    next: empty_next_c,
  }
  reg write_addr_r {
    init_value: uN[br_math::clamped_clog2(RAM_DEPTH)]:0,
    en: ram_wr_valid_c,
    next: write_addr_next,
  }
  reg read_addr_r {
    init_value: uN[br_math::clamped_clog2(RAM_DEPTH)]:0,
    en: read_addr_advance,
    next: read_addr_next,
  }
  if RAM_READ_LATENCY == u32:1 && ENABLE_BYPASS && REGISTER_POP_OUTPUTS {
    reg staged_items_r {
      init_value: staged_zero,
      en: staged_items_incr || pop_beat,
      next: staged_items_next,
    }
    reg buffer_valid_r {
      init_value: false,
      next: registered_buffer_valid_next,
    }
    reg buffer_data_r {
      en: registered_buffer_load,
      next: registered_buffer_data_next,
    }
    reg pop_reg_valid_r {
      init_value: false,
      en: pop_reg_ready,
      next: pop_reg_valid_next,
    }
    reg pop_reg_data_r {
      en: pop_reg_data_load,
      next: registered_internal_data,
    }
  } else {
    if RAM_READ_LATENCY == u32:1 && !ENABLE_BYPASS && !REGISTER_POP_OUTPUTS {
      reg staged_items_r {
        init_value: staged_zero,
        en: staged_items_incr || pop_beat,
        next: staged_items_next,
      }
      reg circ_mem0_r {
        en: circ_advance_write && !circ_write_ptr_r,
        next: ram_rd_data,
      }
      reg circ_mem1_r {
        en: circ_advance_write && circ_write_ptr_r,
        next: ram_rd_data,
      }
      reg circ_read_ptr_r {
        init_value: false,
        en: circ_advance_read,
        next: !circ_read_ptr_r,
      }
      reg circ_write_ptr_r {
        init_value: false,
        en: circ_advance_write,
        next: !circ_write_ptr_r,
      }
      reg circ_maybe_full_r {
        init_value: false,
        en: circ_advance_write != circ_advance_read,
        next: circ_maybe_full_next,
      }
    }
  }

  assert!(items_r <= count_depth, "items_in_range");
  assert!(items_next_c <= count_depth, "items_next_in_range");
  assert!(items_r + slots_c == count_depth, "items_plus_slots");
  assert!(!full_r || !push_ready_c, "full_backpressures_push");
  cover!(full_r, "full");
  cover!(pop_valid_c && !pop_ready, "pop_backpressure");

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
}
