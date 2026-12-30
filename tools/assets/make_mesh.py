"""Makes one mesh asset from words: picture, mesh, colour, clean-up, review sheets and lock entry.

A humanoid is also rigged and given the shared bone map. Nothing is asked on the way. The files
are made in the folder's work/ folder and take the place of the asset's earlier files only when
all of them are there, at the import step: a run that fails before that leaves the asset and its
lock entry as they were. A step that fails stops the run, and --from starts again at that step
with the files already made, given the same words and numbers as before.

Usage: python3 tools/assets/make_mesh.py --id <asset id> --text "<what to draw>" --seed <n>
           --kind prop|humanoid|creature --height <metres> --folder <folder under assets/>
           [--mesh-seed <n>] [--triangles <count>] [--turn <degrees>] [--take <n>] [--from <step>]

The TRELLIS.2 Mac port is looked for in $TRELLIS_MAC, then beside the repository as trellis-mac.
Godot is $GODOT, or godot on the PATH, as in tools/check.sh.
The steps and what each needs are in docs/asset-pipeline.md.
"""

import argparse
import dataclasses
import datetime
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time
from typing import Callable

import lock

# The triangles of a finished mesh [D94]. A prop's count is the trial's and is not decided.
KINDS = {"prop": 3000, "humanoid": 6000, "creature": 6000}
# The side of a finished mesh's colour texture, in pixels [D94].
CLEAN_TEXTURE = 512
BONE_MAP = "res://assets/animation/generated_humanoid_bone_map.tres"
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
# The mesh model paints in the wrong colours, so the picture's colours are always carried over.
MESH = {"pipeline": "512", "texture": 1024, "colour": "carried over from the picture"}
PYTHON_WITH = ["uv", "run", "-q", "--with", "numpy", "--with", "scipy", "--with", "pillow"]
SOLID_WITH = PYTHON_WITH + ["--with", "trimesh", "--with", "scikit-image"]
COLOUR_WITH = PYTHON_WITH + ["--with", "pygltflib==1.16.5"]
# Without the exit code a Blender script that raises still ends as a success.
BLENDER = ["blender", "--background", "--python-exit-code", "1", "--python"]
# Where the files are made. The generated mesh and the solid stay there and are not kept in the
# repository; the others are copied to the asset's folder at the import step.
WORK = "work"
KEPT = ["concept.png", "cutout.png", "clean.glb", "sheet_mesh.png", "sheet_clean.png"]
KEPT_OF_A_RIG = ["rigged.glb", "sheet_poses.png"]
IMPORTED = ["clean.glb.import", "clean_colour.png"]
IMPORTED_OF_A_RIG = ["rigged.glb.import", "rigged_colour.png"]
# What the run was asked for, kept so that --from can tell whether it is the same asset.
ASKED = WORK + "/job.json"
# The step that first uses each thing asked for. --from a later step must not change it.
FIRST_USED = {
    "id": "concept",
    "folder": "concept",
    "kind": "concept",
    "text": "concept",
    "seed": "concept",
    "mesh_seed": "mesh",
    "height": "clean",
    "triangles": "clean",
    "turn": "clean",
    "texture": "clean",
}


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
    # 0 means: count on from the asset's last take.
    take: int = 0
    # Below zero means: the same seed as the picture.
    mesh_seed: int = -1

    def __post_init__(self) -> None:
        if self.kind not in KINDS:
            sys.exit("Unknown kind %s. Use one of %s." % (self.kind, ", ".join(KINDS)))
        # The folder is read by its parts, so that no ".." can lead out of assets/ or make a
        # folder elsewhere look like a trial's.
        parts = pathlib.PurePosixPath(self.folder).parts
        if len(parts) < 2 or parts[0] != lock.FOLDER.strip("/") or ".." in parts:
            sys.exit("The folder must be a folder under %s, written without '..'" % lock.FOLDER)
        self.folder = "/".join(parts)
        # A number that cannot be meant is refused here, before a minute of work is spent on it.
        wrong = [
            name
            for name, right in [
                ("seed", self.seed >= 0),
                ("height", self.height > 0),
                ("triangles", self.triangles >= 0),
                ("take", self.take >= 0),
                ("mesh seed", self.mesh_seed >= -1),
            ]
            if not right
        ]
        if wrong:
            sys.exit("Not a number this can be made with: %s" % ", ".join(wrong))

    def kept(self) -> list[str]:
        """The files made in the work folder that become the asset's."""
        return KEPT + (KEPT_OF_A_RIG if self.kind == "humanoid" else [])

    def triangle_count(self) -> int:
        return self.triangles or KINDS[self.kind]

    def seed_of_the_mesh(self) -> int:
        return self.seed if self.mesh_seed < 0 else self.mesh_seed

    def asked(self) -> dict:
        """What decides the asset's files, with the defaults filled in."""
        told = dataclasses.asdict(self)
        told.pop("take")
        told["triangles"] = self.triangle_count()
        told["mesh_seed"] = self.seed_of_the_mesh()
        # Not asked for, but it decides the files: an asset made at another size is cleaned again.
        told["texture"] = CLEAN_TEXTURE
        return told


