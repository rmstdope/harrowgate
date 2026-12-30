"""Plays the game from the command line, for the verifier. macOS only.

    python3 tools/verify/play.py start --bead <id>
    python3 tools/verify/play.py do "key d 1.5" "mouse 800 300" "click left 0.5" "shot struck"
    python3 tools/verify/play.py stop

The game takes the focus for a moment as it starts, which is then given back; after that it takes
neither the focus nor the pointer. Keys are real key events sent to the game alone. The mouse
and the gamepad never reach a window in the background, so they are sent from inside the game,
by play_driver.gd.

Steps, one quoted argument each, done in order:
    key <name> down|up|<seconds>        button <name> down|up|<seconds>   (gamepad)
    click left|right down|up|<seconds>  mouse <x> <y>                     (screenshot pixels)
    stick left|right <x> <y>            trigger left|right <value>
    wait <seconds>                      size <width> <height>
    shot <name>                         burst <name> <count> <seconds apart>
    handover  lets go of everything and gives the mouse back, for a person to play
"""

import argparse
import ctypes
import hashlib
import json
import os
import re
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SESSION = Path(tempfile.gettempdir()) / (
    "harrowgate-play-%s.json" % hashlib.sha1(str(ROOT).encode()).hexdigest()[:8]
)
START_WITHIN = 60.0
FOCUS_WITHIN = 5.0
# Seconds to wait for a reply, beyond what the command itself takes.
PATIENCE = 30.0

# macOS virtual key codes. No modifiers: they are not sent as key presses, and nothing binds one.
KEYS = {
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11,
    "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21,
    "6": 22, "5": 23, "9": 25, "7": 26, "8": 28, "0": 29, "o": 31, "u": 32, "i": 34, "p": 35,
    "return": 36, "l": 37, "j": 38, "k": 40, "n": 45, "m": 46, "tab": 48, "space": 49,
    "escape": 53, "left": 123, "right": 124, "down": 125,
    "up": 126,
}  # fmt: skip


def _held(how, press):
    """`down`, `up`, or a number of seconds to hold for."""
    if how in ("down", "up"):
        return [press(how == "down")]
    return [press(True), ("wait", float(how)), press(False)]


def _name(name):
    if not name or name.startswith(".") or "/" in name:
        raise ValueError("not a picture name: %r" % name)
    return name


def parse_step(step):
    """The actions of one step, or ValueError."""
    words = step.split()
    try:
        verb, rest = words[0], words[1:]
        if verb == "key":
            name, how = rest
            if name not in KEYS:
                raise ValueError("no such key: %s" % name)
            return _held(how, lambda down: ("key", name, down))
        if verb in ("click", "button"):
            name, how = rest
            kind = "mouse_button" if verb == "click" else "button"
            return _held(how, lambda down: ("send", {"do": kind, "name": name, "down": down}))
        if verb == "mouse":
            x, y = map(float, rest)
            return [("send", {"do": "mouse_move", "x": x, "y": y})]
        if verb == "stick":
            side, x, y = rest
            return [("send", {"do": "stick", "side": side, "x": float(x), "y": float(y)})]
        if verb == "trigger":
            side, value = rest
            return [("send", {"do": "trigger", "side": side, "value": float(value)})]
        if verb == "size":
            w, h = map(float, rest)
            return [("send", {"do": "size", "w": w, "h": h})]
        if verb == "wait":
            (seconds,) = rest
            return [("wait", float(seconds))]
        if verb == "shot":
            (name,) = rest
            return [("shot", _name(name), {"do": "shot"})]
        if verb == "burst":
            name, count, every = rest
            command = {"do": "burst", "count": float(count), "every": float(every)}
            return [("shot", _name(name), command)]
        if verb == "handover" and not rest:
            return [("handover",)]
    except (IndexError, ValueError) as error:
        raise ValueError("cannot read the step %r: %s" % (step, error)) from error
    raise ValueError("cannot read the step %r" % step)


def patience(command):
    """How long to wait for the reply to a command."""
    if command["do"] != "burst":
        return PATIENCE
    # Its spacing, and time to take and save each picture.
    return PATIENCE + command["count"] * (command["every"] + 0.5)


