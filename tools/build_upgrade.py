"""Rebuild the small offline v0.7.0 to v0.8.0 installer from a full checkout."""
from pathlib import Path
from build_online import git, inventory
from build_offline import package


def tree(ref):
    names = git("ls-tree", "-r", "--name-only", ref, "atm10").decode().splitlines()
    return {p[6:]: git("show", f"{ref}:{p}") for p in names}


def upgrade(files):
    if files["lib/manifest.json"] != inventory(files):
        raise ValueError("Runtime inventory mismatch")
    old = tree("2f27cd614c665b60d3fc7246043e262aebc6ca82")
    return package(files, "-- IGS Control Suite | Complete v0.7.0 to v0.8.0 offline upgrade\n", old=old)


if __name__ == "__main__":
    Path("tools/igs-upgrade-v0.7.0-v0.8.0.lua").write_bytes(upgrade(tree("HEAD")))
