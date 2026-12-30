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
            ["concept", "cutout", "mesh", "colour", "solid", "clean", "sheets", "import", "lock"],
        )

    def test_a_humanoid_is_also_rigged_and_given_the_bone_map(self) -> None:
        found = names(make_mesh.steps(job(kind="humanoid"), ROOT, TRELLIS))
        self.assertEqual(
            found,
            ["concept", "cutout", "mesh", "colour", "solid", "clean", "sheets"]
            + ["rig", "import", "bones", "lock"],
        )

    def test_the_seed_and_the_words_reach_the_image_model(self) -> None:
        concept = make_mesh.steps(job(), ROOT, TRELLIS)[0]
        command = concept.commands[0]
        self.assertEqual(command[0], "mflux-generate-flux2")
        self.assertEqual(command[command.index("--seed") + 1], "31")
        self.assertEqual(command[command.index("--prompt") + 1], "A wooden chest.")
        self.assertEqual(command[command.index("--output") + 1], "/repo/assets/trial/chest/work/concept.png")

    def test_the_mesh_is_made_by_the_port_through_our_wrapper(self) -> None:
        mesh = make_mesh.steps(job(), ROOT, TRELLIS)[2]
        command = mesh.commands[0]
        self.assertEqual(command[0], "/port/.venv/bin/python")
        self.assertEqual(command[1], "/repo/tools/assets/trellis_generate.py")
        self.assertEqual(command[command.index("--seed") + 1], "31")
        self.assertEqual(command[command.index("--output") + 1], "/repo/assets/trial/chest/work/mesh")

    def test_the_mesh_is_given_the_pictures_colours_before_it_is_used(self) -> None:
        plan = {step.name: step for step in make_mesh.steps(job(), ROOT, TRELLIS)}
        work = "/repo/assets/trial/chest/work/"
        colour = plan["colour"].commands[0]
        self.assertEqual(
            colour[-4:],
            ["/repo/tools/assets/colour_from_picture.py"]
            + [work + "mesh.glb", work + "cutout.png", work + "coloured.glb"],
        )
        # The colouring needs scipy as well as what reads the mesh and the picture.
        for library in ("numpy", "scipy", "pillow", "pygltflib==1.16.5"):
            self.assertIn(library, colour)
        self.assertIn(work + "coloured.glb", plan["clean"].commands[0])
        self.assertNotIn(work + "mesh.glb", plan["clean"].commands[0])
        self.assertIn(work + "coloured.glb", plan["sheets"].commands[0])
        recorded = make_mesh.entry(job(), [], "2026-12-31")["inputs"]["mesh"]
        self.assertEqual(recorded["colour"], "carried over from the picture")

    def test_an_asset_cleaned_at_another_texture_size_is_cleaned_again(self) -> None:
        order = [step.name for step in make_mesh.steps(job(), ROOT, TRELLIS)]
        before = job().asked()
        self.assertEqual(make_mesh.changed_since(before, job(), "sheets", order), [])
        before.pop("texture")
        self.assertEqual(make_mesh.changed_since(before, job(), "sheets", order), ["texture"])
        self.assertEqual(make_mesh.changed_since(before, job(), "clean", order), [])

    def test_a_kind_has_its_own_triangle_count_unless_one_is_given(self) -> None:
        self.assertEqual(job().triangle_count(), 3000)
        self.assertEqual(job(kind="humanoid").triangle_count(), 6000)
        self.assertEqual(job(kind="creature").triangle_count(), 6000)
        self.assertEqual(job(triangles=500).triangle_count(), 500)
        clean = make_mesh.steps(job(triangles=500, turn=-90.0), ROOT, TRELLIS)[5].commands[0]
        self.assertEqual(clean[clean.index("--texture") + 1], "512")
        self.assertEqual(clean[clean.index("--triangles") + 1], "500")
        self.assertEqual(clean[clean.index("--turn") + 1], "-90.0")
        self.assertEqual(clean[clean.index("--height") + 1], "0.7")

    def test_starting_from_a_later_step_leaves_the_earlier_ones_out(self) -> None:
        found = names(make_mesh.steps(job(), ROOT, TRELLIS, start="solid"))
        self.assertEqual(found, ["solid", "clean", "sheets", "import", "lock"])

    def test_the_folder_must_stay_under_assets(self) -> None:
        for folder in ["assets/trial/../barrel", "assets/../../outside", "elsewhere/chest", "assets", "/assets/chest"]:
            with self.assertRaises(SystemExit, msg=folder):
                job(folder=folder)
        self.assertEqual(job(folder="assets/props/chest/").folder, "assets/props/chest")

    def test_godot_is_the_one_the_environment_names(self) -> None:
        plan = make_mesh.steps(job(), ROOT, TRELLIS, godot="/apps/godot47")
        imported = [step for step in plan if step.name == "import"][0]
        self.assertEqual(imported.commands[0][0], "/apps/godot47")

    def test_a_number_that_cannot_be_meant_is_refused(self) -> None:
        for wrong in [{"height": 0.0}, {"height": -1.0}, {"triangles": -5}, {"take": -1}]:
            with self.assertRaises(SystemExit, msg=str(wrong)):
                job(**wrong)
        with self.assertRaises(SystemExit):
            job(mesh_seed=-2)
        with self.assertRaises(SystemExit):
            job(seed=-1)

    def test_only_the_programs_of_the_steps_to_run_are_needed(self) -> None:
        whole = make_mesh.programs(make_mesh.steps(job(), ROOT, TRELLIS, godot="/apps/godot47"))
        self.assertEqual(whole, {"mflux-generate-flux2", "uv", "blender", "/apps/godot47"})
        late = make_mesh.steps(job(), ROOT, TRELLIS, start="clean")
        self.assertEqual(make_mesh.programs(late), {"blender", "godot"})
        self.assertNotIn("mesh", names(late), "so the port is not looked for")
        self.assertEqual(make_mesh.programs(make_mesh.steps(job(), ROOT, TRELLIS, start="lock")), set())

    def test_an_unknown_kind_or_step_is_refused(self) -> None:
        with self.assertRaises(SystemExit):
            job(kind="dragon")
        with self.assertRaises(SystemExit):
            make_mesh.steps(job(), ROOT, TRELLIS, start="polish")


