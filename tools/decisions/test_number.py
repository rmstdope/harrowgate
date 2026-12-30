"""Tests for number.py, against a throwaway origin and two clones of it."""

import os
import shlex
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("number.py")
OLD = "# Decision log\n\n### D1. First\n\n### D3. Third\n"


class DecisionNumberTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "GITHUB_"))}
        self.env.update(
            GIT_AUTHOR_NAME="Test",
            GIT_AUTHOR_EMAIL="test@example.invalid",
            GIT_COMMITTER_NAME="Test",
            GIT_COMMITTER_EMAIL="test@example.invalid",
            GIT_CONFIG_GLOBAL=os.devnull,
        )
        self.git(self.root, "init", "-q", "--bare", "-b", "main", "origin.git")
        first = self.clone("first")
        self.write(first, OLD)
        self.git(first, "add", "docs")
        self.git(first, "commit", "-q", "-m", "decisions")
        self.git(first, "push", "-q", "origin", "HEAD:main")
        self.one = self.branch("one")
        self.two = self.branch("two")

    def git(self, where, *args):
        subprocess.run(["git", *args], cwd=where, env=self.env, check=True, capture_output=True)

    def clone(self, name):
        self.git(self.root, "clone", "-q", "origin.git", name)
        return self.root / name

    def branch(self, name):
        clone = self.clone(name)
        self.git(clone, "checkout", "-q", "-b", name)
        return clone

    def write(self, clone, text):
        (clone / "docs").mkdir(exist_ok=True)
        (clone / "docs" / "decisions.md").write_text(text, encoding="utf-8")

    def run_tool(self, clone, command, **env):
        return subprocess.run(
            [sys.executable, str(SCRIPT), command],
            cwd=clone,
            env={**self.env, **env},
            capture_output=True,
            text=True,
        )

    def claim(self, clone):
        result = self.run_tool(clone, "claim")
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout.strip()

    def assert_refused(self, result, words):
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn(words, result.stderr)

    def assert_passes(self, result):
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_two_branches_never_get_the_same_number(self):
        self.assertEqual(self.claim(self.one), "D4")
        self.assertEqual(self.claim(self.two), "D5")
        self.assertEqual(self.claim(self.one), "D6")

    def test_a_number_claimed_in_the_very_moment_is_not_taken_over(self):
        # A git in front of the real one: another branch claims D4 after the tool has read the
        # claims and before its own push starts.
        wrappers = self.root / "wrappers"
        wrappers.mkdir()
        wrapper = wrappers / "git"
        real = shlex.quote(shutil.which("git"))
        wrapper.write_text(
            "#!/bin/sh\n"
            'if [ "$1" = push ] && [ ! -e "$0.done" ]; then\n'
            '    touch "$0.done"\n'
            f"    empty=$({real} -C ../two mktree </dev/null)\n"
            f'    rival=$({real} -C ../two commit-tree "$empty" -m "D4 claimed for two")\n'
            f'    {real} -C ../two push -q origin "$rival:refs/decisions/D4"\n'
            "fi\n"
            f'exec {real} "$@"\n'
        )
        wrapper.chmod(0o755)
        path = f"{wrappers}{os.pathsep}{self.env['PATH']}"
        result = self.run_tool(self.one, "claim", PATH=path)
        self.assertEqual(result.stdout.strip(), "D5", result.stderr)
        self.write(self.one, OLD + "\n### D4. Theirs\n")
        self.assert_refused(self.run_tool(self.one, "check"), "claimed for two")

    def test_check_reads_every_number_of_a_shared_heading(self):
        number = self.claim(self.one)
        self.write(self.one, OLD + f"\n### {number} / D3. Two in one\n")
        self.assert_refused(self.run_tool(self.one, "check"), "D3 is used 2 times")

    def test_a_number_written_but_not_yet_merged_is_skipped(self):
        self.write(self.one, OLD + "\n### D7. Written by hand\n")
        self.assertEqual(self.claim(self.one), "D8")

    def test_main_and_a_detached_head_cannot_claim(self):
        self.git(self.one, "checkout", "-q", "main")
        self.assert_refused(self.run_tool(self.one, "claim"), "branch")
        self.git(self.one, "checkout", "-q", "--detach")
        self.assert_refused(self.run_tool(self.one, "claim"), "branch")

    def test_check_passes_when_nothing_is_added(self):
        self.assert_passes(self.run_tool(self.one, "check"))

    def test_check_needs_no_origin_when_nothing_is_added(self):
        self.git(self.one, "remote", "set-url", "origin", str(self.root / "gone.git"))
        self.assert_passes(self.run_tool(self.one, "check"))

    def test_check_passes_for_a_claimed_number(self):
        number = self.claim(self.one)
        self.write(self.one, OLD + f"\n### {number}. Mine\n")
        self.assert_passes(self.run_tool(self.one, "check"))

    def test_check_refuses_a_number_used_twice(self):
        self.write(self.one, OLD + "\n### D3. Again\n")
        self.assert_refused(self.run_tool(self.one, "check"), "D3 is used 2 times")

    def test_check_refuses_an_unclaimed_number(self):
        self.write(self.one, OLD + "\n### D4. Mine\n")
        self.assert_refused(self.run_tool(self.one, "check"), "D4 is not claimed")

    def test_check_refuses_another_branchs_number(self):
        number = self.claim(self.one)
        self.write(self.two, OLD + f"\n### {number}. Theirs\n")
        self.assert_refused(self.run_tool(self.two, "check"), "claimed for one")

    def test_check_refuses_a_number_main_holds_under_another_title(self):
        number = self.claim(self.one)
        self.write(self.one, OLD + f"\n### {number}. Merged first\n")
        self.git(self.one, "commit", "-q", "-am", "add")
        self.git(self.one, "push", "-q", "origin", "HEAD:main")
        self.write(self.two, OLD + f"\n### {number}. Too late\n")
        self.assert_refused(self.run_tool(self.two, "check"), "already on main")

    def test_ci_names_the_branch_and_has_a_detached_head(self):
        number = self.claim(self.one)
        self.write(self.one, OLD + f"\n### {number}. Mine\n")
        self.git(self.one, "checkout", "-q", "--detach")
        self.assert_passes(self.run_tool(self.one, "check", GITHUB_HEAD_REF="one"))
        self.assert_refused(
            self.run_tool(self.one, "check", GITHUB_HEAD_REF="two"), "claimed for one"
        )


if __name__ == "__main__":
    unittest.main()
