#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

"""Run reproducible EQY checks against the original Bedrock RTL."""

import argparse
from collections import OrderedDict, namedtuple
import fnmatch
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True

import bedrock_differential_fuzz as differential


CONTRACT_CONFIGS = {
    "br_counter_nonpow2_wrap",
    "br_counter_reinit_only",
    "br_counter_saturate",
    "br_ecc_secded_decoder_w4_010",
    "br_ecc_secded_decoder_w4_111",
    "br_ecc_secded_decoder_w8_010",
    "br_ecc_secded_decoder_w8_111",
    "br_ecc_secded_encoder_w4_11",
    "br_ecc_secded_encoder_w8_11",
    "br_fifo_ctrl_bypass_registered_latency1",
    "br_fifo_ctrl_bypass_zero_latency",
    "br_fifo_ctrl_nonbypass_latency1",
    "br_flow_mux_lru_1x1",
}

TEMPLATES = {
    "counter": "counter_wrapper.sv",
    "flow_mux": "flow_mux_wrapper.sv",
    "encoder": "encoder_wrapper.sv",
    "decoder": "decoder_wrapper.sv",
    "fifo": "fifo_wrapper.sv",
}

PLACEHOLDER = re.compile(r"@([A-Z][A-Z0-9_]*)@")
ContainerCleanup = namedtuple("ContainerCleanup", ["diagnostic", "succeeded"])


def reference_params(config):
    values = config.values
    if config.kind == "arb":
        return OrderedDict([("NumRequesters", values[0])])
    if config.kind == "counter":
        return OrderedDict(
            [
                ("MaxValueWidth", 8),
                ("MaxChangeWidth", 8),
                ("MaxValue", values[0]),
                ("MaxChange", values[1]),
                ("MaxIncrement", values[2]),
                ("MaxDecrement", values[3]),
                ("EnableWrap", values[4]),
                ("EnableReinitAndChange", values[5]),
                ("EnableSaturate", values[6]),
            ]
        )
    if config.kind in ("flow_fwd", "flow_rev"):
        return OrderedDict([("Width", values[0])])
    if config.kind == "flow_mux":
        return OrderedDict([("NumFlows", values[0]), ("Width", values[1])])
    if config.kind == "encoder":
        return OrderedDict(
            [
                ("DataWidth", values[0]),
                ("RegisterInputs", values[1]),
                ("RegisterOutputs", values[2]),
            ]
        )
    if config.kind == "decoder":
        return OrderedDict(
            [
                ("DataWidth", values[0]),
                ("RegisterInputs", values[1]),
                ("RegisterSyndrome", values[2]),
                ("RegisterOutputs", values[3]),
            ]
        )
    if config.kind == "fifo":
        return OrderedDict(
            [
                ("Depth", values[0]),
                ("Width", values[1]),
                ("EnableBypass", values[2]),
                ("RegisterPopOutputs", values[3]),
                ("RamReadLatency", values[4]),
                ("RamDepth", values[5]),
            ]
        )
    raise ValueError(f"unknown configuration kind: {config.kind}")


def parameter_binding(params):
    if not params:
        return ""
    bindings = ",\n    ".join(f".{name}({value})" for name, value in params.items())
    return f"#(\n    {bindings}\n  )"


