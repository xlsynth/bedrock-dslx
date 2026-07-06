#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0

"""Differentially fuzz generated DSLX-block RTL against Bedrock RTL.

Each configuration is compiled as one Verilator simulation containing the
original parameterized Bedrock module and a uniquely renamed generated module.
Both implementations receive identical legal stimulus and are compared after
every active clock edge. Protocol payloads are compared only while their
associated valid signal is asserted; all valid/control/status signals are
always compared.
"""

import argparse
from collections import namedtuple
import fnmatch
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import tempfile


Config = namedtuple("Config", ["stem", "kind", "top", "values"])


CONFIGS = (
    Config("br_arb_lru_n1", "arb", "br_arb_lru", (1,)),
    Config("br_arb_lru_n4", "arb", "br_arb_lru", (4,)),
    Config("br_counter_pow2_wrap", "counter", "br_counter", (15, 3, 3, 3, 1, 1, 0)),
    Config("br_counter_nonpow2_wrap", "counter", "br_counter", (9, 3, 3, 3, 1, 1, 0)),
    Config("br_counter_saturate", "counter", "br_counter", (9, 3, 3, 3, 0, 1, 1)),
    Config("br_counter_reinit_only", "counter", "br_counter", (9, 3, 3, 3, 1, 0, 0)),
    Config("br_flow_reg_fwd_w1", "flow_fwd", "br_flow_reg_fwd", (1,)),
    Config("br_flow_reg_fwd_w8", "flow_fwd", "br_flow_reg_fwd", (8,)),
    Config("br_flow_reg_rev_w1", "flow_rev", "br_flow_reg_rev", (1,)),
    Config("br_flow_reg_rev_w8", "flow_rev", "br_flow_reg_rev", (8,)),
    Config("br_flow_mux_lru_1x1", "flow_mux", "br_flow_mux_lru", (1, 1)),
    Config("br_flow_mux_lru_4x8", "flow_mux", "br_flow_mux_lru", (4, 8)),
    Config("br_ecc_secded_encoder_w4_00", "encoder", "br_ecc_secded_encoder", (4, 0, 0)),
    Config("br_ecc_secded_encoder_w4_11", "encoder", "br_ecc_secded_encoder", (4, 1, 1)),
    Config("br_ecc_secded_encoder_w8_00", "encoder", "br_ecc_secded_encoder", (8, 0, 0)),
    Config("br_ecc_secded_encoder_w8_11", "encoder", "br_ecc_secded_encoder", (8, 1, 1)),
    Config("br_ecc_secded_decoder_w4_000", "decoder", "br_ecc_secded_decoder", (4, 0, 0, 0)),
    Config("br_ecc_secded_decoder_w4_010", "decoder", "br_ecc_secded_decoder", (4, 0, 1, 0)),
    Config("br_ecc_secded_decoder_w4_111", "decoder", "br_ecc_secded_decoder", (4, 1, 1, 1)),
    Config("br_ecc_secded_decoder_w8_000", "decoder", "br_ecc_secded_decoder", (8, 0, 0, 0)),
    Config("br_ecc_secded_decoder_w8_010", "decoder", "br_ecc_secded_decoder", (8, 0, 1, 0)),
    Config("br_ecc_secded_decoder_w8_111", "decoder", "br_ecc_secded_decoder", (8, 1, 1, 1)),
    Config("br_fifo_ctrl_bypass_zero_latency", "fifo", "br_fifo_ctrl_1r1w", (4, 8, 1, 0, 0, 4)),
    Config("br_fifo_ctrl_bypass_registered_latency1", "fifo", "br_fifo_ctrl_1r1w", (4, 8, 1, 1, 1, 4)),
    Config("br_fifo_ctrl_nonbypass_latency1", "fifo", "br_fifo_ctrl_1r1w", (4, 8, 0, 0, 1, 4)),
)