class Keyboard:
    """Real key events, posted to one process, wherever its window is."""

    def __init__(self):
        services = "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices"
        self.cg = ctypes.CDLL(services)
        self.cg.CGPreflightPostEventAccess.restype = ctypes.c_bool
        self.cg.CGEventCreateKeyboardEvent.restype = ctypes.c_void_p
        self.cg.CGEventCreateKeyboardEvent.argtypes = [
            ctypes.c_void_p,
            ctypes.c_uint16,
            ctypes.c_bool,
        ]
        self.cg.CGEventSetFlags.argtypes = [ctypes.c_void_p, ctypes.c_uint64]
        self.cg.CGEventPostToPid.argtypes = [ctypes.c_int32, ctypes.c_void_p]

    def allowed(self):
        return self.cg.CGPreflightPostEventAccess()

    def send(self, pid, name, down):
        event = self.cg.CGEventCreateKeyboardEvent(None, KEYS[name], down)
        # None of the modifiers a person may be holding.
        self.cg.CGEventSetFlags(event, 0)
        self.cg.CGEventPostToPid(pid, event)


class Game:
    """The channel to the driver in a running game."""

    def __init__(self, port, timeout=PATIENCE):
        self.socket = socket.create_connection(("127.0.0.1", port), timeout=timeout)
        self.replies = self.socket.makefile("r", encoding="utf-8")

    def ask(self, command):
        if command["do"] != "quit":
            self.socket.settimeout(patience(command))
        self.socket.sendall((json.dumps(command) + "\n").encode())
        line = self.replies.readline()
        if not line:
            raise ConnectionError("the game closed the channel")
        reply = json.loads(line)
        if "error" in reply:
            raise ValueError(reply["error"])
        return reply


def _git(*arguments):
    done = subprocess.run(
        ["git", "-C", str(ROOT), *arguments], capture_output=True, text=True, check=True
    )
    return done.stdout.strip()


def evidence_folder(bead):
    """In the main checkout, which outlives the verifier's tree."""
    main = Path(_git("rev-parse", "--path-format=absolute", "--git-common-dir")).parent
    return main / ".cerebro" / "state" / "evidence" / bead / _git("rev-parse", "--short", "HEAD")


def front_app(listing):
    """The pid and bundle of an app, as `lsappinfo info` writes them."""
    pid = re.search(r"\bpid = (\d+)", listing)
    bundle = re.search(r'bundle path="([^"]+)"', listing)
    return (int(pid.group(1)) if pid else None, bundle.group(1) if bundle else None)


def _front():
    def ask(*arguments):
        return subprocess.run(["lsappinfo", *arguments], capture_output=True, text=True).stdout

    return front_app(ask("info", ask("front").strip()))


def _give_the_focus_back(game_pid, app):
    """The game takes the focus as it starts, even when opened in the background, and may do so
    after it first answers."""
    if app is None:
        return
    deadline = time.monotonic() + FOCUS_WITHIN
    while time.monotonic() < deadline:
        if _front()[0] == game_pid:
            subprocess.run(["open", app], check=False)
            return
        time.sleep(0.1)


def _is_our_game(pid):
    done = subprocess.run(["ps", "-o", "command=", "-p", str(pid)], capture_output=True, text=True)
    return "run_game.gd" in done.stdout and str(ROOT) in done.stdout


def _session():
    if not SESSION.exists():
        sys.exit("No game is running from this tree. Start one with: play.py start --bead <id>")
    return json.loads(SESSION.read_text())


def _first_reply(port, log):
    deadline = time.monotonic() + START_WITHIN
    while True:
        try:
            return Game(port).ask({"do": "ping"})
        except OSError:
            if time.monotonic() > deadline:
                sys.exit("The game did not answer. Read %s" % log)
            time.sleep(0.5)


def _abandon(port):
    """Ends a game that was launched and never came to be known by its pid."""
    subprocess.run(["pkill", "-f", "run_game.gd -- --port %d$" % port], check=False)