def fifo_lemma_logic(config, gold):
    _, _, bypass, registered, latency, _ = config.values
    if latency == 1 and registered and bypass:
        if gold:
            staging = (
                "dut.br_fifo_pop_ctrl.br_fifo_pop_ctrl_core."
                "gen_staging_buffer.br_fifo_staging_buffer"
            )
            return f"""assign lemma_staged_items = visible ? {staging}.staged_items : '0;
  assign lemma_buffer_valid = visible ? {staging}.gen_single_entry_buffer.buffer_valid : 1'b0;
  assign lemma_buffer_data = lemma_buffer_valid ? {staging}.gen_single_entry_buffer.buffer_data : '0;
  assign lemma_pop_reg_valid = visible ? {staging}.gen_pop_reg.br_flow_reg_fwd.pop_valid : 1'b0;
  assign lemma_pop_reg_data = lemma_pop_reg_valid ? {staging}.gen_pop_reg.br_flow_reg_fwd.pop_data : '0;
  assign lemma_circ_read_ptr = '0;
  assign lemma_circ_write_ptr = '0;
  assign lemma_circ_maybe_full = 1'b0;
  assign lemma_circ_mem0 = '0;
  assign lemma_circ_mem1 = '0;"""
        return """assign lemma_staged_items = visible ? dut.staged_items_r : '0;
  assign lemma_buffer_valid = visible ? dut.buffer_valid_r : 1'b0;
  assign lemma_buffer_data = lemma_buffer_valid ? dut.buffer_data_r : '0;
  assign lemma_pop_reg_valid = visible ? dut.pop_reg_valid_r : 1'b0;
  assign lemma_pop_reg_data = lemma_pop_reg_valid ? dut.pop_reg_data_r : '0;
  assign lemma_circ_read_ptr = '0;
  assign lemma_circ_write_ptr = '0;
  assign lemma_circ_maybe_full = 1'b0;
  assign lemma_circ_mem0 = '0;
  assign lemma_circ_mem1 = '0;"""
    if latency == 1 and not registered and not bypass:
        if gold:
            staging = (
                "dut.br_fifo_pop_ctrl.br_fifo_pop_ctrl_core."
                "gen_staging_buffer.br_fifo_staging_buffer"
            )
            circ = f"{staging}.gen_circ_buffer"
            return f"""assign lemma_staged_items = visible ? {staging}.staged_items : '0;
  assign lemma_buffer_valid = 1'b0;
  assign lemma_buffer_data = '0;
  assign lemma_pop_reg_valid = 1'b0;
  assign lemma_pop_reg_data = '0;
  assign lemma_circ_read_ptr = visible ? {circ}.rd_ptr_onehot : '0;
  assign lemma_circ_write_ptr = visible ? {circ}.wr_ptr_onehot : '0;
  assign lemma_circ_maybe_full = visible ? {circ}.maybe_full : 1'b0;
  assign lemma_circ_mem0 = visible && ({circ}.full || (!{circ}.empty && !{circ}.rd_ptr_onehot[1])) ? {circ}.mem[0] : '0;
  assign lemma_circ_mem1 = visible && ({circ}.full || (!{circ}.empty && {circ}.rd_ptr_onehot[1])) ? {circ}.mem[1] : '0;"""
        return """assign lemma_staged_items = visible ? dut.staged_items_r : '0;
  assign lemma_buffer_valid = 1'b0;
  assign lemma_buffer_data = '0;
  assign lemma_pop_reg_valid = 1'b0;
  assign lemma_pop_reg_data = '0;
  assign lemma_circ_read_ptr = visible ? {dut.circ_read_ptr_r, !dut.circ_read_ptr_r} : '0;
  assign lemma_circ_write_ptr = visible ? {dut.circ_write_ptr_r, !dut.circ_write_ptr_r} : '0;
  assign lemma_circ_maybe_full = visible ? dut.circ_maybe_full_r : 1'b0;
  assign lemma_circ_mem0 = visible && ((dut.circ_read_ptr_r == dut.circ_write_ptr_r && dut.circ_maybe_full_r) || (!(dut.circ_read_ptr_r == dut.circ_write_ptr_r && !dut.circ_maybe_full_r) && !dut.circ_read_ptr_r)) ? dut.circ_mem0_r : '0;
  assign lemma_circ_mem1 = visible && ((dut.circ_read_ptr_r == dut.circ_write_ptr_r && dut.circ_maybe_full_r) || (!(dut.circ_read_ptr_r == dut.circ_write_ptr_r && !dut.circ_maybe_full_r) && dut.circ_read_ptr_r)) ? dut.circ_mem1_r : '0;"""
    return """assign lemma_staged_items = '0;
  assign lemma_buffer_valid = 1'b0;
  assign lemma_buffer_data = '0;
  assign lemma_pop_reg_valid = 1'b0;
  assign lemma_pop_reg_data = '0;
  assign lemma_circ_read_ptr = '0;
  assign lemma_circ_write_ptr = '0;
  assign lemma_circ_maybe_full = 1'b0;
  assign lemma_circ_mem0 = '0;
  assign lemma_circ_mem1 = '0;"""


