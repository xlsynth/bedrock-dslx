#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

if [[ -z "${XLSYNTH_DRIVER:-}" ]]; then
  echo "Set XLSYNTH_DRIVER=/path/to/xlsynth-driver" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${BLOCK_GOLDEN_OUT:-${ROOT}/generated}"
mkdir -p "${OUT}"

if [[ "${GENERATE_SV:-0}" == "1" && -z "${XLSYNTH_TOOLCHAIN:-}" ]]; then
  echo "Set XLSYNTH_TOOLCHAIN=/path/to/xlsynth-toolchain.toml for SystemVerilog" >&2
  exit 2
fi

normalize_ir_paths() {
  sed -E \
    -e "s#\"${ROOT}/#\"#g" \
    -e 's#"[^\"]*/xls/dslx/stdlib/#"dslx_stdlib/#g'
}

compile() {
  local stem="$1"
  local source="$2"
  shift 2
  "${XLSYNTH_DRIVER}" dslx-block2ir \
    --dslx_input_file="${ROOT}/${source}" \
    --dslx_path="${ROOT}" \
    "$@" | normalize_ir_paths > "${OUT}/${stem}.ir"
  if [[ "${GENERATE_SV:-0}" == "1" ]]; then
    "${XLSYNTH_DRIVER}" --toolchain="${XLSYNTH_TOOLCHAIN}" dslx-block2sv \
      --dslx_input_file="${ROOT}/${source}" \
      --dslx_path="${ROOT}" \
      "$@" > "${OUT}/${stem}.sv"
  fi
}

compile br_arb_lru_n1 lib/arb/br_arb_lru.x --param=NUM_REQUESTERS=u32:1
compile br_arb_lru_n4 lib/arb/br_arb_lru.x --param=NUM_REQUESTERS=u32:4

compile br_counter_pow2_wrap lib/counter/br_counter.x \
  --param=MAX_VALUE_WIDTH=u32:8 --param=MAX_CHANGE_WIDTH=u32:8 \
  --param=MAX_VALUE=u8:15 --param=MAX_CHANGE=u8:3 \
  --param=MAX_INCREMENT=u8:3 --param=MAX_DECREMENT=u8:3
compile br_counter_nonpow2_wrap lib/counter/br_counter.x \
  --param=MAX_VALUE_WIDTH=u32:8 --param=MAX_CHANGE_WIDTH=u32:8 \
  --param=MAX_VALUE=u8:9 --param=MAX_CHANGE=u8:3 \
  --param=MAX_INCREMENT=u8:3 --param=MAX_DECREMENT=u8:3
compile br_counter_saturate lib/counter/br_counter.x \
  --param=MAX_VALUE_WIDTH=u32:8 --param=MAX_CHANGE_WIDTH=u32:8 \
  --param=MAX_VALUE=u8:9 --param=MAX_CHANGE=u8:3 \
  --param=MAX_INCREMENT=u8:3 --param=MAX_DECREMENT=u8:3 \
  --param=ENABLE_WRAP=false --param=ENABLE_SATURATE=true
compile br_counter_reinit_only lib/counter/br_counter.x \
  --param=MAX_VALUE_WIDTH=u32:8 --param=MAX_CHANGE_WIDTH=u32:8 \
  --param=MAX_VALUE=u8:9 --param=MAX_CHANGE=u8:3 \
  --param=MAX_INCREMENT=u8:3 --param=MAX_DECREMENT=u8:3 \
  --param=ENABLE_REINIT_AND_CHANGE=false

for width in 1 8; do
  compile "br_flow_reg_fwd_w${width}" lib/flow/br_flow_reg_fwd.x \
    --param=WIDTH="u32:${width}"
  compile "br_flow_reg_rev_w${width}" lib/flow/br_flow_reg_rev.x \
    --param=WIDTH="u32:${width}"
done
compile br_flow_mux_lru_1x1 lib/flow/br_flow_mux_lru.x \
  --param=NUM_FLOWS=u32:1 --param=WIDTH=u32:1
compile br_flow_mux_lru_4x8 lib/flow/br_flow_mux_lru.x \
  --param=NUM_FLOWS=u32:4 --param=WIDTH=u32:8

for width in 4 8; do
  compile "br_ecc_secded_encoder_w${width}_00" lib/ecc/br_ecc_secded_encoder.x \
    --param=DATA_WIDTH="u32:${width}"
  compile "br_ecc_secded_encoder_w${width}_11" lib/ecc/br_ecc_secded_encoder.x \
    --param=DATA_WIDTH="u32:${width}" \
    --param=REGISTER_INPUTS=true --param=REGISTER_OUTPUTS=true
  for config in 000 010 111; do
    input=false
    syndrome=false
    output=false
    [[ "${config:0:1}" == "1" ]] && input=true
    [[ "${config:1:1}" == "1" ]] && syndrome=true
    [[ "${config:2:1}" == "1" ]] && output=true
    compile "br_ecc_secded_decoder_w${width}_${config}" lib/ecc/br_ecc_secded_decoder.x \
      --param=DATA_WIDTH="u32:${width}" \
      --param=REGISTER_INPUTS="${input}" \
      --param=REGISTER_SYNDROME="${syndrome}" \
      --param=REGISTER_OUTPUTS="${output}"
  done
done

compile br_fifo_ctrl_bypass_zero_latency lib/fifo/br_fifo_ctrl_1r1w.x \
  --param=DEPTH=u32:4 --param=WIDTH=u32:8 --param=RAM_DEPTH=u32:4
compile br_fifo_ctrl_bypass_registered_latency1 lib/fifo/br_fifo_ctrl_1r1w.x \
  --param=DEPTH=u32:4 --param=WIDTH=u32:8 --param=RAM_DEPTH=u32:4 \
  --param=REGISTER_POP_OUTPUTS=true --param=RAM_READ_LATENCY=u32:1
compile br_fifo_ctrl_nonbypass_latency1 lib/fifo/br_fifo_ctrl_1r1w.x \
  --param=DEPTH=u32:4 --param=WIDTH=u32:8 --param=RAM_DEPTH=u32:4 \
  --param=ENABLE_BYPASS=false --param=RAM_READ_LATENCY=u32:1
