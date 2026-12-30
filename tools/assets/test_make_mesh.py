"""Tests of the batch command's planning. Run with: python3 -m unittest discover -s tools/assets"""

import pathlib
import unittest

import make_mesh

ROOT = pathlib.Path("/repo")
TRELLIS = pathlib.Path("/port")


def job(**changes: object) -> make_mesh.Job:
    values = {
        "id": "trial/chest",
        "text": "A wooden chest.",
        "seed": 31,
        "kind": "prop",
        "height": 0.7,
        "folder": "assets/trial/chest",
    }
    return make_mesh.Job(**{**values, **changes})


def names(steps: list[make_mesh.Step]) -> list[str]:
    return [step.name for step in steps]


class Planning(unittest.TestCase):
    def test_a_prop_goes_from_picture_to_lock_without_a_rig(self) -> None:
        found = names(make_mesh.steps(job(), ROOT, TRELLIS))
        self.assertEqual(
            found,
            ["concept", "cutout", "mesh", "solid", "clean", "sheets", "import", "lock"],
        )

    def test_a_humanoid_is_also_rigged_and_given_the_bone_map(self) -> None:
        found = names(make_mesh.steps(job(kind="humanoid"), ROOT, TRELLIS))
        self.assertEqual(
            found,
            ["concept", "cutout", "mesh", "solid", "clean", "sheets", "rig", "import", "bones", "lock"],
        )

    def test_the_seed_and_the_words_reach_the_image_model(self) -> None:
        concept = make_mesh.steps(job(), ROOT, TRELLIS)[0]
        command = concept.commands[0]
        self.assertEqual(command[0], "mflux-generate-flux2")
        self.assertEqual(command[command.index("--seed") + 1], "31")
        self.assertEqual(command[command.index("--prompt") + 1], "A wooden chest.")
        self.assertEqual(command[command.index("--output") + 1], "/repo/assets/trial/chest/concept.png")

    def test_the_mesh_is_made_by_the_port_through_our_wrapper(self) -> None:
        mesh = make_mesh.steps(job(), ROOT, TRELLIS)[2]
        command = mesh.commands[0]
        self.assertEqual(command[0], "/port/.venv/bin/python")
        self.assertEqual(command[1], "/repo/tools/assets/trellis_generate.py")
        self.assertEqual(command[command.index("--seed") + 1], "31")
        self.assertEqual(command[command.index("--output") + 1], "/repo/assets/trial/chest/work/mesh")

    def test_a_kind_has_its_own_triangle_count_unless_one_is_given(self) -> None:
        self.assertEqual(job().triangle_count(), 3000)
        self.assertEqual(job(kind="humanoid").triangle_count(), 12000)
        self.assertEqual(job(triangles=500).triangle_count(), 500)
        clean = make_mesh.steps(job(triangles=500, turn=-90.0), ROOT, TRELLIS)[4].commands[0]
        self.assertEqual(clean[clean.index("--triangles") + 1], "500")
        self.assertEqual(clean[clean.index("--turn") + 1], "-90.0")
        self.assertEqual(clean[clean.index("--height") + 1], "0.7")

    def test_starting_from_a_later_step_leaves_the_earlier_ones_out(self) -> None:
        found = names(make_mesh.steps(job(), ROOT, TRELLIS, start="solid"))
        self.assertEqual(found, ["solid", "clean", "sheets", "import", "lock"])

    def test_an_unknown_kind_or_step_is_refused(self) -> None:
        with self.assertRaises(SystemExit):
            job(kind="dragon")
        with self.assertRaises(SystemExit):
            make_mesh.steps(job(), ROOT, TRELLIS, start="polish")


class Recording(unittest.TestCase):
    def test_the_entry_says_what_the_asset_was_made_from(self) -> None:
        entry = make_mesh.entry(job(take=2), ["assets/trial/chest/clean.glb"], "2026-12-31")
        self.assertEqual(entry["origin"], "generated")
        self.assertEqual(entry["seed"], 31)
        self.assertEqual(entry["take"], 2)
        self.assertEqual(entry["inputs"]["text"], "A wooden chest.")
        self.assertEqual(entry["inputs"]["clean"], {"height": 0.7, "triangles": 3000, "turn": 0.0})
        self.assertNotIn("rig", entry["inputs"])
        self.assertEqual([model["step"] for model in entry["models"]], ["concept", "mesh", "mesh"])
        self.assertEqual(entry["edits"], "none")
        self.assertEqual(entry["at"], "2026-12-31")
        self.assertEqual(entry["saved"], [{"file": "assets/trial/chest/clean.glb", "sha": ""}])

    def test_an_asset_in_the_trial_folder_is_marked_as_a_trial(self) -> None:
        self.assertTrue(make_mesh.entry(job(), [], "2026-12-31")["trial"])
        kept = job(folder="assets/props/chest")
        self.assertNotIn("trial", make_mesh.entry(kept, [], "2026-12-31"))

    def test_a_humanoids_entry_names_its_rig(self) -> None:
        entry = make_mesh.entry(job(kind="humanoid"), [], "2026-12-31")
        self.assertEqual(entry["inputs"]["rig"], "humanoid")

    def test_the_bone_map_is_written_into_fresh_import_settings(self) -> None:
        text = make_mesh.with_bone_map("a=1\n_subresources={}\nb=2\n")
        self.assertIn('"PATH:Skeleton/Skeleton3D"', text)
        self.assertIn("generated_humanoid_bone_map.tres", text)
        self.assertIn('"retarget/rest_fixer/fix_silhouette/enable": true', text)
        self.assertTrue(text.startswith("a=1\n") and text.endswith("\nb=2\n"))
        self.assertEqual(make_mesh.with_bone_map(text), text, "settings already written are left alone")


if __name__ == "__main__":
    unittest.main()