@dataclasses.dataclass
class Step:
    name: str
    commands: list[list[str]] = dataclasses.field(default_factory=list)
    # The files the step must leave, named from the asset's folder. They are removed before it
    # runs, so a step that fails cannot pass off the files of an earlier run as its own.
    outputs: list[str] = dataclasses.field(default_factory=list)


def steps(
    job: Job, root: pathlib.Path, trellis: pathlib.Path, start: str = "", godot: str = "godot"
) -> list[Step]:
    """Every step of the job in order, each with the commands it runs."""
    folder = root / job.folder
    tools = root / "tools"

    def at(name: str) -> str:
        return str(folder / WORK / name)

    def made(*files: str) -> list[str]:
        return [WORK + "/" + file for file in files]

    def sheet(source: str, target: str) -> list[str]:
        return BLENDER + [str(tools / "blender/render_views.py"), "--", at(source), at(target)]

    raw = "mesh.glb"
    coloured = "coloured.glb"
    solid = "solid.ply"
    plan = [
        Step(
            "concept",
            [
                ["mflux-generate-flux2", "--model", "flux2-klein-4b"]
                + ["--steps", str(PICTURE["steps"]), "--seed", str(job.seed)]
                + ["--width", str(PICTURE["width"]), "--height", str(PICTURE["height"])]
                + ["--output", at("concept.png"), "--prompt", job.text]
            ],
            made("concept.png"),
        ),
        Step(
            "cutout",
            [
                PYTHON_WITH
                + ["python", str(tools / "assets/cut_out.py"), at("concept.png"), at("cutout.png")]
            ],
            made("cutout.png"),
        ),
        Step(
            "mesh",
            [
                [str(trellis / ".venv/bin/python"), str(tools / "assets/trellis_generate.py")]
                + [str(trellis), at("cutout.png"), "--seed", str(job.seed_of_the_mesh())]
                + ["--pipeline-type", MESH["pipeline"], "--texture-size", str(MESH["texture"])]
                + ["--output", at("mesh")]
            ],
            made(raw),
        ),
        Step(
            "colour",
            [
                COLOUR_WITH
                + ["python", str(tools / "assets/colour_from_picture.py")]
                + [at(raw), at("cutout.png"), at(coloured)]
            ],
            made(coloured),
        ),
        Step(
            "solid",
            [SOLID_WITH + ["python", str(tools / "assets/solidify.py"), at(raw), at(solid)]],
            made(solid),
        ),
        Step(
            "clean",
            [
                BLENDER
                + [str(tools / "blender/normalise.py"), "--", at(coloured), at(solid), at("clean.glb")]
                + ["--height", str(job.height), "--triangles", str(job.triangle_count())]
                + ["--turn", str(job.turn), "--texture", str(CLEAN_TEXTURE)]
            ],
            made("clean.glb"),
        ),
        Step(
            "sheets",
            [sheet(coloured, "sheet_mesh.png"), sheet("clean.glb", "sheet_clean.png")],
            made("sheet_mesh.png", "sheet_clean.png"),
        ),
    ]
    godot_import = [godot, "--path", str(root), "--headless", "--import"]
    if job.kind == "humanoid":
        rig = BLENDER + [str(tools / "blender/rig_humanoid.py"), "--", at("clean.glb")]
        rigged = [at("rigged.glb"), at("sheet_poses.png")]
        plan.append(Step("rig", [rig + rigged], made("rigged.glb", "sheet_poses.png")))
        # Godot writes each mesh's colour as a picture of its own beside it.
        plan.append(Step("import", [godot_import], IMPORTED + IMPORTED_OF_A_RIG))
        # The settings are fresh from the import step, so the bone map can be written into them.
        plan.append(Step("bones", [godot_import]))
    else:
        plan.append(Step("import", [godot_import], IMPORTED))
    plan.append(Step("lock"))
    if start:
        known = [step.name for step in plan]
        if start not in known:
            sys.exit("Unknown step %s. This job has: %s." % (start, ", ".join(known)))
        plan = plan[known.index(start) :]
    return plan


