# Bedrock Block Language Porting Notes

## Interface policy

The public block mockups retain every module port and every parameter that
changes datapath behavior or latency. SystemVerilog `EnableAssert*`,
`EnableCover*`, and final-check parameters configure verification rather than
the functional datapath and are not public block parameters in the MVP.

Supported current-cycle properties will be written directly as block
`assert!` or `cover!` statements. Unsupported properties remain listed here.

## Known verification gaps

- `$past`, `$stable`, implication delays, and other temporal properties are not
  expressible in the current-cycle assertion MVP.
- Final assertions are not supported.
- Known/X checks cannot be represented because DSLX and XLS values are
  two-state.
- Plain Verilog assertion output is outside scope; demonstration output is
  SystemVerilog.

## Port-header comparison

The mockups were checked against these read-only RTL headers on 2026-06-29:

- `arb/rtl/br_arb_lru.sv`
- `counter/rtl/br_counter.sv`
- `flow/rtl/br_flow_reg_fwd.sv`
- `flow/rtl/br_flow_reg_rev.sv`
- `flow/rtl/br_flow_mux_lru.sv`
- `ecc/rtl/br_ecc_secded_encoder.sv`
- `ecc/rtl/br_ecc_secded_decoder.sv`
- `fifo/rtl/br_fifo_ctrl_1r1w.sv`

All functional ports are represented and retain source order.
Hardware-affecting parameters are represented. Verification-only parameters
are deliberately covered by the policy above.

## Implementation notes

All eight block sources are present under `lib/` and compile to verified Block
IR for the representative configurations in the plan.

- `br_flow_reg_fwd` and `br_flow_reg_rev` preserve the RTL ready/valid equations,
  resettable control storage, and non-resettable qualified data storage.
- `br_counter` preserves dynamic reset to `initial_value`, wrap correction,
  saturation, and both reinit/change policies. Its width calculation widens
  parameter values before adding one, so values wider than 32 bits retain the
  RTL's `$clog2` behavior. The RTL's static bounds on maximum value, change,
  increment, and decrement, plus the wrap/saturate exclusion, are enforced at
  elaboration.
- `br_arb_lru` and `br_flow_mux_lru` preserve the pairwise LRU update and grant
  rules. The MVP stores a flattened full pairwise matrix rather than only the
  upper triangle; this adds hidden state bits but does not change grants.
- The encoder reuses the existing complete Bedrock DSLX SECDED encoder. The
  decoder uses the same Hsiao columns and correction rules for widths 4 and 8,
  which are the requested exhaustive/random demonstration widths. Wider
  decoder widths remain follow-up work because the existing generated decoder
  is more than 4,500 lines and was impractically slow to specialize through the
  prototype shell. The decoder now rejects every unimplemented width during
  elaboration rather than silently selecting the width-8 construction.
- Structural constexpr selection omits disabled ECC pipeline stages entirely.
  Unregistered encoder/decoder specializations therefore contain no hidden
  state for the disabled stages, while enabled stages retain their exact
  valid/data latency.
- `br_fifo_ctrl_1r1w` preserves the public status/RAM protocol with the same
  three representative structures as the RTL: no staging buffer for the
  zero-latency configuration, a one-entry staging buffer plus final flow
  register for registered bypass, and a two-entry circular staging buffer for
  non-bypass one-cycle RAM reads. The MVP accepts zero-latency unregistered
  operation with or without bypass, one-cycle registered bypass, and one-cycle
  unregistered non-bypass. Other latency/register/bypass combinations are
  rejected during elaboration until their general staging structures are
  implemented. Structural selection also emits only the staging registers used
  by the chosen mode. The port enforces the RTL's minimum depth/width and exact
  minimum RAM capacity after accounting for bypass staging entries.

After disabled ECC and FIFO state was removed, all 25 configurations again
passed deterministic IR roundtrip, Slang/Verilator lint, three 500-cycle
differential seeds, and the depth-12 EQY strategy.