def wrapper_values(config, gold):
    params = reference_params(config) if gold else {}
    values = {
        "CONFIG": config.stem,
        "DUT_MODULE": config.top,
        "DUT_PARAMETERS": parameter_binding(params),
    }
    if config.kind == "counter":
        values["MAX_VALUE"] = config.values[0]
        values["VALUE_WIDTH"] = config.values[0].bit_length()
        values["CHANGE_WIDTH"] = config.values[1].bit_length()
    elif config.kind == "flow_mux":
        values["NUM_FLOWS"], values["WIDTH"] = config.values
    elif config.kind == "encoder":
        values["DATA_WIDTH"] = config.values[0]
        values["PARITY_WIDTH"] = 4 if config.values[0] == 4 else 5
        values["CODEWORD_WIDTH"] = values["DATA_WIDTH"] + values["PARITY_WIDTH"]
    elif config.kind == "decoder":
        values["DATA_WIDTH"] = config.values[0]
        values["PARITY_WIDTH"] = 4 if config.values[0] == 4 else 5
        values["CODEWORD_WIDTH"] = values["DATA_WIDTH"] + values["PARITY_WIDTH"]
    elif config.kind == "fifo":
        (
            values["DEPTH"],
            values["WIDTH"],
            values["ENABLE_BYPASS"],
            values["REGISTER_POP_OUTPUTS"],
            values["RAM_READ_LATENCY"],
            values["RAM_DEPTH"],
        ) = config.values
        if values["RAM_READ_LATENCY"] == 0:
            values["RAM_RESPONSE_LOGIC"] = (
                "wire dut_ram_rd_data_valid = raw_ram_rd_addr_valid;"
            )
        else:
            values["RAM_RESPONSE_LOGIC"] = """logic ram_response_valid = 1'b0;
  always_ff @(posedge clk) begin
    if (rst) ram_response_valid <= 1'b0;
    else ram_response_valid <= raw_ram_rd_addr_valid;
  end
  wire dut_ram_rd_data_valid = ram_response_valid;"""
        values["FIFO_LEMMA_LOGIC"] = fifo_lemma_logic(config, gold)
    return values


def render_wrapper(config, gold, repo):
    template_path = repo / "verification" / "eqy" / TEMPLATES[config.kind]
    template = template_path.read_text(encoding="utf-8")
    values = wrapper_values(config, gold)

    def replace(match):
        name = match.group(1)
        if name not in values:
            raise ValueError(f"unknown placeholder @{name}@ in {template_path}")
        return str(values[name])

    rendered = PLACEHOLDER.sub(replace, template)
    side = "gold" if gold else "gate"
    # EQY matches same-named internal signals before proving the wrapper
    # outputs. Side-specific names prevent the DUT's unobserved raw payloads
    # and structurally different state encodings from becoming accidental
    # proof obligations.
    return (
        rendered.replace("raw_", f"{side}_raw_")
        .replace("dut_ram_", f"{side}_dut_ram_")
        .replace("ram_response_valid", f"{side}_ram_response_valid")
        .replace(" dut (", f" {side}_dut (")
        .replace("dut.", f"{side}_dut.")
    )


def source_command(config, side, contract):
    if side == "gold":
        params = " ".join(
            f"-G {name}={value}" for name, value in reference_params(config).items()
        )
        sources = " ".join(
            f"/work/inputs/rtl/{path}"
            for path in differential.RTL_FILES[config.kind]
        )
        if contract:
            params = ""
            sources += f" /work/{config.stem}.gold_wrapper.sv"
        top = "lec_top" if contract else config.top
        return (
            f"read_slang --ignore-assertions --top {top} {params} "
            f"-I /work/inputs/rtl/macros {sources}"
        )
    sources = f"/work/inputs/dslx/generated/{config.stem}.sv"
    if contract:
        sources += f" /work/{config.stem}.gate_wrapper.sv"
    top = "lec_top" if contract else config.top
    return f"read_slang --ignore-assertions --top {top} {sources}"


def write_config(config, work, repo, depth):
    contract = config.stem in CONTRACT_CONFIGS
    if contract:
        (work / f"{config.stem}.gold_wrapper.sv").write_text(
            render_wrapper(config, True, repo), encoding="utf-8"
        )
        (work / f"{config.stem}.gate_wrapper.sv").write_text(
            render_wrapper(config, False, repo), encoding="utf-8"
        )
    top = "lec_top" if contract else config.top
    eqy = f"""[options]

[gold]
plugin -i slang
{source_command(config, "gold", contract)}
prep -top {top}

[gate]
plugin -i slang
{source_command(config, "gate", contract)}
prep -top {top}

[partition {top}]
name all *

[strategy sat]
use sat
depth {depth}
"""
    path = work / f"{config.stem}.eqy"
    path.write_text(eqy, encoding="utf-8")
    return path


