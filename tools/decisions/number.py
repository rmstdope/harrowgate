"""Hands out decision numbers, so two branches can never use the same one.

A number is claimed on origin before it is written: the claim is the ref refs/decisions/D<n>,
which git creates for one caller only, and it names the branch. Claims are never removed, so an
unused number stays a gap.

Usage, from anywhere in the repository:
    python3 tools/decisions/number.py claim   prints the number this branch may use
    python3 tools/decisions/number.py check   fails if docs/decisions.md breaks the rule
"""

import os
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

LOG = "docs/decisions.md"
MAIN = "main"
CLAIMS = "refs/decisions/"
# A heading can carry more than one number, as "D40 / D55." does.
HEADING = re.compile(r"^#{2,4}\s+(D\d+(?:\s*/\s*D\d+)*)\b(.*)$", re.MULTILINE)


class Refused(Exception):
    pass


def git(*args, stdin=None):
    result = subprocess.run(["git", *args], input=stdin, capture_output=True, text=True)
    if result.returncode != 0:
        raise Refused(f"git {' '.join(args)} failed:\n{result.stderr.strip()}")
    return result.stdout.strip()


def headings(text):
    """The decision entries of the log, as (number, title) pairs."""
    return [
        (int(number), title.strip())
        for numbers, title in HEADING.findall(text)
        for number in re.findall(r"\d+", numbers)
    ]


def local_headings():
    root = Path(git("rev-parse", "--show-toplevel"))
    return headings((root / LOG).read_text(encoding="utf-8"))


def main_headings():
    try:
        git("fetch", "--quiet", "origin", MAIN)
        revision = "FETCH_HEAD"
    except Refused:
        revision = f"refs/remotes/origin/{MAIN}"
        print(f"warning: origin not reached; comparing with the last {MAIN} seen", file=sys.stderr)
    return headings(git("show", f"{revision}:{LOG}"))


def claimed_numbers():
    lines = git("ls-remote", "origin", CLAIMS + "*").splitlines()
    names = (line.split()[1].removeprefix(CLAIMS) for line in lines)
    return {int(name[1:]) for name in names if re.fullmatch(r"D\d+", name)}


def claimant(number):
    """The branch that claimed a number."""
    git("fetch", "--quiet", "origin", f"{CLAIMS}D{number}")
    subject = git("log", "-1", "--format=%s", "FETCH_HEAD")
    return subject.removeprefix(f"D{number} claimed for ")


def current_branch():
    # A pull request is checked out detached in CI, which names its branch here instead.
    return os.environ.get("GITHUB_HEAD_REF") or git("branch", "--show-current")


def claim():
    branch = current_branch()
    if branch in ("", MAIN):
        raise Refused("A number is claimed for a branch. Create your branch first, then claim.")
    taken = claimed_numbers()
    taken.update(number for number, _ in local_headings() + main_headings())
    number = max(taken, default=0) + 1
    empty_tree = git("mktree", stdin="")
    while True:
        commit = git("commit-tree", empty_tree, "-m", f"D{number} claimed for {branch}")
        ref = f"{CLAIMS}D{number}"
        try:
            # An empty expected value: the push succeeds only if nobody has created the ref.
            git("push", "--quiet", f"--force-with-lease={ref}:", "origin", f"{commit}:{ref}")
        except Refused:
            if number not in claimed_numbers():
                raise
            number += 1
            continue
        print(f"D{number}")
        return


def problems():
    entries = local_headings()
    found = [
        f"D{number} is used {count} times in {LOG}."
        for number, count in sorted(Counter(number for number, _ in entries).items())
        if count > 1
    ]
    on_main = main_headings()
    added = [entry for entry in entries if entry not in on_main]
    if not added:
        return found
    branch = current_branch()
    taken_on_main = {number for number, _ in on_main}
    claimed = claimed_numbers()
    for number, _ in added:
        if number in taken_on_main:
            found.append(f"D{number} is already on {MAIN} with another title.")
        elif number not in claimed:
            found.append(f"D{number} is not claimed.")
        elif (owner := claimant(number)) != branch:
            found.append(f"D{number} is claimed for {owner}, not for {branch or 'this checkout'}.")
    return found


def check():
    found = problems()
    if found:
        advice = "Take a number with: python3 tools/decisions/number.py claim"
        raise Refused("\n".join(found + [advice]))


def main(argv):
    commands = {"claim": claim, "check": check}
    if len(argv) != 1 or argv[0] not in commands:
        print("usage: number.py claim|check", file=sys.stderr)
        return 2
    try:
        commands[argv[0]]()
    except Refused as refusal:
        print(refusal, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
