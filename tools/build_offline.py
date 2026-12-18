"""Build a single CraftOS installer from the atm10 tree of a verified release ZIP."""

import argparse
import hashlib
import io
from pathlib import Path
import re
import stat
import zipfile
import zlib


def lua_string(data):
    # ASCII source survives text transfers. Fixed-width escapes preserve binary files.
    return '"' + re.sub(
        rb'[^ -~]|["\\]', lambda match: b"\\%03d" % match[0][0], data
    ).decode("ascii") + '"'


def read_payload(archive):
    launchers = [name for name in archive.namelist()
                 if name == "atm10/launcher.lua" or name.endswith("/atm10/launcher.lua")]
    if len(launchers) != 1:
        raise ValueError("Expected one atm10/launcher.lua in the release")
    prefix = launchers[0][:-len("launcher.lua")]
    files = {}
    used = set()
    for entry in archive.infolist():
        if entry.is_dir() or not entry.filename.startswith(prefix):
            continue
        path = entry.filename[len(prefix):]
        if (not all(re.fullmatch(r"[A-Za-z0-9_.-]+", part) and part not in (".", "..")
                    for part in path.split("/"))
                or stat.S_ISLNK(entry.external_attr >> 16) or path.lower() in used):
            raise ValueError(f"Unsafe or duplicate entry: {entry.filename}")
        used.add(path.lower())
        files[path] = archive.read(entry)
    for name in ("lib/registry.lua", "setup.lua", "launcher.lua"):
        if not files.get(name):
            raise ValueError(f"Missing or empty program: {name}")
    online = archive.read(prefix[:-len("atm10/")] + "install.lua").decode()
    manifest = online.split("local files={", 1)[-1].split("\n}", 1)[0]
    if sorted(re.findall(r'^  "([^"]+)",\s*$', manifest, re.M)) != sorted(files):
        raise ValueError("ZIP payload differs from the online installer manifest")
    return files


def build(source, expected):
    digest = hashlib.sha256(source).hexdigest()
    if digest != expected.lower():
        raise ValueError(f"Release ZIP SHA-256 mismatch: {digest}")
    with zipfile.ZipFile(io.BytesIO(source)) as archive:
        files = read_payload(archive)
    directories = set()
    entries = []
    required = 500  # The stage itself and each directory cost a block on CC drives.
    for name, data in sorted(files.items()):
        parts = name.split("/")
        directories.update("/".join(parts[:i]) for i in range(1, len(parts)))
        required += max(500, len(data))
        checksum = zlib.crc32(name.encode() + b"\0" + data)
        entries.append(f'  {{"{name}", {checksum}, {lua_string(data)}}},')
    required += 500 * len(directories)
    template = Path(__file__).with_name("offline.lua").read_text(encoding="ascii")
    header = f"-- IGS Control Suite | Source ZIP SHA-256 {digest}\n"
    payload = (f"local required = {required}\nlocal files = {{\n" + "\n".join(entries)
               + f'\n}}\nassert(#files == {len(files)}, "Incomplete installer")\n')
    return (header + payload + template).encode("ascii")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("sha256", help="Expected SHA-256 of the original ZIP")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    installer = build(args.archive.read_bytes(), args.sha256)
    with args.output.open("xb") as output:
        output.write(installer)
    print(f"{args.output.name}  {len(installer)} bytes  SHA-256 {hashlib.sha256(installer).hexdigest()}")
