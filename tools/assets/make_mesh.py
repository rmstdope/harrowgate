"""Makes one mesh asset from words: picture, mesh, clean-up, review sheets and lock entry.

A humanoid is also rigged and given the shared bone map. Nothing is asked on the way; a step
that fails stops the run, and --from starts again at a later step with the files already there.

Usage: python3 tools/assets/make_mesh.py --id <asset id> --text "<what to draw>" --seed <n>
           --kind prop|humanoid|creature --height <metres> --folder <folder under assets/>
           [--triangles <count>] [--turn <degrees>] [--take <n>] [--from <step>]

The TRELLIS.2 Mac port is looked for in $TRELLIS_MAC, or beside the repository as trellis-mac.
The steps and what each needs are in docs/asset-pipeline.md.
"""

import argparse
import dataclasses
import datetime
import os
import pathlib
import subprocess
import sys
import time

import lock

KINDS = {"prop": 3000, "humanoid": 12000, "creature": 12000}
BONE_MAP = "res://assets/trial/animation/generated_humanoid_bone_map.tres"
MODELS = [
    {"step": "concept", "name": "FLUX.2 [klein] 4B", "licence": "Apache-2.0"},
    {"step": "mesh", "name": "TRELLIS.2-4B", "licence": "MIT"},
    {
        "step": "mesh",
        "name": "DINOv3 ViT-L/16 (facebook/dinov3-vitl16-pretrain-lvd1689m)",
        "licence": "DINOv3-License",
    },
]
PICTURE = {"width": 1024, "height": 1024, "steps": 4}
MESH = {"pipeline": "512", "texture": 1024}
PYTHON_WITH = ["uv", "run", "-q", "--with", "numpy", "--with", "scipy", "--with", "pillow"]
SOLID_WITH = PYTHON_WITH + ["--with", "trimesh", "--with", "scikit-image"]
# The generated mesh and the solid are steps on the way and are not kept in the repository.
WORK = "work"


@dataclasses.dataclass
class Job:
    id: str
    text: str
    seed: int
    kind: str
    height: float
    folder: str
    triangles: int = 0
    turn: float = 0.0
    take: int = 1

    def __post_init__(self) -> None:
        if self.kind not in KINDS:
            sys.exit("Unknown kind %s. Use one of %s." % (self.kind, ", ".join(KINDS)))
        if not self.folder.startswith(lock.FOLDER):
            sys.exit("The folder must be under %s" % lock.FOLDER)

    def triangle_count(self) -> int:
        return self.triangles or KINDS[self.kind]


@dataclasses.dataclass
class Step:
    name: str
    commands: list[list[str]] = dataclasses.field(default_factory=list)


def steps(job: Job, root: pathlib.Path, trellis: pathlib.Path, start: str = "") -> list[Step]:
    """Every step of the job in order, each with the commands it runs."""
    folder = root / job.folder
    tools = root / "tools"
    blender = ["blender", "--background", "--python"]

    def at(name: str) -> str:
        return str(folder / name)

    def sheet(source: str, target: str) -> list[str]:
        return blender + [str(tools / "blender/render_views.py"), "--", at(source), at(target)]

    plan = [
        Step(
            "concept",
            [
                ["mflux-generate-flux2", "--model", "flux2-klein-4b"]
                + ["--steps", str(PICTURE["steps"]), "--seed", str(job.seed)]
                + ["--width", str(PICTURE["width"]), "--height", str(PICTURE["height"])]
                + ["--output", at("concept.png"), "--prompt", job.text]
            ],
        ),
        Step(
            "cutout",
            [PYTHON_WITH + ["python", str(tools / "assets/cut_out.py"), at("concept.png"), at("cutout.png")]],
        ),
        Step(
            "mesh",
            [
                [str(trellis / ".venv/bin/python"), str(tools / "assets/trellis_generate.py")]
                + [str(trellis), at("cutout.png"), "--seed", str(job.seed)]
                + ["--pipeline-type", MESH["pipeline"], "--output", at(WORK + "/mesh")]
            ],
        ),
        Step(
            "solid",
            [
                SOLID_WITH
                + ["python", str(tools / "assets/solidify.py"), at(WORK + "/mesh.glb")]
                + [at(WORK + "/solid.ply")]
            ],
        ),
        Step(
            "clean",
            [
                blender
                + [str(tools / "blender/normalise.py"), "--", at(WORK + "/mesh.glb")]
                + [at(WORK + "/solid.ply"), at("clean.glb"), "--height", str(job.height)]
                + ["--triangles", str(job.triangle_count()), "--turn", str(job.turn)]
            ],
        ),
        Step("sheets", [sheet(WORK + "/mesh.glb", "sheet_mesh.png"), sheet("clean.glb", "sheet_clean.png")]),
    ]
    godot_import = ["godot", "--path", str(root), "--headless", "--import"]
    if job.kind == "humanoid":
        rig = blender + [str(tools / "blender/rig_humanoid.py"), "--", at("clean.glb")]
        plan.append(Step("rig", [rig + [at("rigged.glb"), at("sheet_poses.png")]]))
        plan += [Step("import", [godot_import]), Step("bones", [godot_import])]
    else:
        plan.append(Step("import", [godot_import]))
    plan.append(Step("lock"))
    if start:
        known = [step.name for step in plan]
        if start not in known:
            sys.exit("Unknown step %s. This job has: %s." % (start, ", ".join(known)))
        plan = plan[known.index(start) :]
    return plan


