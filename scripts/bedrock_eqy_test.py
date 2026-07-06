# SPDX-License-Identifier: Apache-2.0

"""Unit tests for the Bedrock EQY runner's local safety contracts."""

import json
from pathlib import Path
import shutil
import stat
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest import mock


sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import bedrock_eqy  # noqa: E402


class BedrockEqyTest(unittest.TestCase):
    def test_repository_state_records_head_and_dirty_status(self):
        root = Path(tempfile.mkdtemp(prefix="bedrock-eqy-state-"))
        try:
            (root / "untracked.txt").write_text("untracked contents\n", encoding="utf-8")
            outputs = [
                b" M tracked.txt\0?? untracked.txt\0",
                b"diff --git a/tracked.txt b/tracked.txt\n",
                b"untracked.txt\0",
            ]
            with mock.patch.object(
                bedrock_eqy,
                "run_host_command",
                return_value="0123456789abcdef",
            ), mock.patch.object(
                bedrock_eqy, "run_host_bytes", side_effect=outputs * 2
            ):
                state = bedrock_eqy.repository_state(root)
                repeated = bedrock_eqy.repository_state(root)
            (root / "untracked.txt").write_text("changed contents\n", encoding="utf-8")
            with mock.patch.object(
                bedrock_eqy,
                "run_host_command",
                return_value="0123456789abcdef",
            ), mock.patch.object(
                bedrock_eqy, "run_host_bytes", side_effect=outputs
            ):
                changed = bedrock_eqy.repository_state(root)
            self.assertEqual(state, repeated)
            self.assertEqual(state["commit"], "0123456789abcdef")
            self.assertTrue(state["dirty"])
            self.assertEqual(state["tracked_diff_bytes"], len(outputs[1]))
            self.assertEqual(state["untracked_file_count"], 1)
            self.assertEqual(len(state["status_sha256"]), 64)
            self.assertEqual(len(state["dirty_fingerprint_sha256"]), 64)
            self.assertEqual(len(state["tracked_diff_sha256"]), 64)
            self.assertEqual(len(state["untracked_tree_sha256"]), 64)
            self.assertNotIn("untracked.txt", json.dumps(state))
            self.assertNotEqual(
                state["dirty_fingerprint_sha256"],
                changed["dirty_fingerprint_sha256"],
            )
        finally:
            shutil.rmtree(str(root))

    def test_proof_input_manifest_hashes_only_available_sources(self):
        work = Path(tempfile.mkdtemp(prefix="bedrock-eqy-inputs-"))
        try:
            source = work / "inputs" / "rtl" / "top.sv"
            source.parent.mkdir(parents=True)
            source.write_text("module top; endmodule\n", encoding="utf-8")
            (work / "top.eqy").write_text("[gold]\n", encoding="utf-8")
            (work / "unrelated.log").write_text("do not record\n", encoding="utf-8")
            path = bedrock_eqy.write_proof_input_manifest(work)
            first = path.read_bytes()
            bedrock_eqy.write_proof_input_manifest(work)
            self.assertEqual(path.read_bytes(), first)
            manifest = json.loads(first)
            self.assertEqual(
                [record["path"] for record in manifest["files"]],
                ["inputs/rtl/top.sv", "top.eqy"],
            )
            self.assertTrue(
                all(len(record["sha256"]) == 64 for record in manifest["files"])
            )
        finally:
            shutil.rmtree(str(work))

    def test_inspect_image_sorts_resolved_repo_digests(self):
        metadata = json.dumps(
            [
                {
                    "Id": "sha256:image-id",
                    "RepoDigests": ["example@sha256:b", "example@sha256:a"],
                }
            ]
        )
        with mock.patch.object(
            bedrock_eqy, "run_host_command", return_value=metadata
        ) as run:
            identity = bedrock_eqy.inspect_image("docker", "example:tag", 10)
        run.assert_called_once_with(
            ["docker", "image", "inspect", "example:tag"],
            "inspecting Docker image example:tag",
            timeout=10,
        )
        self.assertEqual(identity["id"], "sha256:image-id")
        self.assertEqual(
            identity["repo_digests"],
            ["example@sha256:a", "example@sha256:b"],
        )

    def test_manifest_records_selected_run_provenance(self):
        work = Path(tempfile.mkdtemp(prefix="bedrock-eqy-manifest-"))
        args = SimpleNamespace(
            docker="docker",
            image="example@sha256:resolved",
            timeout=10,
            depth=12,
            check_generated=True,
        )
        repositories = {
            "bedrock_dslx": {"commit": "dslx-head", "dirty": True},
            "bedrock_rtl": {"commit": "rtl-head", "dirty": False},
        }
        try:
            with mock.patch.object(
                bedrock_eqy,
                "inspect_image",
                return_value={
                    "id": "sha256:image-id",
                    "repo_digests": ["example@sha256:resolved"],
                },
            ), mock.patch.object(
                bedrock_eqy,
                "collect_tool_versions",
                return_value={
                    "eqy": "EQY v0.54",
                    "yosys": "Yosys 0.65",
                    "slang": "slang version 7.0.0",
                },
            ):
                path = work / "run_manifest.json"
                execution_image = bedrock_eqy.write_run_manifest(
                    path,
                    args,
                    [bedrock_eqy.differential.CONFIGS[0]],
                    repositories,
                    ["scripts/bedrock_eqy.py", "--depth=12"],
                    work,
                )
            self.assertEqual(execution_image, "sha256:image-id")
            manifest = json.loads(path.read_text(encoding="utf-8"))
            self.assertEqual(manifest["command_line"][1], "--depth=12")
            self.assertEqual(manifest["configurations"][0]["proof_mode"], "direct")
            self.assertEqual(manifest["depth"], 12)
            self.assertTrue(manifest["generated_artifacts_checked"])
            self.assertTrue(
                manifest["docker"]["image_reference_is_digest_pinned"]
            )
            self.assertEqual(
                manifest["docker"]["execution_image"], "sha256:image-id"
            )
            self.assertEqual(
                manifest["docker"]["resolved_image_id"], "sha256:image-id"
            )
            self.assertEqual(manifest["repositories"], repositories)
            self.assertEqual(manifest["tools"]["eqy"], "EQY v0.54")
            # Rewriting the same run must be byte-for-byte deterministic.
            first = path.read_bytes()
            with mock.patch.object(
                bedrock_eqy,
                "inspect_image",
                return_value={
                    "id": "sha256:image-id",
                    "repo_digests": ["example@sha256:resolved"],
                },
            ), mock.patch.object(
                bedrock_eqy,
                "collect_tool_versions",
                return_value={
                    "eqy": "EQY v0.54",
                    "yosys": "Yosys 0.65",
                    "slang": "slang version 7.0.0",
                },
            ):
                bedrock_eqy.write_run_manifest(
                    path,
                    args,
                    [bedrock_eqy.differential.CONFIGS[0]],
                    repositories,
                    ["scripts/bedrock_eqy.py", "--depth=12"],
                    work,
                )
            self.assertEqual(path.read_bytes(), first)
        finally:
            shutil.rmtree(str(work))

    def test_explicit_work_root_keeps_parent_mode_and_uses_owned_child(self):
        parent = Path(tempfile.mkdtemp(prefix="bedrock-eqy-parent-"))
        try:
            parent.chmod(0o750)
            original_mode = stat.S_IMODE(parent.stat().st_mode)
            work, cleanup_on_success = bedrock_eqy.create_work_directory(parent)
            self.assertFalse(cleanup_on_success)
            self.assertEqual(work.parent, parent.resolve())
            self.assertEqual(stat.S_IMODE(parent.stat().st_mode), original_mode)
            self.assertEqual(stat.S_IMODE(work.stat().st_mode), 0o777)
        finally:
            shutil.rmtree(str(parent))

    def test_validate_eqy_pass_requires_marker_and_all_statuses(self):
        work = Path(tempfile.mkdtemp(prefix="bedrock-eqy-status-"))
        try:
            with self.assertRaisesRegex(RuntimeError, "no PASS marker"):
                bedrock_eqy.validate_eqy_pass(work)
            (work / "PASS").write_text("", encoding="utf-8")
            status = work / "strategies" / "top.all" / "sat" / "status"
            status.parent.mkdir(parents=True)
            status.write_text("UNKNOWN\n", encoding="utf-8")
            with self.assertRaisesRegex(RuntimeError, "did not pass"):
                bedrock_eqy.validate_eqy_pass(work)
            status.write_text("PASS\n", encoding="utf-8")
            bedrock_eqy.validate_eqy_pass(work)
        finally:
            shutil.rmtree(str(work))

    def test_timeout_forcibly_removes_container_and_cleans_cidfile(self):
        work = Path(tempfile.mkdtemp(prefix="bedrock-eqy-timeout-"))
        cidfile = work / "run.cid"
        calls = []

        def fake_run(command, **_kwargs):
            calls.append(command)
            if command[:3] == ["docker", "rm", "-f"]:
                return subprocess.CompletedProcess(command, 0, stdout="removed\n")
            cidfile.write_text("container-id\n", encoding="utf-8")
            raise subprocess.TimeoutExpired(command, 1, output=b"partial output")

        try:
            with mock.patch.object(bedrock_eqy.subprocess, "run", side_effect=fake_run):
                with self.assertRaisesRegex(RuntimeError, "partial output"):
                    bedrock_eqy.run_docker_command(
                        ["docker", "run"], "docker", cidfile, 1, "test run"
                    )
            self.assertIn(["docker", "rm", "-f", "container-id"], calls)
            self.assertFalse(cidfile.exists())
        finally:
            shutil.rmtree(str(work))

    def test_timeout_preserves_cidfile_when_container_cleanup_fails(self):
        work = Path(tempfile.mkdtemp(prefix="bedrock-eqy-timeout-"))
        cidfile = work / "run.cid"

        def fake_run(command, **_kwargs):
            if command[:3] == ["docker", "rm", "-f"]:
                return subprocess.CompletedProcess(command, 1, stdout="daemon unavailable\n")
            cidfile.write_text("container-id\n", encoding="utf-8")
            raise subprocess.TimeoutExpired(command, 1, output=b"partial output")

        try:
            with mock.patch.object(bedrock_eqy.subprocess, "run", side_effect=fake_run):
                with self.assertRaisesRegex(
                    RuntimeError, "docker rm -f container-id"
                ) as raised:
                    bedrock_eqy.run_docker_command(
                        ["docker", "run"], "docker", cidfile, 1, "test run"
                    )
            self.assertIn("daemon unavailable", str(raised.exception))
            self.assertEqual(cidfile.read_text(encoding="utf-8"), "container-id\n")
        finally:
            shutil.rmtree(str(work))


if __name__ == "__main__":
    unittest.main()
