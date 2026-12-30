"""Tests of the asset lock check. Run with: python3 -m unittest discover -s tools/assets"""

import hashlib
import json
import pathlib
import tempfile
import unittest

import lock

GENERATED = {
    "origin": "generated",
    "models": [{"step": "concept", "name": "FLUX.2 [klein] 4B", "licence": "Apache-2.0"}],
    "seed": 11,
    "take": 1,
    "inputs": {"text": "A plain warrior."},
    "edits": "none",
    "at": "2026-12-30",
}
SOURCED = {
    "origin": "sourced",
    "source": "https://example.invalid/pack",
    "author": "Someone",
    "licence": "CC0-1.0",
    "edits": "none",
    "at": "2026-12-30",
}


class LockCheck(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = pathlib.Path(self.folder.name)
        (self.root / "assets").mkdir()

    def tearDown(self) -> None:
        self.folder.cleanup()

    def put(self, name: str, content: bytes = b"bytes") -> dict:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)
        return {"file": name, "sha": hashlib.sha256(content).hexdigest()}

    def problems(self, entries: dict) -> list[str]:
        (self.root / lock.LOCK).write_text(json.dumps(entries))
        files = sorted(
            str(path.relative_to(self.root))
            for path in (self.root / "assets").rglob("*")
            if path.is_file()
        )
        return lock.check(self.root, files)

    def entry(self, base: dict, *saved: dict, **changes: object) -> dict:
        return {**base, **changes, "saved": list(saved)}

    def test_a_recorded_asset_passes(self) -> None:
        saved = self.put("assets/warrior.glb")
        self.assertEqual(self.problems({"warrior": self.entry(GENERATED, saved)}), [])

    def test_an_asset_without_an_entry_is_reported(self) -> None:
        self.put("assets/stray.png")
        self.assertIn("assets/stray.png: no lock entry", self.problems({}))

    def test_import_settings_and_the_lock_need_no_entry(self) -> None:
        self.put("assets/warrior.glb.import")
        self.put("assets/script.gd.uid")
        self.assertEqual(self.problems({}), [])

    def test_changed_bytes_are_reported(self) -> None:
        saved = self.put("assets/warrior.glb")
        (self.root / "assets/warrior.glb").write_bytes(b"other")
        found = self.problems({"warrior": self.entry(GENERATED, saved)})
        self.assertEqual(found, ["assets/warrior.glb: its bytes are not the ones locked (warrior)"])

    def test_a_missing_file_is_reported(self) -> None:
        saved = {"file": "assets/gone.glb", "sha": "0" * 64}
        found = self.problems({"gone": self.entry(GENERATED, saved)})
        self.assertEqual(found, ["assets/gone.glb: locked (gone) but not there"])

    def test_a_git_lfs_pointer_stands_for_its_file(self) -> None:
        saved = {"file": "assets/big.glb", "sha": "ab" * 32}
        pointer = "version https://git-lfs.github.com/spec/v1\noid sha256:%s\nsize 9\n" % ("ab" * 32)
        self.put("assets/big.glb", pointer.encode())
        self.assertEqual(self.problems({"big": self.entry(GENERATED, saved)}), [])

    def test_a_model_with_another_licence_is_refused(self) -> None:
        saved = self.put("assets/warrior.glb")
        models = [{"step": "mesh", "name": "Some model", "licence": "CC-BY-NC-4.0"}]
        found = self.problems({"warrior": self.entry(GENERATED, saved, models=models)})
        self.assertEqual(found, ["warrior: licence CC-BY-NC-4.0 of Some model is not allowed"])

    def test_a_recorded_exception_is_allowed(self) -> None:
        saved = self.put("assets/warrior.glb")
        models = [{"step": "mesh", "name": "DINOv3", "licence": "DINOv3-License"}]
        self.assertEqual(self.problems({"warrior": self.entry(GENERATED, saved, models=models)}), [])

    def test_a_generated_asset_needs_its_prompt_and_seed(self) -> None:
        saved = self.put("assets/warrior.glb")
        entry = self.entry(GENERATED, saved, inputs={})
        del entry["seed"]
        found = self.problems({"warrior": entry})
        self.assertEqual(found, ["warrior: has no seed", "warrior: has no inputs.text"])

    def test_a_sourced_asset_needs_source_author_and_an_allowed_licence(self) -> None:
        saved = self.put("assets/pack.glb")
        entry = self.entry(SOURCED, saved, licence="Proprietary")
        del entry["author"]
        found = self.problems({"pack": entry})
        self.assertEqual(
            found, ["pack: has no author", "pack: licence Proprietary of the source is not allowed"]
        )

    def test_human_edits_must_be_stated(self) -> None:
        saved = self.put("assets/warrior.glb")
        entry = self.entry(GENERATED, saved)
        del entry["edits"]
        self.assertEqual(self.problems({"warrior": entry}), ["warrior: has no edits"])

    def test_a_file_in_two_entries_is_reported(self) -> None:
        saved = self.put("assets/warrior.glb")
        entries = {"a": self.entry(GENERATED, saved), "b": self.entry(GENERATED, saved)}
        self.assertEqual(self.problems(entries), ["assets/warrior.glb: locked twice (a and b)"])

    def test_an_unknown_origin_is_reported(self) -> None:
        saved = self.put("assets/warrior.glb")
        found = self.problems({"warrior": self.entry(GENERATED, saved, origin="found")})
        self.assertEqual(found, ["warrior: origin found is not one of generated, sourced, written"])

    def test_a_generated_asset_names_at_least_one_whole_model(self) -> None:
        saved = self.put("assets/warrior.glb")
        found = self.problems({"warrior": self.entry(GENERATED, saved, models=[])})
        self.assertEqual(found, ["warrior: names no model"])
        models = [{"licence": "MIT"}]
        found = self.problems({"warrior": self.entry(GENERATED, saved, models=models)})
        self.assertEqual(found, ["warrior: a model has no step", "warrior: a model has no name"])

    def test_a_trial_asset_may_use_another_licence_only_in_the_trial_folder(self) -> None:
        models = [{"step": "mesh", "name": "Some model", "licence": "Custom"}]
        inside = self.put("assets/trial/warrior.glb")
        entry = self.entry(GENERATED, inside, models=models, trial=True)
        self.assertEqual(self.problems({"warrior": entry}), [])
        self.assertEqual(lock.trials(self.root), ["warrior"])
        outside = self.put("assets/warrior.glb")
        entry = self.entry(GENERATED, inside, outside, models=models, trial=True)
        found = self.problems({"warrior": entry})
        self.assertEqual(found, ["assets/warrior.glb: a trial asset (warrior) outside assets/trial/"])

    def test_a_file_with_a_name_outside_ascii_is_seen(self) -> None:
        import subprocess

        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        self.put("assets/bl\u00e5.png")
        self.assertEqual(lock.repository_files(self.root), ["assets/bl\u00e5.png"])

    def test_sealing_names_a_missing_file(self) -> None:
        saved = {"file": "assets/gone.glb", "sha": "0" * 64}
        (self.root / lock.LOCK).write_text(json.dumps({"gone": self.entry(GENERATED, saved)}))
        with self.assertRaises(SystemExit) as stopped:
            lock.seal(self.root)
        self.assertEqual(str(stopped.exception), "assets/gone.glb: locked (gone) but not there")

    def test_an_unknown_command_is_refused(self) -> None:
        with self.assertRaises(SystemExit) as stopped:
            lock.run(self.root, "sael")
        self.assertIn("sael", str(stopped.exception))

    def test_sealing_records_the_bytes_as_they_are(self) -> None:
        saved = self.put("assets/warrior.glb")
        (self.root / lock.LOCK).write_text(json.dumps({"warrior": self.entry(GENERATED, saved)}))
        (self.root / "assets/warrior.glb").write_bytes(b"new")
        lock.seal(self.root)
        self.assertEqual(lock.check(self.root, ["assets/warrior.glb"]), [])
        text = (self.root / lock.LOCK).read_text()
        self.assertEqual(len(text.splitlines()), 3, "one entry on a line of its own")


if __name__ == "__main__":
    unittest.main()