def select_configs(patterns):
    if not patterns:
        return list(differential.CONFIGS)
    selected = [
        config
        for config in differential.CONFIGS
        if any(fnmatch.fnmatch(config.stem, pattern) for pattern in patterns)
    ]
    if not selected:
        raise ValueError(f"no configurations match: {', '.join(patterns)}")
    return selected


def copy_input(source, destination):
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(str(source), str(destination))
    destination.chmod(0o644)


def prepare_inputs(selected, work, repo, rtl_root):
    inputs = work / "inputs"
    for config in selected:
        for relative in differential.RTL_FILES[config.kind]:
            copy_input(rtl_root / relative, inputs / "rtl" / relative)
        copy_input(
            repo / "generated" / f"{config.stem}.sv",
            inputs / "dslx" / "generated" / f"{config.stem}.sv",
        )
    for macro in (rtl_root / "macros").rglob("*"):
        if macro.is_file():
            copy_input(
                macro,
                inputs / "rtl" / "macros" / macro.relative_to(rtl_root / "macros"),
            )


def output_text(value):
    if value is None:
        return ""
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="replace")
    return value


def run_host_command(command, context, timeout=30):
    """Runs a local provenance command and returns its trimmed output."""
    result = subprocess.run(
        command,
        universal_newlines=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        timeout=timeout,
        check=False,
    )
    if result.returncode != 0:
        raise RuntimeError(
            f"{context} failed with status {result.returncode}: {result.stdout.strip()}"
        )
    return result.stdout.strip()


def run_host_bytes(command, context, timeout=30):
    """Runs a local provenance command without altering its byte output."""
    result = subprocess.run(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        timeout=timeout,
        check=False,
    )
    if result.returncode != 0:
        detail = result.stdout.decode("utf-8", errors="replace").strip()
        raise RuntimeError(
            f"{context} failed with status {result.returncode}: {detail}"
        )
    return result.stdout


def untracked_tree_digest(repo, relative_paths):
    """Hashes untracked paths, modes, types, and contents without disclosing them."""
    digest = hashlib.sha256()
    for relative_bytes in sorted(relative_paths):
        relative = os.fsdecode(relative_bytes)
        path = repo / relative
        metadata = path.lstat()
        mode = stat.S_IFMT(metadata.st_mode) | stat.S_IMODE(metadata.st_mode)
        if path.is_symlink():
            content = os.fsencode(os.readlink(path))
        elif path.is_file():
            content = path.read_bytes()
        else:
            content = b""
        record = b"\0".join(
            [
                relative_bytes,
                f"{mode:o}".encode("ascii"),
                hashlib.sha256(content).hexdigest().encode("ascii"),
            ]
        )
        digest.update(len(record).to_bytes(8, "big"))
        digest.update(record)
    return digest.hexdigest()


def repository_state(repo):
    """Returns non-disclosing, content-sensitive Git state provenance."""
    commit = run_host_command(
        ["git", "-C", str(repo), "rev-parse", "HEAD"],
        f"reading Git HEAD for {repo}",
    )
    status = run_host_bytes(
        [
            "git",
            "-C",
            str(repo),
            "status",
            "--porcelain=v1",
            "-z",
            "--untracked-files=all",
        ],
        f"reading Git status for {repo}",
    )
    tracked_diff = run_host_bytes(
        ["git", "-C", str(repo), "diff", "--binary", "HEAD", "--"],
        f"reading tracked Git diff for {repo}",
    )
    untracked_output = run_host_bytes(
        [
            "git",
            "-C",
            str(repo),
            "ls-files",
            "--others",
            "--exclude-standard",
            "-z",
        ],
        f"listing untracked files for {repo}",
    )
    untracked_paths = [path for path in untracked_output.split(b"\0") if path]
    untracked_digest = untracked_tree_digest(repo, untracked_paths)
    dirty_fingerprint = hashlib.sha256()
    for component in (status, tracked_diff, untracked_digest.encode("ascii")):
        dirty_fingerprint.update(len(component).to_bytes(8, "big"))
        dirty_fingerprint.update(component)
    return {
        "commit": commit,
        "dirty": bool(status),
        "dirty_fingerprint_sha256": dirty_fingerprint.hexdigest(),
        "status_sha256": hashlib.sha256(status).hexdigest(),
        "tracked_diff_bytes": len(tracked_diff),
        "tracked_diff_sha256": hashlib.sha256(tracked_diff).hexdigest(),
        "untracked_file_count": len(untracked_paths),
        "untracked_tree_sha256": untracked_digest,
    }


