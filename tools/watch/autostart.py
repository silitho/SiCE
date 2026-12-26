#!/usr/bin/env python3
"""Starts the spectator page again after a restart of the Mac (a LaunchAgent of the logged-in user).

    python3 tools/watch/autostart.py install --root <test folder> [further options of server.py]
    python3 tools/watch/autostart.py remove
    python3 tools/watch/autostart.py show --root <test folder>    (only prints the file)

Run it from the folder the options' relative paths refer to. Stop a server started by hand first."""

import os
import plistlib
import subprocess
import sys

LABEL = "io.github.silitho.sice.watch"
HERE = os.path.dirname(os.path.abspath(__file__))


def agent(options):
    log = os.path.expanduser("~/Library/Logs/sice-watch.log")
    return {"Label": LABEL, "ProgramArguments": [sys.executable, os.path.join(HERE, "server.py")] + options,
            "WorkingDirectory": os.getcwd(), "RunAtLoad": True, "KeepAlive": True, "Nice": 15,
            "ThrottleInterval": 30, "StandardOutPath": log, "StandardErrorPath": log,
            "EnvironmentVariables": {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"}}


def main(argv):
    if not argv or argv[0] not in ("install", "remove", "show") or (argv[0] != "remove" and "--root" not in argv):
        print(__doc__, file=sys.stderr)
        return 2
    if argv[0] == "show":
        sys.stdout.write(plistlib.dumps(agent(argv[1:])).decode())
        return 0
    if sys.platform != "darwin":
        print("Autostart is set up for macOS only.", file=sys.stderr)
        return 1
    path = os.path.expanduser("~/Library/LaunchAgents/%s.plist" % LABEL)
    target = "gui/%d" % os.getuid()
    subprocess.run(["launchctl", "bootout", "%s/%s" % (target, LABEL)], capture_output=True)
    if argv[0] == "remove":
        if os.path.exists(path):
            os.remove(path)
        print("Autostart removed.")
        return 0
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        plistlib.dump(agent(argv[1:]), f)
    done = subprocess.run(["launchctl", "bootstrap", target, path])
    if done.returncode == 0:
        print("Autostart set up; the page is running.")
    return done.returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
