# Bedrock Differential Verification

The differential campaign compares generated DSLX-block SystemVerilog with
the original Bedrock RTL in one Verilator simulation. It does not use an EQY
wrapper, a behavioral reimplementation, or Vastly. Both DUTs receive the same
clock, reset, and legal input stimulus.

## What the campaign checks

The runner covers all 25 checked-in configurations across the eight ported
module families. Each configuration gets two synchronous reset cycles, then a
deterministic pseudo-random stream. Ready/valid sources hold their transaction
until both DUTs accept it, so a ready mismatch is reported before the source
can advance.

Control, valid, ready, status, and RAM-request signals are compared every
cycle. Payloads and addresses whose protocol-valid signal is low are outside
the interface contract and are compared only while valid. This projection is
applied in the testbench comparison; neither DUT's inputs or outputs are
rewritten.

The width-4 decoder enumerates all 256 received codewords before continuing
with random stimulus. Width-8 decoder configurations use random received
codewords. FIFO configurations use separate, identically initialized RAM
models. Each RAM is driven only by its own DUT's request signals, so a request
mismatch cannot be hidden by sharing model state.

## Run it

Use a C++20-capable compiler. The default compiler on older Rocky Linux 8
hosts may be too old for current Verilator-generated code.

```bash
python3 scripts/bedrock_differential_fuzz.py \
  --bedrock-rtl=/path/to/bedrock-rtl \
  --cxx=/path/to/g++ \
  --cycles=500 \
  --seed=1 \
  --seed=2
```

Add `--keep-work` to retain generated benches, build logs, per-seed simulation
logs, and a `commands.json` file for each configuration. That deterministic
manifest records the exact Verilator and simulation argument vectors plus the
runner-controlled `CXX`, `LINK`, and `MAKEFLAGS` build environment. A failure
always retains its work directory and reports the configuration, seed, cycle,
signal, and values.
Each simulation succeeds only when it exits with status zero and emits exactly
one `FUZZ_PASS` marker whose configuration, seed, and cycle count match the
requested run. An early `$finish`, duplicate marker, or stale marker is a
failure.

Every child command starts in a new process session. On timeout, the runner
sends `SIGTERM` and then, if needed, `SIGKILL` to the whole process group. It
probes the group even if the direct child has already exited, then drains and
preserves partial output in the command log. A descendant that ignores
`SIGTERM` therefore cannot outlive the failed Verilator campaign.

Before a release-quality run, verify that the checked-in generated files are
current:

```bash
python3 scripts/bedrock_differential_fuzz.py \
  --bedrock-rtl=/path/to/bedrock-rtl \
  --cxx=/path/to/g++ \
  --check-generated \
  --xlsynth-driver=/path/to/xlsynth-driver \
  --xlsynth-toolchain=/path/to/xlsynth-toolchain.toml
```

This regenerates all 25 Block IR and SystemVerilog pairs into a temporary
directory and requires byte-for-byte equality with `generated/` before any
simulation begins.

## Scope

This is two-state cycle simulation. It exercises long traces and produces
small replayable failures, but it is not a formal proof and cannot expose an
X/Z-only mismatch. The checked-in EQY flow in `docs/formal_equivalence.md`
complements it with temporal-induction equivalence. EQY's configured depth
limits the induction length it tries; a passing induction proof covers all
cycles rather than only traces up to that depth. The simulation campaign
deliberately does not depend on those formal wrappers.