class Recording(unittest.TestCase):
    def test_the_entry_says_what_the_asset_was_made_from(self) -> None:
        entry = make_mesh.entry(job(), ["assets/trial/chest/clean.glb"], "2026-12-31", take=2)
        self.assertEqual(entry["origin"], "generated")
        self.assertEqual(entry["seed"], 31)
        self.assertEqual(entry["take"], 2)
        self.assertEqual(entry["inputs"]["text"], "A wooden chest.")
        self.assertEqual(
            entry["inputs"]["clean"], {"height": 0.7, "triangles": 3000, "turn": 0.0, "texture": 512}
        )
        self.assertNotIn("rig", entry["inputs"])
        self.assertEqual([model["step"] for model in entry["models"]], ["concept", "mesh", "mesh"])
        self.assertEqual(entry["edits"], "none")
        self.assertEqual(entry["at"], "2026-12-31")

    def test_only_the_jobs_own_files_are_sealed(self) -> None:
        import json
        import tempfile

        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            (root / "assets/trial/chest/work").mkdir(parents=True)
            (root / "assets/other").mkdir()
            (root / "assets/trial/chest/clean.glb").write_bytes(b"mesh")
            (root / "assets/trial/chest/clean.glb.import").write_bytes(b"settings")
            (root / "assets/trial/chest/work/mesh.glb").write_bytes(b"raw")
            (root / "assets/other/old.glb").write_bytes(b"changed since it was locked")
            other = {"origin": "written", "note": "x", "at": "2026-12-30"}
            other["saved"] = [{"file": "assets/other/old.glb", "sha": "0" * 64}]
            (root / make_mesh.lock.LOCK).write_text(json.dumps({"other": other}))
            make_mesh.write_lock(job(), root, "2026-12-31")
            entries = make_mesh.lock.read(root)
            self.assertEqual(entries["other"]["saved"][0]["sha"], "0" * 64, "left as it was")
            saved = entries["trial/chest"]["saved"]
            self.assertEqual([item["file"] for item in saved], ["assets/trial/chest/clean.glb"])
            self.assertEqual(saved[0]["sha"], make_mesh.lock.sha_of(root / saved[0]["file"]))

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
        self.assertIn("res://assets/animation/generated_humanoid_bone_map.tres", text)
        self.assertIn('"retarget/rest_fixer/fix_silhouette/enable": true', text)
        self.assertTrue(text.startswith("a=1\n") and text.endswith("\nb=2\n"))
        self.assertEqual(make_mesh.with_bone_map(text), text, "settings already written are left alone")

    def test_import_settings_that_hold_something_else_are_refused(self) -> None:
        with self.assertRaises(SystemExit):
            make_mesh.with_bone_map('_subresources={\n"materials": {}\n}\n')

    def test_a_mesh_seed_of_its_own_is_passed_on_and_recorded(self) -> None:
        both = job(mesh_seed=52)
        mesh = make_mesh.steps(both, ROOT, TRELLIS)[2].commands[0]
        self.assertEqual(mesh[mesh.index("--seed") + 1], "52")
        self.assertEqual(mesh[mesh.index("--texture-size") + 1], "1024")
        self.assertEqual(make_mesh.entry(both, [], "2026-12-31")["inputs"]["mesh"]["seed"], 52)
        self.assertNotIn("seed", make_mesh.entry(job(), [], "2026-12-31")["inputs"]["mesh"])

    def test_the_take_counts_on_when_the_asset_is_made_from_something_new(self) -> None:
        last = make_mesh.entry(job(), [], "2026-12-30", take=2)
        self.assertEqual(make_mesh.take_number(job(), {}), 1)
        self.assertEqual(make_mesh.take_number(job(), {"trial/chest": last}), 2, "the same again")
        self.assertEqual(make_mesh.take_number(job(seed=32), {"trial/chest": last}), 3)
        self.assertEqual(make_mesh.take_number(job(mesh_seed=5), {"trial/chest": last}), 3)
        self.assertEqual(make_mesh.take_number(job(seed=32, take=9), {"trial/chest": last}), 9)

    def test_blender_reports_a_script_that_fails(self) -> None:
        for step in make_mesh.steps(job(kind="humanoid"), ROOT, TRELLIS):
            for command in step.commands:
                if command[0] == "blender":
                    flag = command.index("--python-exit-code")
                    self.assertLess(flag, command.index("--python"), step.name)

    def test_the_port_is_also_looked_for_beside_the_repository_a_worktree_belongs_to(self) -> None:
        tree = pathlib.Path("/code/game/.claude/worktrees/one")
        places = make_mesh.port_places(tree, "/code/game/.git", {"TRELLIS_MAC": "/elsewhere"})
        self.assertEqual([str(place) for place in places][0], "/elsewhere")
        self.assertIn("/code/trellis-mac", [str(place) for place in places])