def write_proof_input_manifest(work):
    """Records hashes of every source or configuration made available to EQY."""
    paths = []
    inputs = work / "inputs"
    if inputs.is_dir():
        paths.extend(path for path in inputs.rglob("*") if path.is_file())
    for pattern in ("*.eqy", "*.gold_wrapper.sv", "*.gate_wrapper.sv"):
        paths.extend(path for path in work.glob(pattern) if path.is_file())
    records = []
    for path in sorted(paths, key=lambda item: item.relative_to(work).as_posix()):
        content = path.read_bytes()
        records.append(
            {
                "path": path.relative_to(work).as_posix(),
                "bytes": len(content),
                "sha256": hashlib.sha256(content).hexdigest(),
            }
        )
    manifest = {"schema_version": 1, "files": records}
    path = work / "proof_inputs_manifest.json"
    path.write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    return path


def inspect_image(docker, image, timeout):
    """Resolves a Docker image reference to immutable local identifiers."""
    output = run_host_command(
        [docker, "image", "inspect", image],
        f"inspecting Docker image {image}",
        timeout=timeout,
    )
    try:
        records = json.loads(output)
    except json.JSONDecodeError as error:
        raise RuntimeError(f"Docker returned malformed image metadata: {error}")
    if len(records) != 1:
        raise RuntimeError(
            f"expected one Docker image record for {image}, found {len(records)}"
        )
    record = records[0]
    return {
        "id": record.get("Id"),
        "repo_digests": sorted(record.get("RepoDigests") or []),
    }


def collect_tool_versions(docker, image, work, timeout):
    """Reads formal-tool versions from the exact image used for proofs."""
    commands = OrderedDict(
        [
            ("eqy", ["eqy", "--version"]),
            ("yosys", ["yosys", "-V"]),
            ("slang", ["slang", "--version"]),
        ]
    )
    versions = {}
    for name, tool_command in commands.items():
        cidfile = work / f".provenance-{name}.cid"
        command = [
            docker,
            "run",
            "--rm",
            "--network=none",
            "--cidfile",
            str(cidfile),
            image,
            *tool_command,
        ]
        result = run_docker_command(
            command,
            docker,
            cidfile,
            timeout,
            f"reading {name} version",
        )
        version = result.stdout.strip()
        if result.returncode != 0 or not version:
            raise RuntimeError(
                f"reading {name} version failed with status {result.returncode}: "
                f"{version or '<no output>'}"
            )
        versions[name] = version
    return versions


def write_run_manifest(
    path, args, selected, repository_states, command_line, work
):
    """Writes deterministic provenance for the selected formal campaign."""
    image_identity = inspect_image(args.docker, args.image, args.timeout)
    execution_image = image_identity["id"] or args.image
    tool_versions = collect_tool_versions(
        args.docker, execution_image, work, args.timeout
    )
    manifest = {
        "schema_version": 1,
        "command_line": list(command_line),
        "configurations": [
            {
                "name": config.stem,
                "proof_mode": (
                    "contract" if config.stem in CONTRACT_CONFIGS else "direct"
                ),
            }
            for config in selected
        ],
        "depth": args.depth,
        "generated_artifacts_checked": args.check_generated,
        "proof_inputs_manifest": "proof_inputs_manifest.json",
        "docker": {
            "executable": args.docker,
            "execution_image": execution_image,
            "image_reference": args.image,
            "image_reference_is_digest_pinned": "@sha256:" in args.image,
            "resolved_image_id": image_identity["id"],
            "resolved_repo_digests": image_identity["repo_digests"],
        },
        "repositories": repository_states,
        "tools": tool_versions,
    }
    path.write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    return execution_image


