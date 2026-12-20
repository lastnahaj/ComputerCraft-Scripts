#!/usr/bin/env python3
"""Check all files installed by a tagged release against the exact pinned Git tree.

Copyright © 2026 Infinite Gaming Servers
"""
from pathlib import Path
import re
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
from build_online import installer as generate
from build_upgrade import upgrade


def git(*args):
    return subprocess.check_output(("git", *args), timeout=15)


root = Path(__file__).resolve().parent.parent
installer = (root/"install.lua").read_text()
revision = re.search(r'^local revision="([0-9a-f]{40})"$', installer, re.M).group(1)
if subprocess.run(("git", "merge-base", "--is-ancestor", revision, "HEAD"), check=False).returncode:
    raise SystemExit("The installer must point to an immutable commit in this release's history.")
manifest = installer.split("local files={\n",1)[1].split("\n}",1)[0]
entries = re.findall(r'^  "([^"]+)",$',manifest,re.M)
local = sorted(p.relative_to(root/"atm10").as_posix()
               for p in (root/"atm10").rglob("*") if p.is_file())
if len(entries) != 77 or sorted(entries) != local:
    raise SystemExit("The runtime directory and installer manifest do not match its 77-path contract.")
for path in entries:
    local_bytes = (root/"atm10"/path).read_bytes()
    if local_bytes != git("show",f"{revision}:atm10/{path}"):
        raise SystemExit(f"Installer origin differs for {path}.")
if generate(revision,{p:(root/"atm10"/p).read_bytes() for p in entries}) != (root/"install.lua").read_bytes():
    raise SystemExit("Rebuilt online installer differs from release")
if upgrade({p:(root/"atm10"/p).read_bytes() for p in entries}) != (root/"tools/igs-upgrade-v0.7.0-v0.8.0.lua").read_bytes():
    raise SystemExit("Rebuilt upgrade installer differs from release")
print(f"Verified {len(entries)} installed files byte-for-byte against {revision}")