def changed_since(before: dict, job: Job, start: str, order: list[str]) -> list[str]:
    """What is asked for differently now, of the things a step before `start` already used."""
    now = job.asked()
    return [
        name
        for name, first in FIRST_USED.items()
        if order.index(first) < order.index(start) and before.get(name) != now[name]
    ]


def taken_by_another(job: Job, entries: dict) -> str:
    """Why the job's id or folder is not its to use, going by the lock. Empty when it is."""
    inside = job.folder + "/"
    for name, made in entries.items():
        files = [item["file"] for item in made.get("saved", [])]
        if name == job.id and not all(file.startswith(inside) for file in files):
            return "The id %s is another asset's in the lock. Choose another id." % job.id
        if name != job.id and any(file.startswith(inside) for file in files):
            return "The folder %s holds the files of %s. Choose another folder." % (job.folder, name)
    return ""


def take_number(job: Job, entries: dict) -> int:
    """The take given, or the asset's last take, counted on when it is made from something new."""
    if job.take:
        return job.take
    last = entries.get(job.id)
    if last is None:
        return 1
    same = (
        last.get("seed") == job.seed
        and last.get("inputs", {}).get("text") == job.text
        and last.get("inputs", {}).get("mesh", {}).get("seed", last.get("seed")) == job.seed_of_the_mesh()
    )
    return last.get("take", 1) + (0 if same else 1)


def entry(job: Job, files: list[str], today: str, take: int = 1) -> dict:
    """The lock entry of a finished job, without its checksums."""
    clean = {
        "height": job.height,
        "triangles": job.triangle_count(),
        "turn": job.turn,
        "texture": CLEAN_TEXTURE,
    }
    mesh: dict = dict(MESH)
    if job.seed_of_the_mesh() != job.seed:
        mesh["seed"] = job.seed_of_the_mesh()
    inputs: dict = {"text": job.text, **PICTURE, "mesh": mesh, "clean": clean}
    if job.kind == "humanoid":
        inputs["rig"] = "humanoid"
    made: dict = {
        "origin": "generated",
        "models": MODELS,
        "seed": job.seed,
        "take": take,
        "inputs": inputs,
        "edits": "none",
        "at": today,
    }
    if (job.folder + "/").startswith(lock.TRIAL_FOLDER):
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
    written = settings.replace("_subresources={}", retarget)
    if BONE_MAP not in written:
        sys.exit("The import settings already hold other settings; the bone map was not written.")
    return written