def entry(job: Job, files: list[str], today: str) -> dict:
    """The lock entry of a finished job. The checksums are filled in by sealing."""
    clean = {"height": job.height, "triangles": job.triangle_count(), "turn": job.turn}
    inputs: dict = {"text": job.text, **PICTURE, "mesh": MESH, "clean": clean}
    if job.kind == "humanoid":
        inputs["rig"] = "humanoid"
    made: dict = {
        "origin": "generated",
        "models": MODELS,
        "seed": job.seed,
        "take": job.take,
        "inputs": inputs,
        "edits": "none",
        "at": today,
    }
    if job.folder.startswith(lock.TRIAL_FOLDER):
        made["trial"] = True
    made["saved"] = [{"file": file, "sha": ""} for file in sorted(files)]
    return made


def with_bone_map(settings: str) -> str:
    """A rigged humanoid's import settings with the shared bone map, as Godot's editor writes it."""
    retarget = (
        '_subresources={\n"nodes": {\n"PATH:Skeleton/Skeleton3D": {\n'
        '"retarget/bone_map": Resource("%s"),\n'
        '"retarget/rest_fixer/fix_silhouette/enable": true\n}\n}\n}' % BONE_MAP
    )
    return settings.replace("_subresources={}", retarget)


def write_bone_map(job: Job, root: pathlib.Path) -> None:
    settings = root / job.folder / "rigged.glb.import"
    settings.write_text(with_bone_map(settings.read_text()))


def write_lock(job: Job, root: pathlib.Path) -> None:
    folder = root / job.folder
    files = [
        str(path.relative_to(root))
        for path in folder.rglob("*")
        if path.is_file() and WORK not in path.relative_to(folder).parts
        if not path.name.endswith(lock.NOT_ASSETS)
    ]
    entries = lock.read(root)
    entries[job.id] = entry(job, files, datetime.date.today().isoformat())
    lock.write(root, entries)
    lock.seal(root)


def run(job: Job, root: pathlib.Path, trellis: pathlib.Path, start: str) -> None:
    (root / job.folder / WORK).mkdir(parents=True, exist_ok=True)
    # Godot is kept out of the working files: it would import the large generated mesh.
    (root / job.folder / WORK / ".gdignore").touch()
    for step in steps(job, root, trellis, start):
        began = time.monotonic()
        if step.name == "bones":
            write_bone_map(job, root)
        if step.name == "lock":
            write_lock(job, root)
        for command in step.commands:
            done = subprocess.run(command, capture_output=True, text=True)
            if done.returncode != 0:
                print(done.stdout[-3000:] + done.stderr[-3000:])
                sys.exit("%s: the %s step failed. Start again with --from %s" % (job.id, step.name, step.name))
        if step.name == "mesh":
            # The port also writes the mesh as text, at ten times the size. It is not used.
            (root / job.folder / WORK / "mesh.obj").unlink(missing_ok=True)
        print("STEP %s %s %.0f s" % (job.id, step.name, time.monotonic() - began), flush=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--id", required=True)
    parser.add_argument("--text", required=True)
    parser.add_argument("--seed", type=int, required=True)
    parser.add_argument("--kind", required=True)
    parser.add_argument("--height", type=float, required=True)
    parser.add_argument("--folder", required=True)
    parser.add_argument("--triangles", type=int, default=0)
    parser.add_argument("--turn", type=float, default=0.0)
    parser.add_argument("--take", type=int, default=1)
    parser.add_argument("--from", dest="start", default="")
    options = vars(parser.parse_args())
    start = options.pop("start")
    root = pathlib.Path(__file__).resolve().parents[2]
    trellis = pathlib.Path(os.environ.get("TRELLIS_MAC", root.parent / "trellis-mac"))
    run(Job(**options), root, trellis, start)


if __name__ == "__main__":
    main()
