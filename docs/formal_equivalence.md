# Bedrock Formal Equivalence

`scripts/bedrock_eqy.py` runs SAT temporal-induction equivalence between the
original Bedrock RTL and the SystemVerilog generated from each DSLX block. Its
`--depth` setting limits the induction length EQY will try; a successful
induction step proves the checked property for all cycles. The runner covers
the same 25 configurations as the differential simulation campaign.

The runner copies the exact RTL and generated inputs into a newly created,
isolated work directory, generates the EQY configuration, runs the selected
Bedrock tool container without network access, and retains all logs and
counterexamples on failure. A timeout forcibly removes the container by ID.
Success requires both EQY's top-level `PASS` marker and `PASS` from every
strategy status file.

## Direct and contract proofs

Thirteen configurations need an explicit integration contract. The remaining
twelve use direct top-to-top equivalence.

The contract wrappers are ordinary checked-in SystemVerilog templates under
`verification/eqy/`. They do not change DUT inputs. In particular, they do not
replace illegal values with legal values and do not force reset into the DUT.

The contract is:

- The first sampled cycle asserts synchronous reset. Until that cycle is
  established, public outputs are unobserved.
- `br_counter` requires `initial_value <= MAX_VALUE` on every observed cycle.
  A violation permanently disables observation for that trace; the illegal
  value still reaches both DUTs unchanged.
- Payloads and addresses are observed only while their corresponding valid
  signal is asserted. Valid, ready, control, status, and count signals remain
  proof outputs.
- FIFO RAM response-valid follows the configured zero- or one-cycle request
  latency. RAM response data is an arbitrary shared proof input.

The FIFO wrappers also expose named `lemma_*` outputs. These are additional
equivalence obligations that establish correspondence between the original
hierarchical staging-buffer state and the flattened DSLX-block state. They are
not assumptions and cannot hide a public-output mismatch.

Gold and gate raw internals have deliberately different wrapper names. EQY
automatically matches same-named internal nets; allowing that behavior here
would accidentally compare invalid payload storage and unrelated state
encodings outside the declared contract. Only public outputs, shared contract
state, and explicit `lemma_*` outputs are matched.

Both inputs are read with `--ignore-assertions`. This proof checks functional
equivalence; runtime assertion/cover lowering is tested separately by the
block-language frontend and generated-SV tests.

## Run it

Build or select the Bedrock RTL tool image, then run:

```bash
python3 scripts/bedrock_eqy.py \
  --bedrock-rtl=/path/to/bedrock-rtl \
  --image=localhost/bedrock-rtl-yosys-synth:latest \
  --depth=12
```

Use `--config='br_fifo_ctrl_*'` to select a subset, repeat `--config` for more
patterns, and add `--keep-work` to retain passing artifacts. `--list` shows
whether each configuration uses a direct or contract proof. `--work-root=DIR`
creates a dedicated `bedrock-eqy-*` child under `DIR`; the runner never changes
the caller-owned parent directory's permissions or labels.

Every proof campaign writes `run_manifest.json` in its work directory before
checking generated artifacts or starting proofs. It records the exact command
line, selected configurations and proof modes, induction depth, generated-file
freshness setting, Docker image reference and resolved image ID/repository
digests, EQY/Yosys/Slang versions, and the commit and content-sensitive dirty
state of both source repositories. Dirty provenance includes hashes of the
porcelain status, binary tracked diff, and an aggregate of untracked paths,
file types, modes, and contents. Only hashes and counts are recorded, so
unrelated local file names or contents are not disclosed. The combined dirty
fingerprint distinguishes source states that share the same commit.

`proof_inputs_manifest.json` separately records the relative path, size, and
SHA-256 digest of every copied RTL/generated source, rendered contract wrapper,
and EQY configuration made available to the campaign. Together, the two
manifests identify both the checkout state and the exact isolated proof inputs.
The runner uses the resolved image ID for version queries and proof containers,
preventing a mutable tag from selecting different images within one campaign.
Fields and configuration ordering are deterministic, so otherwise identical
runs produce byte-identical manifests.

Tags remain supported for local and exploratory work. For an acceptance run,
use an immutable digest reference such as
`<registry>/bedrock-rtl-yosys-synth@sha256:<digest>` rather than `:latest`.
The manifest still records the locally resolved image ID and available
repository digests when a mutable tag is used.

For a release-quality run, verify that the checked-in generated artifacts match
the current compiler and DSLX sources before starting EQY:

```bash
python3 scripts/bedrock_eqy.py \
  --bedrock-rtl=/path/to/bedrock-rtl \
  --image='<registry>/bedrock-rtl-yosys-synth@sha256:<digest>' \
  --check-generated \
  --xlsynth-driver=/path/to/xlsynth-driver \
  --xlsynth-toolchain=/path/to/xlsynth-toolchain.toml
```

On 2026-07-05, all 25 configurations proved temporal induction within the
depth-12 SAT strategy using the checked-in runner and templates.

After the runner-hardening change on the same date, one combined release-quality
run first regenerated and byte-compared all 50 IR/SV artifacts and then passed
the complete 25-case proof matrix. A forced one-second timeout also removed its
newly launched container while preserving diagnostic artifacts.

If forced Docker cleanup fails, the timeout diagnostic includes the container
ID and exact `docker rm -f` recovery command. The runner deliberately preserves
the CID file in that case; it removes the file only after successful cleanup,
so a leaked container remains recoverable.
