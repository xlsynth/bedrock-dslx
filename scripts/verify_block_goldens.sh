#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

if [[ -z "${XLSYNTH_DRIVER:-}" ]]; then
  echo "Set XLSYNTH_DRIVER=/path/to/xlsynth-driver" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

expect_compile_failure() {
  local label="$1"
  local source="$2"
  shift 2
  if "${XLSYNTH_DRIVER}" dslx-block2ir \
      --dslx_input_file="${ROOT}/${source}" \
      --dslx_path="${ROOT}" "$@" \
      > "${TMP}/${label}.ir" 2> "${TMP}/${label}.err"; then
    echo "Expected ${label} to be rejected" >&2
    exit 1
  fi
  grep -q "const_assert! failure" "${TMP}/${label}.err"
}

ir_count=0
for ir in "${ROOT}"/generated/*.ir; do
  name="$(basename "${ir}")"
  "${XLSYNTH_DRIVER}" ir-round-trip "${ir}" \
    --preserve-block-port-order=true > "${TMP}/${name}"
  cmp "${ir}" "${TMP}/${name}"
  ir_count=$((ir_count + 1))
done

if [[ "${ir_count}" -ne 25 ]]; then
  echo "Expected 25 Block IR goldens, found ${ir_count}" >&2
  exit 1
fi

expect_compile_failure unsupported_decoder_width \
  lib/ecc/br_ecc_secded_decoder.x --param=DATA_WIDTH=u32:9
expect_compile_failure counter_zero_max_value \
  lib/counter/br_counter.x --param=MAX_VALUE=u32:0
expect_compile_failure counter_change_exceeds_value \
  lib/counter/br_counter.x --param=MAX_VALUE=u32:3 --param=MAX_CHANGE=u32:4
expect_compile_failure counter_zero_max_increment \
  lib/counter/br_counter.x --param=MAX_INCREMENT=u32:0
expect_compile_failure counter_increment_exceeds_change \
  lib/counter/br_counter.x --param=MAX_CHANGE=u32:2 --param=MAX_INCREMENT=u32:3
expect_compile_failure counter_zero_max_decrement \
  lib/counter/br_counter.x --param=MAX_DECREMENT=u32:0
expect_compile_failure counter_decrement_exceeds_change \
  lib/counter/br_counter.x --param=MAX_CHANGE=u32:2 --param=MAX_DECREMENT=u32:3
expect_compile_failure counter_wrap_and_saturate \
  lib/counter/br_counter.x --param=ENABLE_WRAP=true --param=ENABLE_SATURATE=true
"${XLSYNTH_DRIVER}" dslx-block2ir \
  --dslx_input_file="${ROOT}/lib/counter/br_counter.x" \
  --dslx_path="${ROOT}" \
  --param=MAX_VALUE_WIDTH=u32:64 --param=MAX_CHANGE_WIDTH=u32:64 \
  --param=MAX_VALUE=u64:4294967296 --param=MAX_CHANGE=u64:1 \
  --param=MAX_INCREMENT=u64:1 --param=MAX_DECREMENT=u64:1 \
  > "${TMP}/counter_wide.ir"
grep -q 'initial_value: bits\[33\]' "${TMP}/counter_wide.ir"
expect_compile_failure fifo_depth_too_small \
  lib/fifo/br_fifo_ctrl_1r1w.x --param=DEPTH=u32:1
expect_compile_failure fifo_width_too_small \
  lib/fifo/br_fifo_ctrl_1r1w.x --param=WIDTH=u32:0
expect_compile_failure unsupported_fifo_mode \
  lib/fifo/br_fifo_ctrl_1r1w.x \
  --param=DEPTH=u32:4 --param=WIDTH=u32:8 --param=RAM_DEPTH=u32:4 \
  --param=ENABLE_BYPASS=true --param=REGISTER_POP_OUTPUTS=false \
  --param=RAM_READ_LATENCY=u32:1
expect_compile_failure fifo_nonbypass_ram_too_shallow \
  lib/fifo/br_fifo_ctrl_1r1w.x \
  --param=DEPTH=u32:4 --param=WIDTH=u32:8 --param=RAM_DEPTH=u32:3 \
  --param=ENABLE_BYPASS=false --param=RAM_READ_LATENCY=u32:1
expect_compile_failure fifo_bypass_ram_too_shallow \
  lib/fifo/br_fifo_ctrl_1r1w.x \
  --param=DEPTH=u32:4 --param=WIDTH=u32:8 --param=RAM_DEPTH=u32:1 \
  --param=ENABLE_BYPASS=true --param=REGISTER_POP_OUTPUTS=true \
  --param=RAM_READ_LATENCY=u32:1

python3 "${ROOT}/scripts/bedrock_differential_fuzz_test.py"
python3 "${ROOT}/scripts/bedrock_eqy_test.py"

if [[ -n "${SLANG:-}" ]]; then
  sv_count=0
  for sv in "${ROOT}"/generated/*.sv; do
    "${SLANG}" -q "${sv}"
    sv_count=$((sv_count + 1))
  done
  if [[ "${sv_count}" -ne 25 ]]; then
    echo "Expected 25 SystemVerilog goldens, found ${sv_count}" >&2
    exit 1
  fi
fi

if [[ -n "${VERILATOR:-}" ]]; then
  for sv in "${ROOT}"/generated/*.sv; do
    # The block contract retains clock/reset ports even when structural
    # elaboration produces a purely combinational specialization.
    "${VERILATOR}" --lint-only -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL \
      -DASSERT_ON "${sv}"
  done
fi

echo "Verified ${ir_count} deterministic Block IR roundtrips."