RTL_FILES = {
    "arb": (
        "misc/rtl/br_misc_unused.sv",
        "arb/rtl/internal/br_lru_state_internal.sv",
        "arb/rtl/internal/br_arb_pairwise_core_internal.sv",
        "arb/rtl/internal/br_arb_lru_internal.sv",
        "arb/rtl/br_arb_lru.sv",
    ),
    "counter": (
        "pkg/br_math_pkg.sv",
        "misc/rtl/br_misc_unused.sv",
        "counter/rtl/br_counter.sv",
    ),
    "flow_fwd": (
        "misc/rtl/br_misc_unused.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_intg.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_impl.sv",
        "flow/rtl/br_flow_reg_fwd.sv",
    ),
    "flow_rev": (
        "misc/rtl/br_misc_unused.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_intg.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_impl.sv",
        "flow/rtl/br_flow_reg_rev.sv",
    ),
    "flow_mux": (
        "misc/rtl/br_misc_unused.sv",
        "mux/rtl/br_mux_onehot.sv",
        "arb/rtl/internal/br_lru_state_internal.sv",
        "arb/rtl/internal/br_arb_pairwise_core_internal.sv",
        "arb/rtl/internal/br_arb_lru_internal.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_intg.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_impl.sv",
        "flow/rtl/internal/br_flow_arb_core.sv",
        "flow/rtl/internal/br_flow_mux_core.sv",
        "flow/rtl/br_flow_mux_lru.sv",
    ),
    "encoder": (
        "pkg/br_math_pkg.sv",
        "pkg/br_ecc_secded_pkg.sv",
        "misc/rtl/br_misc_unused.sv",
        "delay/rtl/br_delay_valid.sv",
        "ecc/rtl/br_ecc_secded_encoder.sv",
    ),
    "decoder": (
        "pkg/br_math_pkg.sv",
        "pkg/br_ecc_secded_pkg.sv",
        "misc/rtl/br_misc_unused.sv",
        "delay/rtl/br_delay_valid.sv",
        "ecc/rtl/br_ecc_secded_decoder.sv",
    ),
    "fifo": (
        "pkg/br_math_pkg.sv",
        "misc/rtl/br_misc_unused.sv",
        "misc/rtl/br_misc_tieoff_zero.sv",
        "misc/rtl/br_misc_tieoff_one.sv",
        "mux/rtl/br_mux_onehot.sv",
        "counter/rtl/br_counter_incr.sv",
        "counter/rtl/br_counter.sv",
        "delay/rtl/br_delay_shift_reg.sv",
        "delay/rtl/br_delay_valid.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_intg.sv",
        "flow/rtl/internal/br_flow_checks_valid_data_impl.sv",
        "flow/rtl/br_flow_reg_fwd.sv",
        "flow/rtl/br_flow_reg_rev.sv",
        "fifo/rtl/internal/br_fifo_staging_buffer.sv",
        "fifo/rtl/internal/br_fifo_push_ctrl_core.sv",
        "fifo/rtl/internal/br_fifo_push_ctrl.sv",
        "fifo/rtl/internal/br_fifo_pop_ctrl_core.sv",
        "fifo/rtl/internal/br_fifo_pop_ctrl.sv",
        "fifo/rtl/br_fifo_ctrl_1r1w.sv",
    ),
}


TEMPLATES = {
    "arb": "arb_tb.sv",
    "counter": "counter_tb.sv",
    "flow_fwd": "flow_reg_tb.sv",
    "flow_rev": "flow_reg_tb.sv",
    "flow_mux": "flow_mux_tb.sv",
    "encoder": "encoder_tb.sv",
    "decoder": "decoder_tb.sv",
    "fifo": "fifo_tb.sv",
}

PLACEHOLDER = re.compile(r"@([A-Z][A-Z0-9_]*)@")


