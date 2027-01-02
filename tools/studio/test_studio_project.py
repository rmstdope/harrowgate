import fnmatch
import json
import pathlib
import re
import subprocess
import tempfile
import unittest

import studio_project


REPOSITORY = pathlib.Path(__file__).resolve().parents[2]


def git_says(*arguments: str) -> str:
    return subprocess.run(
        ["git", *arguments], cwd=REPOSITORY, capture_output=True, text=True, check=False
    ).stdout


def copies_wrong(folder: str) -> list[str]:
    """What still names another mesh folder than [param folder], where a copy has to stay."""
    wrong = []
    # The asset lock check looks for unrecorded files under assets/ only.
    if not folder.startswith("assets/"):
        wrong.append("%s is not under assets/" % folder)
    # CI downloads only some of the LFS files.
    workflow = (REPOSITORY / ".github/workflows/ci.yml").read_text()
    included = re.search(r'--include="([^"]*)"', workflow)
    mesh = folder + "/a-mesh.glb"
    if not included or not any(fnmatch.fnmatch(mesh, p) for p in included[1].split(",")):
        wrong.append(".github/workflows/ci.yml does not fetch %s" % mesh)
    if not git_says("check-attr", "filter", "--", mesh).endswith(": lfs\n"):
        wrong.append(".gitattributes does not keep %s in Git LFS" % mesh)
    # The studio's preview pictures stay out of the repository.
    for preview in (folder + "/a-mesh.png", folder + "/a-mesh.png.import"):
        if not git_says("check-ignore", "--no-index", "--", preview):
            wrong.append(".gitignore does not leave out %s" % preview)
    return wrong


class CopiesTest(unittest.TestCase):
    def test_the_copies_name_the_folder_the_project_file_names(self) -> None:
        self.assertEqual(copies_wrong(studio_project.meshes(REPOSITORY).folder), [])

    def test_each_copy_is_named_when_the_folder_moves(self) -> None:
        wrong = "\n".join(copies_wrong("elsewhere/meshes"))

        for copy in ("under assets/", "ci.yml", ".gitattributes", "a-mesh.png\n", "png.import"):
            self.assertIn(copy, wrong)


class StudioProjectTest(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name)

    def write(self, text: str) -> None:
        (self.root / studio_project.FILE).write_text(text)

    def test_it_reads_the_mesh_folder_and_manifest(self) -> None:
        self.write(json.dumps({"meshes": {"clips": "assets/made/", "manifest": "assets/m.json"}}))

        self.assertEqual(studio_project.meshes(self.root), ("assets/made", "assets/m.json"))

    def test_a_file_that_does_not_name_them_is_refused(self) -> None:
        for text in ["{ nonsense", "[]", "{}", '{"meshes": {"clips": "", "manifest": "m"}}']:
            self.write(text)
            with self.assertRaises(SystemExit, msg=text) as stopped:
                studio_project.meshes(self.root)
            self.assertIn("content-studio.json", str(stopped.exception))

    def test_a_missing_file_is_refused(self) -> None:
        with self.assertRaises(SystemExit):
            studio_project.meshes(self.root)


if __name__ == "__main__":
    unittest.main()
