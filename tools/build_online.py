"""Generate the validation inventory before pinning, then install.lua from the Git pin."""
import argparse
import json
from pathlib import Path
import subprocess

from build_offline import checksum, space, template


def inventory(files):
    entries = {name: checksum(name, data) for name, data in sorted(files.items())
               if name != "lib/manifest.json"}
    return (json.dumps(entries, indent=2) + "\n").encode()


def installer(revision, files):
    if files["lib/manifest.json"] != inventory(files):
        raise ValueError("Refresh the inventory before committing the runtime")
    names = "".join(f'  "{name}",\n' for name in sorted(files))
    checks = "".join(f'  {checksum(name, files[name])},\n' for name in sorted(files))
    return (f'-- Infinite Gaming Servers | IGS Control Suite\nlocal revision="{revision}"\n'
            f'local required = {space(files)}\nlocal files={{\n{names}}}\n'
            f'local checks={{\n{checks}}}\n'
            'for i,name in ipairs(files) do files[i]={name,checks[i]} end\n'
            + template(files, True)).encode("ascii")


def git(*args):
    return subprocess.check_output(("git", *args))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--inventory", action="store_true", help="Generate from LF-normalized working files")
    args = parser.parse_args()
    if args.inventory:
        root = Path("atm10")
        files = {p.relative_to(root).as_posix(): p.read_bytes().replace(b"\r\n", b"\n")
                 for p in root.rglob("*") if p.is_file()}
        (root / "lib/manifest.json").write_bytes(inventory(files))
    else:
        revision = git("rev-parse", "HEAD").decode().strip()
        names = git("ls-tree", "-r", "--name-only", revision, "atm10").decode().splitlines()
        files = {p[6:]: git("show", f"{revision}:{p}") for p in names}
        Path("install.lua").write_bytes(installer(revision, files))