class Running(unittest.TestCase):
    """The run itself, with the programs replaced by one that writes each step's files."""

    def setUp(self) -> None:
        import tempfile

        self.temporary = tempfile.TemporaryDirectory()
        self.root = pathlib.Path(self.temporary.name)
        (self.root / "assets").mkdir()
        (self.root / make_mesh.lock.LOCK).write_text("{}")
        self.ran: list[str] = []
        self.fail_at = ""
        self.write_nothing_at = ""
        self.settings_seen_by_second_import = ""
        self.imported_was_there_at_second_import = True
        self.godot_skips_the_second_import = False
        self.godot_writes_no_texture = False

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def programs(self, a_job: make_mesh.Job) -> object:
        folder = self.root / a_job.folder
        plan = make_mesh.steps(a_job, self.root, TRELLIS)

        this_run: list[str] = []

        def execute(command: list[str]) -> tuple[int, str]:
            # Importing and writing the bones run the same command; the second time is the bones.
            able = [step for step in plan if command in step.commands]
            step = able[-1] if able[0].name in this_run else able[0]
            this_run.append(step.name)
            self.ran.append(step.name)
            if step.name == self.fail_at:
                return 1, "it broke"
            if step.name == "mesh":
                (folder / "work/mesh.obj").write_text("large")
            imported = self.root / ".godot/imported/rigged.glb-abc.scn"
            if step.name == "bones":
                self.settings_seen_by_second_import = (folder / "rigged.glb.import").read_text()
                self.imported_was_there_at_second_import = imported.exists()
                if not self.godot_skips_the_second_import:
                    imported.write_text("with bones")
            if step.name == "import":
                imported.parent.mkdir(parents=True, exist_ok=True)
                imported.write_text("without bones")
            if step.name != self.write_nothing_at:
                for output in step.outputs:
                    if self.godot_writes_no_texture and output.endswith("_colour.png"):
                        continue
                    text = self.ran[-1]
                    if output.endswith(".import"):
                        text = 'path="res://.godot/imported/%s-abc.scn"\n_subresources={}\n' % output[:-7]
                    (folder / output).write_text(text + str(a_job.seed))
            return 0, ""

        return execute

    def make(self, a_job: make_mesh.Job, start: str = "") -> None:
        make_mesh.run(a_job, self.root, TRELLIS, start, execute=self.programs(a_job))

    def entries(self) -> dict:
        return make_mesh.lock.read(self.root)

    def test_a_whole_run_locks_the_assets_files_and_not_the_working_ones(self) -> None:
        self.make(job(kind="humanoid"))
        files = [saved["file"].split("/")[-1] for saved in self.entries()["trial/chest"]["saved"]]
        self.assertEqual(
            files,
            ["clean.glb", "clean_colour.png", "concept.png", "cutout.png", "rigged.glb"]
            + ["rigged_colour.png", "sheet_clean.png", "sheet_mesh.png", "sheet_poses.png"],
        )
        self.assertFalse((self.root / "assets/trial/chest/work/mesh.obj").exists())
        self.assertEqual(make_mesh.lock.check(self.root, []), [])

    def test_the_bone_map_is_in_the_settings_before_godot_imports_again(self) -> None:
        self.make(job(kind="humanoid"))
        self.assertIn(make_mesh.BONE_MAP, self.settings_seen_by_second_import)

    def test_godot_is_made_to_import_the_rig_again_with_the_bone_map(self) -> None:
        self.make(job(kind="humanoid"))
        self.assertFalse(self.imported_was_there_at_second_import, "the first import was removed")
        self.godot_skips_the_second_import = True
        with self.assertRaises(SystemExit) as stopped:
            self.make(job(kind="humanoid"))
        self.assertIn("did not import", str(stopped.exception))

    def test_a_step_that_fails_stops_the_run_and_records_nothing(self) -> None:
        self.fail_at = "clean"
        with self.assertRaises(SystemExit) as stopped:
            self.make(job())
        self.assertIn("--from clean", str(stopped.exception))
        self.assertEqual(self.ran[-1], "clean")
        self.assertEqual(self.entries(), {})

    def test_a_step_that_writes_nothing_cannot_pass_off_an_earlier_runs_file(self) -> None:
        self.make(job())
        self.write_nothing_at = "clean"
        with self.assertRaises(SystemExit) as stopped:
            self.make(job(seed=32))
        self.assertIn("did not write work/clean.glb", str(stopped.exception))
        self.assertEqual(self.entries()["trial/chest"]["seed"], 31, "the earlier record stands")

    def test_a_run_that_fails_leaves_the_asset_and_its_lock_as_they_were(self) -> None:
        self.make(job())
        self.fail_at = "sheets"
        with self.assertRaises(SystemExit):
            self.make(job(seed=32))
        self.assertEqual(make_mesh.lock.check(self.root, []), [], "the lock still holds")
        self.fail_at = ""
        self.make(job(seed=32), start="sheets")
        self.assertEqual(self.entries()["trial/chest"]["seed"], 32)
        self.assertEqual(make_mesh.lock.check(self.root, []), [])

    def test_a_texture_godot_wrote_for_an_earlier_mesh_is_not_kept(self) -> None:
        self.make(job())
        texture = self.root / "assets/trial/chest/clean_colour.png"
        before = texture.read_text()
        self.godot_writes_no_texture = True
        with self.assertRaises(SystemExit) as stopped:
            self.make(job(height=1.2), start="clean")
        self.assertIn("did not write clean_colour.png", str(stopped.exception))
        self.assertFalse(texture.exists(), before)

    def test_a_run_from_the_start_removes_what_another_kind_left(self) -> None:
        self.make(job(kind="humanoid"))
        self.make(job(kind="prop"))
        self.assertFalse((self.root / "assets/trial/chest/rigged.glb").exists())
        self.assertNotIn("rig", self.entries()["trial/chest"]["inputs"])

    def test_a_later_start_must_be_given_what_the_earlier_run_was_given(self) -> None:
        self.make(job())
        with self.assertRaises(SystemExit) as stopped:
            self.make(job(text="A different chest."), start="clean")
        self.assertIn("text", str(stopped.exception))
        self.ran.clear()
        self.make(job(height=1.2), start="clean")
        self.assertEqual(self.ran[0], "clean")
        self.assertEqual(self.entries()["trial/chest"]["inputs"]["clean"]["height"], 1.2)
        with self.assertRaises(SystemExit):
            self.make(job(height=2.0), start="import")

    def test_a_later_start_needs_an_earlier_run(self) -> None:
        with self.assertRaises(SystemExit) as stopped:
            self.make(job(), start="solid")
        self.assertIn("no record of an earlier run", str(stopped.exception))

    def test_an_id_that_is_another_assets_is_refused_before_anything_is_made(self) -> None:
        self.make(job())
        with self.assertRaises(SystemExit) as stopped:
            self.make(job(folder="assets/trial/chest2"))
        self.assertIn("another asset's", str(stopped.exception))
        self.assertFalse((self.root / "assets/trial/chest2").exists())

    def test_a_folder_that_holds_another_assets_files_is_refused_and_left_alone(self) -> None:
        self.make(job())
        for folder in ["assets/trial/chest", "assets/trial"]:
            with self.assertRaises(SystemExit) as stopped:
                self.make(job(id="trial/other", folder=folder))
            self.assertIn("holds the files of trial/chest", str(stopped.exception))
        self.assertEqual(make_mesh.lock.check(self.root, []), [], "nothing was removed")

    def test_a_program_that_is_not_installed_is_named(self) -> None:
        status, said = make_mesh.execute(["no-such-program-anywhere"])
        self.assertEqual((status, said), (127, "no-such-program-anywhere was not found."))


if __name__ == "__main__":
    unittest.main()
