import json
import pathlib
import tempfile
import unittest

import humanoid_import

# Not where the repository has them: the folder is the project file's to say.
FOLDER = "assets/elsewhere"
MANIFEST = "assets/elsewhere/chosen.json"
PLAIN = '[remap]\n\nimporter="scene"\npath="res://.godot/imported/a.scn"\n\n[params]\n\n_subresources={}\n'


class HumanoidImportTest(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name)
        self.folder = self.root / FOLDER
        self.folder.mkdir(parents=True)
        project = {"meshes": {"clips": FOLDER, "manifest": MANIFEST}}
        (self.root / "content-studio.json").write_text(json.dumps(project))
        self.imported = self.root / ".godot/imported/a.scn"
        self.imported.parent.mkdir(parents=True)

    def choose(self, kind: str) -> None:
        manifest = {"a-person": {"file": "a-person.glb", "kind": kind, "height": 1.8}}
        (self.root / MANIFEST).write_text(json.dumps(manifest))
        (self.folder / "a-person.glb").write_bytes(b"glb")

    def settings(self) -> pathlib.Path:
        return self.folder / "a-person.glb.import"

    def test_a_humanoid_godot_has_not_seen_gets_settings_with_the_bone_map(self) -> None:
        self.choose("humanoid")

        self.assertEqual(humanoid_import.prepare(self.root), [])

        text = self.settings().read_text()
        self.assertIn('importer="scene"', text)
        self.assertIn("generated_humanoid_bone_map.tres", text)
        self.assertIn('"PATH:Skeleton/Skeleton3D"', text)

    def test_settings_godot_wrote_get_the_bone_map_and_it_imports_again(self) -> None:
        self.choose("humanoid")
        self.settings().write_text(PLAIN)
        self.imported.write_bytes(b"old")

        self.assertEqual(humanoid_import.prepare(self.root), [])

        self.assertIn("generated_humanoid_bone_map.tres", self.settings().read_text())
        self.assertFalse(self.imported.exists())

    def test_settings_that_hold_the_bone_map_are_left_alone(self) -> None:
        self.choose("humanoid")
        humanoid_import.prepare(self.root)
        before = self.settings().read_text()
        self.imported.write_bytes(b"new")

        humanoid_import.prepare(self.root)

        self.assertEqual(self.settings().read_text(), before)
        self.assertTrue(self.imported.exists())

    def test_settings_with_something_else_in_them_are_left_and_said(self) -> None:
        self.choose("humanoid")
        self.settings().write_text(PLAIN.replace("{}", '{"nodes": {}}'))

        said = humanoid_import.prepare(self.root)

        self.assertEqual(len(said), 1)
        self.assertIn("a-person.glb.import", said[0])

    def test_a_prop_gets_no_settings(self) -> None:
        self.choose("prop")

        humanoid_import.prepare(self.root)

        self.assertFalse(self.settings().exists())

    def test_with_nothing_chosen_nothing_is_done(self) -> None:
        self.assertEqual(humanoid_import.prepare(self.root), [])

    def test_the_bone_map_is_written_once_and_other_settings_are_refused(self) -> None:
        written = humanoid_import.with_bone_map("a=1\n_subresources={}\nb=2\n")

        self.assertIn(humanoid_import.BONE_MAP, written)
        self.assertIn('"retarget/rest_fixer/fix_silhouette/enable": true', written)
        self.assertTrue(written.startswith("a=1\n") and written.endswith("b=2\n"))
        self.assertEqual(humanoid_import.with_bone_map(written), written)
        with self.assertRaises(SystemExit):
            humanoid_import.with_bone_map('_subresources={\n"materials": {}\n}\n')


if __name__ == "__main__":
    unittest.main()