def start(bead):
    if SESSION.exists() and _is_our_game(json.loads(SESSION.read_text())["pid"]):
        sys.exit("A game from this tree is already running. Stop it with: play.py stop")
    if not Keyboard().allowed():
        sys.exit("This terminal may not send key events (System Settings, Accessibility).")
    godot = shutil.which(os.environ.get("GODOT", "godot"))
    if godot is None:
        sys.exit("Godot is not on the PATH; set GODOT to its binary.")
    app = next((up for up in Path(godot).resolve().parents if up.suffix == ".app"), None)
    if app is None:
        sys.exit("%s is not inside an app bundle, so it cannot start in the background." % godot)
    imported = subprocess.run(
        [godot, "--headless", "--path", str(ROOT), "--import"], capture_output=True, text=True
    )
    if imported.returncode != 0:
        sys.exit(imported.stdout + imported.stderr + "The Godot import failed.")
    evidence = evidence_folder(bead)
    evidence.mkdir(parents=True, exist_ok=True)
    with socket.socket() as free:
        free.bind(("127.0.0.1", 0))
        port = free.getsockname()[1]
    log = evidence / "godot.log"
    in_front = _front()[1]
    # -g: in the background. -n: our own instance, whatever else is running.
    subprocess.run(
        ["open", "-g", "-n", "-a", str(app), "--args", "--path", str(ROOT), "--log-file", str(log),
         "-s", "res://tools/verify/run_game.gd", "--", "--port", str(port)],
        check=True,
    )  # fmt: skip
    try:
        reply = _first_reply(port, log)
        # Before anything else can go wrong, so that `stop` finds the game.
        SESSION.write_text(
            json.dumps({"pid": reply["pid"], "port": port, "evidence": str(evidence), "keys": []})
        )
    except BaseException:
        _abandon(port)
        raise
    _give_the_focus_back(reply["pid"], in_front)
    print("running: pid %d, picture %dx%d" % (reply["pid"], *reply["size"]))
    print("evidence: %s" % evidence)
    print("log: %s" % log)


def do(steps):
    actions = [action for step in steps for action in parse_step(step)]
    session = _session()
    pid = session["pid"]
    if not _is_our_game(pid):
        sys.exit("The game is gone. Read %s/godot.log" % session["evidence"])
    keyboard = Keyboard()
    game = Game(session["port"])
    keys = set(session["keys"])

    def key(name, down):
        keyboard.send(pid, name, down)
        keys.add(name) if down else keys.discard(name)

    try:
        # Keys do not pass through the driver, so it is told that driving goes on.
        if any(action[0] == "key" for action in actions):
            game.ask({"do": "drive"})
        for action in actions:
            if action[0] == "key":
                key(action[1], action[2])
            elif action[0] == "wait":
                time.sleep(action[1])
            elif action[0] == "send":
                game.ask(action[1])
            elif action[0] == "shot":
                path = "%s/%s.png" % (session["evidence"], action[1])
                game.ask(dict(action[2], path=path))
                print(path if action[2]["do"] == "shot" else path[:-4] + "-NN.png")
            elif action[0] == "handover":
                for name in sorted(keys):
                    key(name, False)
                game.ask({"do": "handover"})
    finally:
        session["keys"] = sorted(keys)
        SESSION.write_text(json.dumps(session))


def stop():
    session = _session()
    pid = session["pid"]
    if _is_our_game(pid):
        try:
            Game(session["port"], timeout=3.0).ask({"do": "quit"})
        except (OSError, ValueError):
            pass
        for _ in range(50):
            if not _is_our_game(pid):
                break
            time.sleep(0.1)
        else:
            os.kill(pid, signal.SIGTERM)
    SESSION.unlink()
    print("stopped")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("start").add_argument("--bead", required=True)
    commands.add_parser("do").add_argument("steps", nargs="+")
    commands.add_parser("stop")
    arguments = parser.parse_args()
    try:
        if arguments.command == "start":
            start(_name(arguments.bead))
        elif arguments.command == "do":
            do(arguments.steps)
        else:
            stop()
    except (ValueError, OSError) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
