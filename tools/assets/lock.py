"""The asset lock: what every file under assets/ was made from, and the check that reads it.

assets/lock.json is an object keyed by asset id, one entry on a line. Its fields are described
in docs/asset-pipeline.md.

Usage: python3 tools/assets/lock.py check    every asset has a valid entry; exits 1 if not
       python3 tools/assets/lock.py seal     records the bytes of every locked file as they are
"""

import hashlib
import json
import pathlib
import subprocess
import sys

LOCK = "assets/lock.json"
FOLDER = "assets/"
# Licences a model or a source may have. Changing this list is a decision, not a fix.
ALLOWED_LICENCES = ("MIT", "Apache-2.0", "CC0-1.0")
ORIGINS = ("generated", "sourced", "written")
# Files Godot writes beside an asset. They are not assets.
NOT_ASSETS = (".import", ".uid")
LFS_POINTER = b"version https://git-lfs.github.com/spec/v1\n"


def sha_of(path: pathlib.Path) -> str:
    """The SHA-256 of a file's bytes. A Git LFS pointer answers for the file it stands for."""
    content = path.read_bytes()
    if content.startswith(LFS_POINTER):
        for line in content.decode().splitlines():
            if line.startswith("oid sha256:"):
                return line.removeprefix("oid sha256:")
    return hashlib.sha256(content).hexdigest()


def read(root: pathlib.Path) -> dict:
    return json.loads((root / LOCK).read_text())


def entry_problems(name: str, entry: dict) -> list[str]:
    origin = entry.get("origin")
    if origin not in ORIGINS:
        return ["%s: origin %s is not one of %s" % (name, origin, ", ".join(ORIGINS))]
    needed = {
        "generated": ["models", "seed", "take", "inputs", "edits", "at"],
        "sourced": ["source", "author", "licence", "edits", "at"],
        "written": ["note", "at"],
    }[origin]
    found = ["%s: has no %s" % (name, field) for field in needed if field not in entry]
    if origin == "generated":
        if "text" not in entry.get("inputs", {"text": ""}):
            found.append("%s: has no inputs.text" % name)
        for model in entry.get("models", []):
            if model.get("licence") not in ALLOWED_LICENCES:
                found.append(
                    "%s: licence %s of %s is not allowed"
                    % (name, model.get("licence"), model.get("name"))
                )
    if origin == "sourced" and entry.get("licence") not in ALLOWED_LICENCES:
        found.append("%s: licence %s of the source is not allowed" % (name, entry.get("licence")))
    return found


def check(root: pathlib.Path, files: list[str]) -> list[str]:
    """Everything wrong with the lock, given the files that are in the repository."""
    entries = read(root)
    found: list[str] = []
    owner: dict[str, str] = {}
    for name in sorted(entries):
        entry = entries[name]
        found += entry_problems(name, entry)
        for saved in entry.get("saved", []):
            file = saved["file"]
            if file in owner:
                found.append("%s: locked twice (%s and %s)" % (file, owner[file], name))
                continue
            owner[file] = name
            path = root / file
            if not path.is_file():
                found.append("%s: locked (%s) but not there" % (file, name))
            elif sha_of(path) != saved["sha"]:
                found.append("%s: its bytes are not the ones locked (%s)" % (file, name))
    for file in files:
        if file == LOCK or file.endswith(NOT_ASSETS) or not file.startswith(FOLDER):
            continue
        if file not in owner:
            found.append("%s: no lock entry" % file)
    return found


def write(root: pathlib.Path, entries: dict) -> None:
    lines = [
        " %s: %s" % (json.dumps(name), json.dumps(entries[name], separators=(",", ":")))
        for name in sorted(entries)
    ]
    (root / LOCK).write_text("{\n" + ",\n".join(lines) + "\n}\n")


def seal(root: pathlib.Path) -> None:
    entries = read(root)
    for entry in entries.values():
        for saved in entry.get("saved", []):
            saved["sha"] = sha_of(root / saved["file"])
        entry["saved"] = sorted(entry.get("saved", []), key=lambda saved: saved["file"])
    write(root, entries)


def repository_files(root: pathlib.Path) -> list[str]:
    """Tracked files and new ones, without what .gitignore leaves out."""
    listed = subprocess.run(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "--", FOLDER],
        cwd=root,
        check=True,
        capture_output=True,
        text=True,
    )
    return sorted(line for line in listed.stdout.splitlines() if (root / line).is_file())


def main() -> None:
    root = pathlib.Path(__file__).resolve().parents[2]
    command = sys.argv[1] if len(sys.argv) > 1 else "check"
    if command == "seal":
        seal(root)
        return
    found = check(root, repository_files(root))
    for problem in found:
        print(problem)
    if found:
        print("%d problems in the asset lock. See docs/asset-pipeline.md." % len(found))
        sys.exit(1)
    print("The asset lock covers every file under %s" % FOLDER)


if __name__ == "__main__":
    main()