def force_remove_container(docker, cidfile):
    if not cidfile.is_file():
        return ContainerCleanup("", True)
    container_id = cidfile.read_text(encoding="utf-8").strip()
    if not container_id:
        return ContainerCleanup("", True)
    recovery = f"run `{docker} rm -f {container_id}` after restoring Docker access"
    try:
        cleanup = subprocess.run(
            [docker, "rm", "-f", container_id],
            universal_newlines=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=30,
            check=False,
        )
    except Exception as error:
        return ContainerCleanup(
            f"container cleanup failed for {container_id}: {error}; {recovery}",
            False,
        )
    if cleanup.returncode != 0:
        return ContainerCleanup(
            f"container cleanup failed for {container_id}:\n{cleanup.stdout}\n{recovery}",
            False,
        )
    return ContainerCleanup("", True)


def run_docker_command(command, docker, cidfile, timeout, context):
    if cidfile.exists():
        cidfile.unlink()
    cleanup_succeeded = True
    try:
        return subprocess.run(
            command,
            universal_newlines=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired as error:
        captured = output_text(error.stdout)
        cleanup = force_remove_container(docker, cidfile)
        cleanup_succeeded = cleanup.succeeded
        if cleanup.diagnostic:
            captured += "\n" + cleanup.diagnostic
        raise RuntimeError(
            f"{context} exceeded the {timeout}-second timeout\n{captured}"
        )
    finally:
        if cleanup_succeeded and cidfile.exists():
            cidfile.unlink()


def validate_eqy_pass(run_dir):
    if not (run_dir / "PASS").is_file():
        raise RuntimeError(f"EQY run produced no PASS marker: {run_dir}")
    statuses = sorted(run_dir.glob("strategies/*/*/status"))
    if not statuses:
        raise RuntimeError(f"EQY run produced no strategy status files: {run_dir}")
    failures = []
    for status in statuses:
        value = status.read_text(encoding="utf-8").strip()
        if value != "PASS":
            failures.append(f"{status.relative_to(run_dir)}={value or '<empty>'}")
    if failures:
        raise RuntimeError("EQY strategy did not pass: " + ", ".join(failures))


def create_work_directory(work_root):
    cleanup_on_success = work_root is None
    if work_root is None:
        work = Path(tempfile.mkdtemp(prefix="bedrock-eqy-"))
    else:
        work_parent = work_root.resolve()
        work_parent.mkdir(parents=True, exist_ok=True)
        work = Path(tempfile.mkdtemp(prefix="bedrock-eqy-", dir=str(work_parent)))
    # The selected Bedrock image runs as uid 1000, which generally differs from
    # the host uid. Only this runner-owned child directory is made writable;
    # the caller-provided parent retains its original mode and labels.
    work.chmod(0o777)
    return work, cleanup_on_success


def run_eqy(config, eqy_path, args, work):
    run_dir = work / f"{config.stem}.run"
    docker_base = [
        args.docker,
        "run",
        "--rm",
        "--network=none",
        "-v",
        f"{work.resolve()}:/work:Z",
        "-w",
        "/work",
    ]
    eqy_cidfile = work / f".{config.stem}.eqy.cid"
    execution_image = getattr(args, "execution_image", args.image)
    command = docker_base + [
        "--cidfile",
        str(eqy_cidfile),
        execution_image,
        "eqy",
        "-f",
        "-d",
        f"/work/{run_dir.name}",
        f"/work/{eqy_path.name}",
    ]
    terminal_log = work / f"{config.stem}.terminal.log"
    try:
        result = run_docker_command(
            command, args.docker, eqy_cidfile, args.timeout, f"EQY run for {config.stem}"
        )
    except RuntimeError as error:
        terminal_log.write_text(str(error) + "\n", encoding="utf-8")
        raise
    if run_dir.is_dir():
        chmod_cidfile = work / f".{config.stem}.chmod.cid"
        try:
            permissions = run_docker_command(
                docker_base
                + [
                    "--cidfile",
                    str(chmod_cidfile),
                    execution_image,
                    "chmod",
                    "-R",
                    "a+rwX",
                    f"/work/{run_dir.name}",
                ],
                args.docker,
                chmod_cidfile,
                args.timeout,
                f"artifact permission fix for {config.stem}",
            )
        except RuntimeError as error:
            result.stdout += "\n" + str(error) + "\n"
            terminal_log.write_text(result.stdout, encoding="utf-8")
            raise
        if permissions.returncode != 0:
            result.stdout += "\nArtifact permission fix failed:\n" + permissions.stdout
            result.returncode = result.returncode or permissions.returncode
    terminal_log.write_text(result.stdout, encoding="utf-8")
    if result.returncode != 0:
        raise RuntimeError(
            f"EQY failed for {config.stem} with status {result.returncode}"
        )
    validate_eqy_pass(run_dir)


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--bedrock-rtl",
        type=Path,
        default=Path(os.environ.get("BEDROCK_RTL", "/path/to/bedrock-rtl")),
    )
    parser.add_argument(
        "--image",
        default=os.environ.get(
            "BEDROCK_EQY_IMAGE", "localhost/bedrock-rtl-yosys-synth:latest"
        ),
    )
    parser.add_argument("--docker", default=os.environ.get("DOCKER", "docker"))
    parser.add_argument("--config", action="append", default=[])
    parser.add_argument("--depth", type=int, default=12)
    parser.add_argument("--timeout", type=int, default=600)
    parser.add_argument(
        "--work-root",
        type=Path,
        help="Parent directory for a new isolated EQY work directory",
    )
    parser.add_argument("--keep-work", action="store_true")
    parser.add_argument("--check-generated", action="store_true")
    parser.add_argument(
        "--xlsynth-driver", default=os.environ.get("XLSYNTH_DRIVER", "")
    )
    parser.add_argument(
        "--xlsynth-toolchain", default=os.environ.get("XLSYNTH_TOOLCHAIN", "")
    )
    parser.add_argument("--list", action="store_true")
    return parser.parse_args()


