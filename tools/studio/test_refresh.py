"""The refresh command must not report success when nothing was written: Godot exits 0 when its
script cannot be loaded or stops on an error. A stand-in takes Godot's place."""

import os
import pathlib
import subprocess
import tempfile
import unittest

REFRESH = pathlib.Path(__file__).with_name("refresh.sh")


def refresh(script_says: str, status: int = 0) -> int:
    with tempfile.TemporaryDirectory() as folder:
        godot = pathlib.Path(folder, "godot")
        godot.write_text(
            "#!/bin/sh\n"
            'case "$*" in *--import*) exit 0 ;; esac\n'
            f"echo '{script_says}'\n"
            f"exit {status}\n"
        )
        godot.chmod(0o755)
        return subprocess.run(
            ["sh", str(REFRESH)],
            env={**os.environ, "GODOT": str(godot)},
            capture_output=True,
            check=False,
        ).returncode


class RefreshTest(unittest.TestCase):
    def test_succeeds_when_the_list_was_written(self):
        self.assertEqual(refresh("Wrote 2 meshes to res://studio-lists/meshes.json"), 0)

    def test_fails_when_godot_exits_0_without_writing(self):
        self.assertNotEqual(refresh("SCRIPT ERROR: Parse Error"), 0)

    def test_fails_when_the_script_fails(self):
        self.assertNotEqual(refresh("x.tres: text is empty", status=1), 0)


if __name__ == "__main__":
    unittest.main()
