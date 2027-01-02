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


# A mesh's entry as Content Studio writes it, DINOv3's licence in its spelling.
STUDIO_PICTURE = {"models": [{"name": "FLUX.2 klein", "licence": "Apache-2.0"}], "sha": "0" * 64}
STUDIO_MODELS = [
    {"name": "TRELLIS.2", "licence": "MIT"},
    {"name": "DINOv3", "licence": "DINOv3 License"},
]
CHEST = "assets/studio/meshes/oak-chest.glb"


class LockCheck(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = pathlib.Path(self.folder.name)
        (self.root / "assets").mkdir()
        self.project("assets/studio/meshes", "assets/studio/meshes/manifest.json")

    def project(self, folder: str, manifest: str) -> None:
        said = {"meshes": {"clips": folder, "manifest": manifest}}
        (self.root / "content-studio.json").write_text(json.dumps(said))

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

    def studio(self, text: str | dict) -> None:
        path = self.root / lock.STUDIO_LOCK
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text if isinstance(text, str) else json.dumps(text))

    def chest(self, models: list = STUDIO_MODELS) -> dict:
        saved = self.put(CHEST)
        return {"picture": STUDIO_PICTURE, "mesh": {"models": models, "sha": saved["sha"]}}

    def test_a_mesh_in_the_studio_lock_passes(self) -> None:
        self.studio({"oak-chest": self.chest()})
        self.assertEqual(self.problems({}), [])

    def test_a_studio_mesh_with_changed_bytes_is_reported(self) -> None:
        self.studio({"oak-chest": self.chest()})
        (self.root / CHEST).write_bytes(b"other")
        expected = "%s: its bytes are not the ones locked (studio oak-chest)" % CHEST
        self.assertEqual(self.problems({}), [expected])

    def test_a_studio_mesh_that_is_not_there_is_reported(self) -> None:
        self.studio({"oak-chest": self.chest()})
        (self.root / CHEST).unlink()
        expected = "%s: locked (studio oak-chest) but not there" % CHEST
        self.assertEqual(self.problems({}), [expected])

    def test_a_studio_git_lfs_pointer_stands_for_its_file(self) -> None:
        entry = self.chest()
        entry["mesh"]["sha"] = "ab" * 32
        pointer = "version https://git-lfs.github.com/spec/v1\noid sha256:%s\nsize 9\n" % ("ab" * 32)
        self.put(CHEST, pointer.encode())
        self.studio({"oak-chest": entry})
        self.assertEqual(self.problems({}), [])

    def test_a_file_in_neither_lock_is_reported(self) -> None:
        self.studio({"oak-chest": self.chest()})
        self.put("assets/studio/meshes/stray.glb")
        self.assertEqual(self.problems({}), ["assets/studio/meshes/stray.glb: no lock entry"])

    def test_a_studio_entry_with_only_a_picture_covers_no_mesh(self) -> None:
        self.put(CHEST)
        self.studio({"oak-chest": {"picture": STUDIO_PICTURE}})
        self.assertEqual(self.problems({}), ["%s: no lock entry" % CHEST])

    def test_a_mesh_in_both_locks_is_reported(self) -> None:
        self.studio({"oak-chest": self.chest()})
        saved = self.put(CHEST)
        found = self.problems({"chest": self.entry(GENERATED, saved)})
        self.assertEqual(found, ["%s: locked twice (chest and studio oak-chest)" % CHEST])

    def test_the_studio_manifest_needs_no_entry(self) -> None:
        self.put("assets/studio/meshes/manifest.json")
        self.assertEqual(self.problems({}), [])

    def test_the_studio_folder_and_manifest_are_where_the_project_file_says(self) -> None:
        self.project("assets/made", "assets/made/chosen.json")
        saved = self.put("assets/made/oak-chest.glb")
        self.put("assets/made/chosen.json")
        entry = {"mesh": {"models": STUDIO_MODELS, "sha": saved["sha"]}}
        self.studio({"oak-chest": entry})
        self.assertEqual(self.problems({}), [])

    def test_a_manifest_elsewhere_needs_an_entry(self) -> None:
        self.put("assets/manifest.json")
        self.assertEqual(self.problems({}), ["assets/manifest.json: no lock entry"])

    def test_the_studio_models_are_held_to_the_allowed_list(self) -> None:
        bad = [{"name": "Some model", "licence": "CC-BY-NC-4.0"}]
        entry = self.chest(bad)
        entry["picture"] = {"models": bad}
        self.studio({"oak-chest": entry})
        refused = "studio oak-chest: licence CC-BY-NC-4.0 of Some model is not allowed"
        self.assertEqual(self.problems({}), [refused, refused])

    def test_the_studio_spelling_of_the_dinov3_licence_is_for_dinov3_only(self) -> None:
        self.studio({"oak-chest": self.chest([{"name": "Other", "licence": "DINOv3 License"}])})
        refused = "studio oak-chest: licence DINOv3 License of Other is not allowed"
        self.assertEqual(self.problems({}), [refused])

    def test_a_studio_record_without_models_is_refused(self) -> None:
        self.studio({"oak-chest": self.chest([])})
        self.assertEqual(self.problems({}), ["studio oak-chest: names no model"])

    def test_a_broken_studio_lock_or_entry_is_reported(self) -> None:
        self.studio("{ nonsense")
        self.assertEqual(self.problems({}), ["%s: cannot be read" % lock.STUDIO_LOCK])
        self.studio("[]")
        self.assertEqual(self.problems({}), ["%s: cannot be read" % lock.STUDIO_LOCK])
        self.studio({"a": [], "b": {}, "c": {"mesh": "x"}, "d": {"picture": {"models": ["x"]}}})
        self.assertEqual(
            self.problems({}),
            [
                "studio a: names neither a picture nor a mesh",
                "studio b: names neither a picture nor a mesh",
                "studio c: its mesh is not a record",
                "studio d: a model has no name",
            ],
        )


if __name__ == "__main__":
    unittest.main()