def main():
    args = parse_args()
    if args.list:
        for config in differential.CONFIGS:
            mode = "contract" if config.stem in CONTRACT_CONFIGS else "direct"
            print(f"{config.stem} {mode}")
        return 0
    if args.depth <= 0:
        raise ValueError("--depth must be positive")
    if shutil.which(args.docker) is None:
        raise ValueError(f"Docker executable not found: {args.docker}")
    rtl_root = args.bedrock_rtl.resolve()
    if not (rtl_root / "MODULE.bazel").is_file():
        raise ValueError(f"not a Bedrock RTL checkout: {rtl_root}")
    repo = Path(__file__).resolve().parent.parent
    selected = select_configs(args.config)
    # Capture source state before creating the work directory. This keeps an
    # in-repository --work-root from changing the state recorded in the run.
    repository_states = {
        "bedrock_dslx": repository_state(repo),
        "bedrock_rtl": repository_state(rtl_root),
    }
    work, cleanup_on_success = create_work_directory(args.work_root)
    failed = False
    try:
        args.execution_image = write_run_manifest(
            work / "run_manifest.json",
            args,
            selected,
            repository_states,
            sys.argv,
            work,
        )
        if args.check_generated:
            print("[generated] checking checked-in IR and SystemVerilog", flush=True)
            differential.check_generated(
                repo,
                work,
                args.xlsynth_driver,
                args.xlsynth_toolchain,
                args.timeout,
            )
        prepare_inputs(selected, work, repo, rtl_root)
        eqy_paths = [
            (config, write_config(config, work, repo, args.depth))
            for config in selected
        ]
        write_proof_input_manifest(work)
        for index, (config, eqy_path) in enumerate(eqy_paths, start=1):
            mode = "contract" if config.stem in CONTRACT_CONFIGS else "direct"
            print(f"[{index}/{len(selected)}] {config.stem} ({mode})", flush=True)
            run_eqy(config, eqy_path, args, work)
        print(f"EQY_PASS configs={len(selected)} depth={args.depth}")
        if args.keep_work or not cleanup_on_success:
            print(f"artifacts preserved at {work}")
        return 0
    except Exception as error:
        failed = True
        print(f"EQY_FAIL: {error}", file=sys.stderr)
        print(f"artifacts preserved at {work}", file=sys.stderr)
        return 1
    finally:
        if cleanup_on_success and not args.keep_work and not failed:
            shutil.rmtree(work)


if __name__ == "__main__":
    raise SystemExit(main())
