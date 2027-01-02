"""The paths content-studio.json names for Content Studio's meshes, for the Python tools.

The game's own reader is src/game/studio_project.gd.
"""

import json
import pathlib
import sys
import typing

FILE = "content-studio.json"


class Meshes(typing.NamedTuple):
    # Both relative to the repository root.
    folder: str
    manifest: str


def meshes(root: pathlib.Path) -> Meshes:
    """Where the studio writes its meshes and their manifest. Exits when the file does not say."""
    try:
        said = json.loads((root / FILE).read_text())["meshes"]
        folder, manifest = said["clips"], said["manifest"]
    except (OSError, ValueError, KeyError, TypeError):
        folder = manifest = None
    if not (isinstance(folder, str) and isinstance(manifest, str) and folder and manifest):
        sys.exit("%s: cannot read meshes.clips and meshes.manifest" % FILE)
    return Meshes(folder.rstrip("/"), manifest)