def template_values(config: Config, gate: str):
    values = {
        "CONFIG": config.stem,
        "GATE_MODULE": gate,
        "REFERENCE_MODULE": config.top,
    }
    if config.kind == "arb":
        (values["NUM_REQUESTERS"],) = config.values
    elif config.kind == "counter":
        (
            values["MAX_VALUE"],
            values["MAX_CHANGE"],
            values["MAX_INCREMENT"],
            values["MAX_DECREMENT"],
            values["ENABLE_WRAP"],
            values["ENABLE_REINIT_AND_CHANGE"],
            values["ENABLE_SATURATE"],
        ) = config.values
        values["VALUE_WIDTH"] = values["MAX_VALUE"].bit_length()
        values["CHANGE_WIDTH"] = values["MAX_CHANGE"].bit_length()
        values["INITIAL_VALUE_MODULUS"] = values["MAX_VALUE"] + 1
        values["INCREMENT_MODULUS"] = values["MAX_INCREMENT"] + 1
        values["DECREMENT_MODULUS"] = values["MAX_DECREMENT"] + 1
    elif config.kind in ("flow_fwd", "flow_rev"):
        (values["WIDTH"],) = config.values
    elif config.kind == "flow_mux":
        values["NUM_FLOWS"], values["WIDTH"] = config.values
    elif config.kind == "encoder":
        (
            values["DATA_WIDTH"],
            values["REGISTER_INPUTS"],
            values["REGISTER_OUTPUTS"],
        ) = config.values
    elif config.kind == "decoder":
        (
            values["DATA_WIDTH"],
            values["REGISTER_INPUTS"],
            values["REGISTER_SYNDROME"],
            values["REGISTER_OUTPUTS"],
        ) = config.values
    elif config.kind == "fifo":
        (
            values["DEPTH"],
            values["WIDTH"],
            values["ENABLE_BYPASS"],
            values["REGISTER_POP_OUTPUTS"],
            values["RAM_READ_LATENCY"],
            values["RAM_DEPTH"],
        ) = config.values
    else:
        raise ValueError(f"unknown config kind: {config.kind}")
    return values


def make_testbench(config: Config, gate: str, repo: Path) -> str:
    template_path = repo / "verification" / "differential" / TEMPLATES[config.kind]
    template = template_path.read_text(encoding="utf-8")
    values = template_values(config, gate)

    def replace(match):
        name = match.group(1)
        if name not in values:
            raise ValueError(f"unknown placeholder @{name}@ in {template_path}")
        return str(values[name])

    rendered = PLACEHOLDER.sub(replace, template)
    unresolved = PLACEHOLDER.findall(rendered)
    if unresolved:
        raise ValueError(f"unresolved placeholders in {template_path}: {unresolved}")
    return rendered


def select_configs(patterns):
    if not patterns:
        return list(CONFIGS)
    selected = [
        config
        for config in CONFIGS
        if any(fnmatch.fnmatch(config.stem, pattern) for pattern in patterns)
    ]
    if not selected:
        raise ValueError(f"no configurations match: {', '.join(patterns)}")
    return selected


def output_text(value):
    if value is None:
        return ""
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="replace")
    return value


def merge_output(existing, new):
    """Combines timeout output without duplicating a repeated prefix."""
    existing = output_text(existing)
    new = output_text(new)
    if new.startswith(existing):
        return new
    if existing.startswith(new):
        return existing
    return existing + new


def terminate_process_group(process, captured):
    """Terminates a timed-out command's whole process group and drains output."""
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        output, _ = process.communicate(timeout=5)
        captured = merge_output(captured, output)
    except subprocess.TimeoutExpired as error:
        captured = merge_output(captured, error.output)
    try:
        # The direct child can exit on SIGTERM while a descendant in the same
        # process group ignores it. Probe the group independently of Popen's
        # return code before deciding whether escalation is unnecessary.
        os.killpg(process.pid, 0)
        group_survived = True
    except ProcessLookupError:
        group_survived = False
    if not group_survived:
        return captured
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    output, _ = process.communicate()
    return merge_output(captured, output)


def run_checked(command, log_path, timeout, env=None):
    process = subprocess.Popen(
        command,
        universal_newlines=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        env=env,
        start_new_session=True,
    )
    try:
        output, _ = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired as error:
        output = terminate_process_group(process, output_text(error.output))
        log_path.write_text(output, encoding="utf-8")
        raise RuntimeError(
            f"command exceeded the {timeout}-second timeout: {' '.join(command)}\n"
            f"log: {log_path}\n{output}"
        )
    output = output_text(output)
    log_path.write_text(output, encoding="utf-8")
    if process.returncode != 0:
        raise RuntimeError(
            f"command failed with status {process.returncode}: {' '.join(command)}\n"
            f"log: {log_path}"
        )
    return output