def write_bone_map(job: Job, root: pathlib.Path) -> pathlib.Path:
    """Writes the bone map into the rig's import settings and removes what Godot imported.

    Godot does not always notice that settings changed a moment after it read them. With its
    imported file gone it has to import again. Returns that file, for the caller to look for.
    """
    settings = root / job.folder / "rigged.glb.import"
    if not settings.is_file():
        sys.exit("%s is not there. Start again with --from import" % settings.name)
    text = with_bone_map(settings.read_text())
    settings.write_text(text)
    paths = [line for line in text.splitlines() if line.startswith('path="res://')]
    if not paths:
        sys.exit("The import settings do not say where Godot put the imported rig.")
    imported = root / paths[0].removeprefix('path="res://').rstrip('"')
    imported.unlink(missing_ok=True)
    return imported


def own_files(job: Job, root: pathlib.Path) -> list[pathlib.Path]:
    """The asset's files: everything in its folder but the working files."""
    folder = root / job.folder
    return [
        path
        for path in sorted(folder.rglob("*"))
        if path.is_file() and WORK not in path.relative_to(folder).parts
    ]


def write_lock(job: Job, root: pathlib.Path, today: str) -> None:
    """Writes the job's entry with the checksums of its own files. No other entry is touched."""
    entries = lock.read(root)
    if taken_by_another(job, entries):
        sys.exit(taken_by_another(job, entries))
    files = [
        str(path.relative_to(root))
        for path in own_files(job, root)
        if not path.name.endswith(lock.NOT_ASSETS) and not path.name.startswith(".")
    ]
    made = entry(job, files, today, take_number(job, entries))
    for saved in made["saved"]:
        saved["sha"] = lock.sha_of(root / saved["file"])
    entries[job.id] = made
    lock.write(root, entries)


def place(job: Job, root: pathlib.Path) -> None:
    """Puts the files made in the work folder in place of the asset's earlier files."""
    folder = root / job.folder
    missing = [name for name in job.kept() if not (folder / WORK / name).is_file()]
    if missing:
        sys.exit(
            "%s: not made yet: %s. Start again at the step that makes them."
            % (job.id, ", ".join(missing))
        )
    for path in own_files(job, root):
        path.unlink()
    for name in job.kept():
        shutil.copyfile(folder / WORK / name, folder / name)


def execute(command: list[str]) -> tuple[int, str]:
    """Runs a command. Returns its exit status and the end of what it printed."""
    try:
        done = subprocess.run(command, capture_output=True, text=True)
    except FileNotFoundError:
        return 127, "%s was not found." % command[0]
    return done.returncode, done.stdout[-3000:] + done.stderr[-3000:]


def prepare(job: Job, root: pathlib.Path, start: str, order: list[str]) -> None:
    """Starts the asset over, or checks that a run from a later step is of the same asset."""
    folder = root / job.folder
    if taken_by_another(job, lock.read(root)):
        sys.exit(taken_by_another(job, lock.read(root)))
    asked = folder / ASKED
    if not start or start == order[0]:
        # Only the work folder is emptied. The asset's own files stay until the new ones are made.
        shutil.rmtree(folder / WORK, ignore_errors=True)
        (folder / WORK).mkdir(parents=True)
        # Godot is kept out of the working files: it would import the large generated mesh.
        (folder / WORK / ".gdignore").touch()
        asked.write_text(json.dumps(job.asked()))
        return
    if not asked.is_file():
        sys.exit("There is no record of an earlier run in %s. Run without --from." % job.folder)
    changed = changed_since(json.loads(asked.read_text()), job, start, order)
    if changed:
        sys.exit(
            "Not the same as the earlier run: %s. Give what was given then, or run without --from."
            % ", ".join(changed)
        )
    asked.write_text(json.dumps(job.asked()))


