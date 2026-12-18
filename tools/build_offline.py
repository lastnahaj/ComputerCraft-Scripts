"""Build a single CraftOS installer from the atm10 tree of a verified release ZIP."""

import argparse
import hashlib
from collections import defaultdict, deque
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


def pack(data):
    """Printable references use two base-93 distance digits and one length digit."""
    index = defaultdict(lambda: deque(maxlen=24))
    output = bytearray()
    pos = 0
    while pos < len(data):
        length, offset = 1, 0
        for start in reversed(index[data[pos:pos+5]]):
            distance = pos - start
            if distance > 93 * 93:
                break
            limit = min(distance, 97, len(data)-pos)
            if limit <= length or limit < 5:
                continue
            size = 5
            while size < limit and data[start+size] == data[pos+size]:
                size += 1
            if size > length:
                length, offset = size, distance-1
        if length == 1:
            output.extend(b"~~" if data[pos] == 126 else data[pos:pos+1])
        else:
            output.extend((126, 33+offset//93, 33+offset%93, 28+length))
        for i in range(pos, pos+length):
            index[data[i:i+5]].append(i)
        pos += length
    return bytes(output)


def checksum(name, data):
    return zlib.crc32(name.encode() + b"\0" + data)


def space(files):
    directories = set()
    required = 500
    for name, data in files.items():
        parts = name.split("/")
        directories.update("/".join(parts[:i]) for i in range(1, len(parts)))
        required += max(500, len(data))
    return required + 500 * len(directories)


def template(files, online):
    def read(name):
        return Path(__file__).with_name(name).read_text(encoding="ascii").rstrip() + "\n"
    crc = files["lib/checksum.lua"].decode("ascii")
    return (f"local online = {str(online).lower()}\n"
            f"local checksum = (function()\n{crc}\nend)()()\n"
            + read("download.lua" if online else "unpack.lua") + read("offline.lua"))


def build(source, expected):
    digest = hashlib.sha256(source).hexdigest()
    if digest != expected.lower():
        raise ValueError(f"Release ZIP SHA-256 mismatch: {digest}")
    with zipfile.ZipFile(io.BytesIO(source)) as archive:
        files = read_payload(archive)
    entries = []
    required = space(files)
    for name, data in sorted(files.items()):
        packed = lua_string(pack(data))
        entries.append(f'  {{"{name}", {checksum(name,data)}, {packed}, {len(data)}}},')
    header = f"-- IGS Control Suite | Source ZIP SHA-256 {digest}\n"
    payload = (f"local required = {required}\nlocal files = {{\n" + "\n".join(entries)
               + f'\n}}\nassert(#files == {len(files)}, "Incomplete installer")\n')
    return (header + payload + template(files, False)).encode("ascii")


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
