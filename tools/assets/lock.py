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
# Only here may an entry be marked as a trial.
TRIAL_FOLDER = "assets/trial/"
# Licences a model or a source may have. Changing this list is a decision, not a fix.
# The second group holds the recorded exceptions: DINOv3-License is D83 in docs/decisions.md.
ALLOWED_LICENCES = ("MIT", "Apache-2.0", "CC0-1.0") + ("DINOv3-License",)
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
        if entry.get("models") == []:
            found.append("%s: names no model" % name)
        for model in entry.get("models", []):
            found += ["%s: a model has no %s" % (name, f) for f in ("step", "name") if f not in model]
            # A trial asset is never shipped, so it may record a licence that is not allowed.
            if model.get("licence") not in ALLOWED_LICENCES and not entry.get("trial"):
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
            if entry.get("trial") and not file.startswith(TRIAL_FOLDER):
                found.append("%s: a trial asset (%s) outside %s" % (file, name, TRIAL_FOLDER))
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


def trials(root: pathlib.Path) -> list[str]:
    """The entries marked as trials: made to answer a question, never to be shipped."""
    entries = read(root)
    return sorted(name for name in entries if entries[name].get("trial"))


def seal(root: pathlib.Path) -> None:
    entries = read(root)
    for name, entry in entries.items():
        for saved in entry.get("saved", []):
            if not (root / saved["file"]).is_file():
                sys.exit("%s: locked (%s) but not there" % (saved["file"], name))
            saved["sha"] = sha_of(root / saved["file"])
        entry["saved"] = sorted(entry.get("saved", []), key=lambda saved: saved["file"])
    write(root, entries)


def repository_files(root: pathlib.Path) -> list[str]:
    """Tracked files and new ones, without what .gitignore leaves out."""
    listed = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", FOLDER],
        cwd=root,
        check=True,
        capture_output=True,
        text=True,
    )
    # -z gives each path as it is; without it git quotes and escapes a name outside ASCII.
    return sorted(path for path in listed.stdout.split("\0") if path and (root / path).is_file())


def run(root: pathlib.Path, command: str) -> None:
    if command == "seal":
        seal(root)
        return
    if command != "check":
        sys.exit("Unknown command %s. Use check or seal." % command)
    found = check(root, repository_files(root))
    for problem in found:
        print(problem)
    if found:
        print("%d problems in the asset lock. See docs/asset-pipeline.md." % len(found))
        sys.exit(1)
    print("The asset lock covers every file under %s" % FOLDER)
    for name in trials(root):
        print("Not to be shipped, a trial: %s" % name)


def main() -> None:
    root = pathlib.Path(__file__).resolve().parents[2]
    run(root, sys.argv[1] if len(sys.argv) > 1 else "check")


if __name__ == "__main__":
    main()