Current-cycle assertions/covers were ported where they do not require reading
an output symbol. Temporal latency/stability checks, final checks, and X checks
remain unsupported for the reasons above.

## Reproducible artifacts

`scripts/regenerate_block_goldens.sh` compiles the complete 25-configuration
matrix to portable Block IR under `generated/`. With `GENERATE_SV=1` and an
`XLSYNTH_TOOLCHAIN`, it also invokes the official SystemVerilog backend for all
25 configurations.

`scripts/verify_block_goldens.sh` parses and deterministically roundtrips every
Block IR golden. If `SLANG` and `VERILATOR` are set, it also lints each emitted
SystemVerilog file independently and requires the full 25-file SV matrix. It
also checks that unsupported decoder/FIFO configurations and illegal counter
parameter combinations fail elaboration, verifies a legal 33-bit counter
interface, and runs both runner safety-contract test suites. On 2026-07-05,
all 25 roundtrips, Slang parses, and Verilator `--lint-only -Wall` runs passed.

The Verilator differential campaign is documented in
`docs/differential_verification.md`. On 2026-07-05, all 25 configurations
passed three deterministic seeds of 500 active cycles after two reset cycles.
That includes exhaustive enumeration of all 256 received codewords for each
width-4 decoder configuration. The checked-in IR/SV pairs were regenerated
from the current compiler immediately before the campaign.

The independent EQY flow is documented in `docs/formal_equivalence.md`. On
2026-07-05, all 25 configurations proved temporal induction within its
depth-12 SAT strategy. Direct proofs are used where possible. Checked-in
wrappers cover reset, legal counter inputs, protocol-valid payload observation,
and FIFO RAM timing where an integration contract is required. FIFO
staging-state signals are explicit additional proof obligations, not
assumptions. No wrapper sanitizes DUT inputs or relies on an unreviewed
temporary file. The runner verifies canonical PASS/status artifacts and can
regenerate every IR/SV pair before proof with `--check-generated`.

## XLS 0.53 generator workaround

The pinned XLS `v0.53.0` pipeline generator reconstructs cosmetic feed-forward
stages and rejects a Block IR register feedback edge as “not a pipeline.” The
official `block_to_verilog_main --generator=combinational` path skips that stage
reconstruction and emits the already-lowered Block IR directly. Despite the
generator name, explicit registers, feedback, reset/load enables, hierarchy,
assertions, and covers remain intact. This is the path used by
`dslx-block2sv`; no register flattening, removal, or state-semantics substitute
is involved.

Free-mode DSLX helper functions are optimized before their nodes enter Block
IR, so reachable calls are inlined even when the block later gains assertions
or covers. Unused ordinary function definitions may remain in package-form IR,
but emitted block bodies contain no `invoke` nodes.

Random width-8 SECDED testing has run as part of the three-seed differential
campaign. A larger, separately budgeted width-8 fault campaign remains useful
follow-up coverage rather than an MVP acceptance blocker.

After adding the elaboration restrictions and hardening the EQY runner on
2026-07-05, all 25 configurations again passed three 500-cycle Verilator seeds
and the depth-12 EQY temporal-induction strategy. The golden verifier also
passed all 25 roundtrips, Slang/Verilator lint, the complete negative
elaboration matrix, and both runner unit-test suites. The new
`--check-generated` flow regenerated and byte-compared all 50 IR/SV artifacts
before the complete 25-proof campaign. Its manifest records the resolved image,
tool versions, content-sensitive repository fingerprints, selected
configurations, and command line. A second manifest hashes every isolated proof
input. The differential runner now records exact build/simulation commands and
its controlled compiler environment, and terminates the entire command process
group on timeout while preserving partial output. It probes for surviving
descendants even after the direct child exits. The EQY runner preserves its
container ID and prints a recovery command if forced Docker cleanup fails.
After these cleanup fixes, all 15 runner safety tests passed, followed by the
full 25-configuration, three-seed Verilator campaign and the full 25-case
depth-12 EQY campaign. Both campaigns first regenerated and byte-compared all
50 checked-in Block IR/SystemVerilog artifacts.