def run(
    job: Job,
    root: pathlib.Path,
    trellis: pathlib.Path,
    start: str = "",
    godot: str = "godot",
    execute: Callable[[list[str]], tuple[int, str]] = execute,
) -> None:
    folder = root / job.folder
    order = [step.name for step in steps(job, root, trellis, "", godot)]
    plan = steps(job, root, trellis, start, godot)
    prepare(job, root, start, order)
    for step in plan:
        began = time.monotonic()
        again = "Start again with --from %s" % step.name
        for output in step.outputs:
            (folder / output).unlink(missing_ok=True)
        if step.name == "import":
            place(job, root)
        imported = write_bone_map(job, root) if step.name == "bones" else None
        if step.name == "lock":
            write_lock(job, root, datetime.date.today().isoformat())
        for command in step.commands:
            status, said = execute(command)
            if status != 0:
                print(said)
                sys.exit("%s: the %s step failed. %s" % (job.id, step.name, again))
        missing = [output for output in step.outputs if not (folder / output).is_file()]
        if missing:
            sys.exit(
                "%s: the %s step did not write %s. %s"
                % (job.id, step.name, ", ".join(missing), again)
            )
        if imported is not None and not imported.is_file():
            sys.exit("%s: Godot did not import the rig with its bone map. %s" % (job.id, again))
        if step.name == "mesh":
            # The port also writes the mesh as text, at ten times the size. It is not used.
            (folder / WORK / "mesh.obj").unlink(missing_ok=True)
        print("STEP %s %s %.0f s" % (job.id, step.name, time.monotonic() - began), flush=True)


def port_places(root: pathlib.Path, shared_git: str, environment: dict) -> list[pathlib.Path]:
    """Where the TRELLIS port is looked for, in order.

    In a git worktree the repository's own folder is not this one, so the folder that holds the
    shared .git is tried as well.
    """
    places = []
    if environment.get("TRELLIS_MAC"):
        places.append(pathlib.Path(environment["TRELLIS_MAC"]))
    places.append(root.parent / "trellis-mac")
    if shared_git:
        places.append(pathlib.Path(shared_git).resolve().parent.parent / "trellis-mac")
    return places


def find_port(root: pathlib.Path) -> pathlib.Path:
    asked = subprocess.run(
        ["git", "rev-parse", "--path-format=absolute", "--git-common-dir"],
        cwd=root,
        capture_output=True,
        text=True,
    )
    places = port_places(root, asked.stdout.strip(), dict(os.environ))
    for place in places:
        if (place / ".venv/bin/python").is_file():
            return place
    sys.exit(
        "The TRELLIS.2 Mac port was not found in: %s. Set TRELLIS_MAC to its folder."
        % ", ".join(str(place) for place in places)
    )


def programs(plan: list[Step]) -> set[str]:
    """The programs the steps of a plan start, but for the port's own Python."""
    started = {command[0] for step in plan for command in step.commands}
    return {name for name in started if not name.endswith("/.venv/bin/python")}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--id", required=True)
    parser.add_argument("--text", required=True)
    parser.add_argument("--seed", type=int, required=True)
    parser.add_argument("--kind", required=True)
    parser.add_argument("--height", type=float, required=True)
    parser.add_argument("--folder", required=True)
    parser.add_argument("--mesh-seed", type=int, default=-1)
    parser.add_argument("--triangles", type=int, default=0)
    parser.add_argument("--turn", type=float, default=0.0)
    parser.add_argument("--take", type=int, default=0)
    parser.add_argument("--from", dest="start", default="")
    options = vars(parser.parse_args())
    start = options.pop("start")
    root = pathlib.Path(__file__).resolve().parents[2]
    job = Job(**options)
    godot = os.environ.get("GODOT", "godot")
    plan = steps(job, root, pathlib.Path("port"), start, godot)
    absent = sorted(name for name in programs(plan) if shutil.which(name) is None)
    if absent:
        sys.exit("Not found: %s" % ", ".join(absent))
    # The port is only looked for when the mesh is to be made.
    port = find_port(root) if "mesh" in [step.name for step in plan] else pathlib.Path("port")
    run(job, root, port, start, godot)


if __name__ == "__main__":
    main()