def write_command_manifest(work, build_command, build_env, simulation_commands):
    """Records exact commands and runner-controlled environment deterministically."""
    manifest = {
        "schema_version": 1,
        "build": {
            "command": list(build_command),
            "environment": {
                "inherits_parent": True,
                "recorded_values": {
                    name: build_env.get(name, "")
                    for name in ("CXX", "LINK", "MAKEFLAGS")
                },
            },
        },
        "simulations": [
            {
                "command": list(command),
                "environment": {"inherits_parent": True, "recorded_values": {}},
            }
            for command in simulation_commands
        ],
    }
    (work / "commands.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )


def validate_fuzz_pass(output: str, config: Config, seed: int, cycles: int):
    """Requires one exact completion marker from a differential testbench."""
    markers = [line.strip() for line in output.splitlines() if "FUZZ_PASS" in line]
    expected = f"FUZZ_PASS config={config.stem} seed={seed} cycles={cycles}"
    if markers != [expected]:
        rendered = ", ".join(repr(marker) for marker in markers) or "<none>"
        raise RuntimeError(
            f"simulation did not produce exactly one expected completion marker; "
            f"expected {expected!r}, found {rendered}"
        )


def check_generated(
    repo: Path, work_root: Path, driver: str, toolchain: str, timeout: int
):
    if not driver:
        raise ValueError("--check-generated requires --xlsynth-driver or XLSYNTH_DRIVER")
    if not toolchain:
        raise ValueError("--check-generated requires --xlsynth-toolchain or XLSYNTH_TOOLCHAIN")
    regenerated = work_root / "regenerated"
    env = os.environ.copy()
    env["XLSYNTH_DRIVER"] = driver
    env["XLSYNTH_TOOLCHAIN"] = toolchain
    env["GENERATE_SV"] = "1"
    env["BLOCK_GOLDEN_OUT"] = str(regenerated)
    run_checked(
        ["bash", str(repo / "scripts" / "regenerate_block_goldens.sh")],
        work_root / "regenerate.log",
        timeout,
        env=env,
    )
    expected = sorted((repo / "generated").glob("*.ir")) + sorted(
        (repo / "generated").glob("*.sv")
    )
    if len(expected) != 50:
        raise RuntimeError(f"expected 50 checked-in goldens, found {len(expected)}")
    mismatches = []
    for checked_in in expected:
        fresh = regenerated / checked_in.name
        if not fresh.is_file() or checked_in.read_bytes() != fresh.read_bytes():
            mismatches.append(checked_in.name)
    if mismatches:
        raise RuntimeError(
            "checked-in generated files are stale: " + ", ".join(mismatches)
        )


def run_config(
    config: Config,
    repo: Path,
    rtl_root: Path,
    verilator: str,
    cxx: str,
    seeds,
    cycles: int,
    work_root: Path,
    timeout: int,
) -> Path:
    work = work_root / config.stem
    work.mkdir(parents=True, exist_ok=False)
    source_path = repo / "generated" / f"{config.stem}.sv"
    source = source_path.read_text(encoding="utf-8")
    gate_name = f"dslx_{config.stem}"
    renamed, count = re.subn(
        rf"(?m)^module\s+{re.escape(config.top)}\s*\(",
        f"module {gate_name}(",
        source,
        count=1,
    )
    if count != 1:
        raise RuntimeError(f"expected one top module declaration in {source_path}")
    gate_path = work / "gate.sv"
    gate_path.write_text(renamed, encoding="utf-8")
    tb_path = work / "tb.sv"
    tb_path.write_text(make_testbench(config, gate_name, repo), encoding="utf-8")

    rtl_files = [str(rtl_root / path) for path in RTL_FILES[config.kind]]
    missing = [path for path in rtl_files if not Path(path).is_file()]
    if missing:
        raise RuntimeError(f"missing Bedrock RTL files: {missing}")
    obj_dir = work / "obj_dir"
    compiler_tuning = "clang" if "clang" in Path(cxx).name else "gcc"
    command = [
        verilator,
        "--binary",
        "-j",
        "0",
        "--timing",
        "--assert",
        "--compiler",
        compiler_tuning,
        "-CFLAGS",
        "-std=c++20",
        "-Wall",
        "-Wno-fatal",
        "-Wno-DECLFILENAME",
        "-Wno-TIMESCALEMOD",
        "-Wno-UNUSEDSIGNAL",
        "-Wno-UNUSEDPARAM",
        "-DBR_VERILATOR",
        "--top-module",
        "tb",
        "--Mdir",
        str(obj_dir),
        "-o",
        "simv",
        f"-I{rtl_root / 'macros'}",
        *rtl_files,
        str(gate_path),
        str(tb_path),
    ]
    build_env = os.environ.copy()
    build_env["CXX"] = cxx
    build_env["LINK"] = cxx
    build_env["MAKEFLAGS"] = "-e " + build_env.get("MAKEFLAGS", "")
    simulation_commands = [
        [str(obj_dir / "simv"), f"+seed={seed}", f"+cycles={cycles}"]
        for seed in seeds
    ]
    write_command_manifest(work, command, build_env, simulation_commands)
    run_checked(command, work / "build.log", timeout, env=build_env)
    for seed, simulation_command in zip(seeds, simulation_commands):
        output = run_checked(
            simulation_command,
            work / f"seed-{seed}.log",
            timeout,
        )
        validate_fuzz_pass(output, config, seed, cycles)
    return work


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--bedrock-rtl",
        type=Path,
        default=Path(os.environ.get("BEDROCK_RTL", "/path/to/bedrock-rtl")),
    )
    parser.add_argument(
        "--verilator", default=os.environ.get("VERILATOR", "verilator")
    )
    parser.add_argument("--cxx", default=os.environ.get("CXX", "c++"))
    parser.add_argument("--cycles", type=int, default=500)
    parser.add_argument("--seed", type=int, action="append", dest="seeds")
    parser.add_argument(
        "--config",
        action="append",
        default=[],
        help="Configuration glob; repeat to select multiple configurations",
    )
    parser.add_argument("--work-root", type=Path)
    parser.add_argument("--keep-work", action="store_true")
    parser.add_argument("--check-generated", action="store_true")
    parser.add_argument(
        "--xlsynth-driver", default=os.environ.get("XLSYNTH_DRIVER", "")
    )
    parser.add_argument(
        "--xlsynth-toolchain", default=os.environ.get("XLSYNTH_TOOLCHAIN", "")
    )
    parser.add_argument("--timeout", type=int, default=300)
    parser.add_argument("--list", action="store_true")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    if args.list:
        for config in CONFIGS:
            print(config.stem)
        return 0
    if args.cycles <= 0:
        raise ValueError("--cycles must be positive")
    seeds = args.seeds or [1]
    repo = Path(__file__).resolve().parent.parent
    rtl_root = args.bedrock_rtl.resolve()
    if not (rtl_root / "MODULE.bazel").is_file():
        raise ValueError(f"--bedrock-rtl is not a Bedrock RTL checkout: {rtl_root}")
    if shutil.which(args.verilator) is None:
        raise ValueError(f"Verilator executable not found: {args.verilator}")
    if shutil.which(args.cxx) is None:
        raise ValueError(f"C++ compiler not found: {args.cxx}")
    selected = select_configs(args.config)
    created_temp = args.work_root is None
    work_root = (
        Path(tempfile.mkdtemp(prefix="bedrock-differential-fuzz-"))
        if created_temp
        else args.work_root.resolve()
    )
    work_root.mkdir(parents=True, exist_ok=True)
    failed = False
    try:
        if args.check_generated:
            print("[generated] checking checked-in IR and SystemVerilog", flush=True)
            check_generated(
                repo,
                work_root,
                args.xlsynth_driver,
                args.xlsynth_toolchain,
                args.timeout,
            )
        for index, config in enumerate(selected, start=1):
            print(f"[{index}/{len(selected)}] {config.stem}", flush=True)
            run_config(
                config,
                repo,
                rtl_root,
                args.verilator,
                args.cxx,
                seeds,
                args.cycles,
                work_root,
                args.timeout,
            )
        print(
            f"DIFFERENTIAL_FUZZ_PASS configs={len(selected)} seeds={len(seeds)} "
            f"cycles={args.cycles}"
        )
        if created_temp and args.keep_work:
            print(f"artifacts preserved at {work_root}")
        return 0
    except Exception as error:
        failed = True
        print(f"DIFFERENTIAL_FUZZ_FAIL: {error}", file=sys.stderr)
        print(f"artifacts preserved at {work_root}", file=sys.stderr)
        return 1
    finally:
        if created_temp and not args.keep_work and not failed:
            shutil.rmtree(work_root)


if __name__ == "__main__":
    raise SystemExit(main())
