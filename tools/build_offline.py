"""Build a single CraftOS installer from the atm10 tree of a verified release ZIP."""

import argparse
import hashlib
from difflib import SequenceMatcher
from itertools import accumulate
import heapq
from collections import Counter
from collections import defaultdict, deque
import io
from pathlib import Path
import re
import stat
import zipfile
import zlib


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


def tokens(data):
    """Independent LZ blocks. Matches never require overlapping copies."""
    index = defaultdict(lambda: deque(maxlen=40))
    pos = 0
    while pos < len(data):
        length, offset = 1, 0
        for start in reversed(index[data[pos:pos+3]]):
            distance = pos - start
            if distance > 32767:
                break
            limit = min(distance, 130, len(data)-pos)
            if limit <= length or limit < 3:
                continue
            size = 3
            while size < limit and data[start+size] == data[pos+size]:
                size += 1
            if size > length and (size > 3 or distance < 1024):
                length, offset = size, distance
        if length == 1:
            yield data[pos], ""
        else:
            yield 253+length, ""
            yield 383+offset.bit_length(), bin(offset)[3:]
        for i in range(pos, pos+length):
            index[data[i:i+3]].append(i)
        pos += length


def encode(files):
    """Share a deterministic Huffman tree, then encode each payload in six-bit digits."""
    streams = {name: list(tokens(body)) for name, body in files.items()}
    counts = Counter(symbol for stream in streams.values() for symbol, _ in stream)
    heap = [(n, symbol) for symbol, n in counts.items()]
    heapq.heapify(heap)
    tree = []
    while len(heap) > 1:
        a, left = heapq.heappop(heap)
        b, right = heapq.heappop(heap)
        tree.extend((left, right))
        heapq.heappush(heap, (a+b, 399+len(tree)//2))
    codes = {}

    def visit(node, prefix):
        if node < 400:
            codes[node] = prefix
        else:
            visit(tree[2*(node-400)], prefix+"0")
            visit(tree[2*(node-400)+1], prefix+"1")

    visit(heap[0][1], "")
    alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    packed = {}
    for name, stream in streams.items():
        bits = "".join(codes[symbol]+suffix for symbol, suffix in stream)
        bits += "0" * (-len(bits) % 6)
        packed[name] = "".join(alphabet[int(bits[i:i+6], 2)] for i in range(0, len(bits), 6))
    return ",".join(map(str, tree)), packed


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
    profiles = files["lib/profiles.lua"].decode("ascii")
    sizes = ",".join(str(max(500,len(files[k]))) for k in sorted(files))
    crc = files["lib/checksum.lua"].decode("ascii")
    return (f"local online = {str(online).lower()}\n"
            f"local sizes = {{{sizes}}}\nlocal profiles = (function()\n{profiles}\nend)()\n"
            f"local checksum = (function()\n{crc}\nend)()()\n"
            + read("download.lua" if online else "unpack.lua") + read("offline.lua"))


def select_profile(files, name):
    # Keep the distribution rules in one place, in the runtime's literal Lua tables.
    source = files["lib/profiles.lua"].decode("ascii")
    common = source.split("local common={",1)[1].split("}",1)[0]
    paths = set(re.findall(r'\["([^"]+)"\]=true', common))
    groups = source.split("local groups={",1)[1].split("local catalog=",1)[0]
    values = dict(re.findall(r'\b(\w+)=\{([^}]*)\}', groups))
    if name not in values:
        raise ValueError("Unknown profile")
    paths.update(re.findall(r'"([^"]+)"', values[name]))
    if not paths.issubset(files):
        raise ValueError("Profile requires missing files")
    return {n: b for n,b in files.items()
            if n in paths or n.startswith("lib/") or not n.endswith(".lua")}


def delta(files, old):
    """Copy equal lines only from a verified local v0.7.0 file, then verify each reconstructed file."""
    streams, programs = {}, {}
    for path, data in sorted(files.items()):
        if path not in old:
            streams[path] = data
            continue
        before, after = old[path].splitlines(True), data.splitlines(True)
        offsets = list(accumulate(map(len, before), initial=0))
        body, commands = bytearray(), [checksum(path, old[path])]
        for tag, i, j, k, end in SequenceMatcher(None, before, after, autojunk=False).get_opcodes():
            if tag == 'equal':
                commands.extend([offsets[i]+1, offsets[j]])
            elif k != end:
                raw = b''.join(after[k:end])
                commands.append(-len(raw))
                body.extend(raw)
        programs[path] = '{' + ','.join(map(str, commands)) + '}'
        streams[path] = bytes(body)
    return streams, programs


def package(files, header, profile=None, old=None):
    if profile:
        files = select_profile(files, profile)
        header += f'local bundle="{profile}"\n'
    entries = []
    streams, programs = delta(files, old) if old else (files, {})
    required = space(files)
    tree, payloads = encode(streams)
    for name, data in sorted(files.items()):
        packed = '"' + payloads[name] + '"'
        commands = ', ' + programs[name] if name in programs else ''
        entries.append(f'  {{"{name}", {checksum(name,data)}, {packed}, {len(streams[name])}{commands}}},')
    payload = (f"local tree = {{{tree}}}\nlocal required = {required}\nlocal files = {{\n" + "\n".join(entries)
               + f'\n}}\nassert(#files == {len(files)}, "Incomplete installer")\n')
    return (header + payload + template(files, False)).encode("ascii")


def build(source, expected, profile=None):
    digest = hashlib.sha256(source).hexdigest()
    if digest != expected.lower():
        raise ValueError(f"Release ZIP SHA-256 mismatch: {digest}")
    with zipfile.ZipFile(io.BytesIO(source)) as archive:
        files = read_payload(archive)
    return package(files, f"-- IGS Control Suite | Source ZIP SHA-256 {digest}\n", profile)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("sha256", help="Expected SHA-256 of the original ZIP")
    parser.add_argument("output", type=Path)
    parser.add_argument("--profile", help="Build a smaller single-profile installer")
    args = parser.parse_args()
    installer = build(args.archive.read_bytes(), args.sha256, args.profile)
    with args.output.open("xb") as output:
        output.write(installer)
    print(f"{args.output.name}  {len(installer)} bytes  SHA-256 {hashlib.sha256(installer).hexdigest()}")
