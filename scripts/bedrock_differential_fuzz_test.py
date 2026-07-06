# SPDX-License-Identifier: Apache-2.0

"""Unit tests for the Bedrock differential runner's success contract."""

import json
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import unittest
from unittest import mock


sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import bedrock_differential_fuzz as differential  # noqa: E402


class BedrockDifferentialFuzzTest(unittest.TestCase):
    def setUp(self):
        self.config = differential.CONFIGS[0]

    def test_accepts_one_exact_completion_marker(self):
        differential.validate_fuzz_pass(
            f"noise\nFUZZ_PASS config={self.config.stem} seed=3 cycles=500\n",
            self.config,
            3,
            500,
        )

    def test_rejects_missing_completion_marker(self):
        with self.assertRaisesRegex(RuntimeError, "found <none>"):
            differential.validate_fuzz_pass("early finish\n", self.config, 3, 500)

    def test_rejects_duplicate_completion_marker(self):
        marker = f"FUZZ_PASS config={self.config.stem} seed=3 cycles=500\n"
        with self.assertRaisesRegex(RuntimeError, "exactly one"):
            differential.validate_fuzz_pass(marker + marker, self.config, 3, 500)

    def test_rejects_marker_for_wrong_run(self):
        marker = f"FUZZ_PASS config={self.config.stem} seed=4 cycles=500\n"
        with self.assertRaisesRegex(RuntimeError, "seed=3"):
            differential.validate_fuzz_pass(marker, self.config, 3, 500)

    def test_timeout_terminates_then_kills_the_process_group(self):
        with tempfile.TemporaryDirectory(prefix="bedrock-differential-timeout-") as root:
            log_path = Path(root) / "timeout.log"
            process = mock.Mock(pid=1234)
            process.communicate.side_effect = [
                subprocess.TimeoutExpired(["test"], 1, output=b"partial\n"),
                subprocess.TimeoutExpired(["test"], 5, output=b"partial\nterm\n"),
                ("partial\nterm\nkilled\n", None),
            ]
            with mock.patch.object(
                differential.subprocess, "Popen", return_value=process
            ) as popen, mock.patch.object(differential.os, "killpg") as killpg:
                with self.assertRaisesRegex(RuntimeError, "partial"):
                    differential.run_checked(["test"], log_path, 1)
            self.assertTrue(popen.call_args[1]["start_new_session"])
            self.assertEqual(
                killpg.call_args_list,
                [
                    mock.call(1234, signal.SIGTERM),
                    mock.call(1234, 0),
                    mock.call(1234, signal.SIGKILL),
                ],
            )
            self.assertEqual(log_path.read_text(encoding="utf-8"), "partial\nterm\nkilled\n")

    def test_timeout_kills_surviving_group_after_direct_child_exits(self):
        with tempfile.TemporaryDirectory(prefix="bedrock-differential-timeout-") as root:
            log_path = Path(root) / "timeout.log"
            process = mock.Mock(pid=1234)
            process.communicate.side_effect = [
                subprocess.TimeoutExpired(["test"], 1, output=b"partial\n"),
                ("partial\nparent exited\n", None),
                ("partial\nparent exited\n", None),
            ]
            with mock.patch.object(
                differential.subprocess, "Popen", return_value=process
            ), mock.patch.object(differential.os, "killpg") as killpg:
                with self.assertRaisesRegex(RuntimeError, "parent exited"):
                    differential.run_checked(["test"], log_path, 1)
            self.assertEqual(
                killpg.call_args_list,
                [
                    mock.call(1234, signal.SIGTERM),
                    mock.call(1234, 0),
                    mock.call(1234, signal.SIGKILL),
                ],
            )

    def test_command_manifest_is_complete_and_deterministic(self):
        with tempfile.TemporaryDirectory(prefix="bedrock-differential-manifest-") as root:
            work = Path(root)
            build = ["verilator", "--binary", "tb.sv"]
            environment = {
                "CXX": "/path/to/clang++",
                "LINK": "/path/to/clang++",
                "MAKEFLAGS": "-e -j2",
                "UNRELATED": "not-recorded",
            }
            simulations = [["obj_dir/simv", "+seed=1", "+cycles=500"]]
            differential.write_command_manifest(
                work, build, environment, simulations
            )
            path = work / "commands.json"
            first = path.read_bytes()
            differential.write_command_manifest(
                work, build, environment, simulations
            )
            self.assertEqual(path.read_bytes(), first)
            manifest = json.loads(first)
            self.assertEqual(manifest["build"]["command"], build)
            self.assertTrue(manifest["build"]["environment"]["inherits_parent"])
            self.assertEqual(
                manifest["build"]["environment"]["recorded_values"],
                {
                    "CXX": "/path/to/clang++",
                    "LINK": "/path/to/clang++",
                    "MAKEFLAGS": "-e -j2",
                },
            )
            self.assertEqual(manifest["simulations"][0]["command"], simulations[0])
            self.assertEqual(
                manifest["simulations"][0]["environment"],
                {"inherits_parent": True, "recorded_values": {}},
            )


if __name__ == "__main__":
    unittest.main()
