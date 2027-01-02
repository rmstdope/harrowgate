#!/usr/bin/env python3
"""Gives each humanoid chosen in Content Studio the shared bone map, before Godot imports it.

The studio writes the GLB and its manifest only. Without the bone map the shared animations do not
move the figure, so this writes it into the GLB's import settings. Commit that file with the GLB.
Run by tools/play.sh. A humanoid that already has it is left alone.
"""

import json
import pathlib
import sys

import studio_project

ROOT = pathlib.Path(__file__).resolve().parents[2]
BONE_MAP = "res://assets/animation/generated_humanoid_bone_map.tres"
# What Godot needs to take these for a model's settings. It fills in the rest.
NEW = '[remap]\n\nimporter="scene"\ntype="PackedScene"\n\n[params]\n\n_subresources={}\n'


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


def prepare(root: pathlib.Path) -> list[str]:
    """Writes the settings of every chosen humanoid. Returns a line for each it could not."""
    project = studio_project.meshes(root)
    folder = root / project.folder
    try:
        manifest = json.loads((root / project.manifest).read_text())
        files = [e["file"] for e in manifest.values() if e.get("kind") == "humanoid"]
    except (OSError, ValueError, AttributeError, KeyError):
        # No choice, or a manifest the game itself reports.
        return []
    said = []
    for name in files:
        glb = folder / name
        if not glb.is_file():
            continue
        settings = folder / (name + ".import")
        text = settings.read_text() if settings.is_file() else NEW
        if BONE_MAP in text:
            continue
        if "_subresources={}" not in text:
            said.append("%s holds other settings; the bone map was not written." % settings)
            continue
        settings.write_text(with_bone_map(text))
        # Godot does not always notice changed settings; with its file gone it imports again.
        for line in text.splitlines():
            if line.startswith('path="res://'):
                (root / line.removeprefix('path="res://').rstrip('"')).unlink(missing_ok=True)
    return said


if __name__ == "__main__":
    for line in prepare(ROOT):
        print(line, file=sys.stderr)
