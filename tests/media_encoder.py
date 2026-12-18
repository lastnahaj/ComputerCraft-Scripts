#!/usr/bin/env python3
"""Run black-box tests on the local IGSV1/DFPWM exporter.

Copyright © 2026 Infinite Gaming Servers
"""
from pathlib import Path
import hashlib
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent.parent


def process(*cmd, success=True):
    result = subprocess.run(cmd, check=False, capture_output=True, timeout=25)
    assert (result.returncode == 0) == success, result.stderr.decode(errors="replace")
    return result


def checksum(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


with tempfile.TemporaryDirectory(prefix="igs-encode-") as workspace:
    folder = Path(workspace)
    source = folder/"source.mkv"
    process("ffmpeg","-nostdin","-loglevel","error",
            "-f","lavfi","-i","testsrc2=size=48x30:rate=4:duration=2",
            "-f","lavfi","-i","sine=frequency=440:sample_rate=48000:duration=2",
            "-shortest","-c:v","ffv1","-threads","1","-c:a","pcm_s16le",str(source))
    args = [sys.executable, str(ROOT/"tools/media_encode.py"),str(source),str(folder),
            "--width","24","--height","10","--fps","4","--seconds","2"]
    process(*args,"--stem","Playback Fixture")
    movie = folder/"Playback Fixture.igsv"
    audio = folder/"Playback Fixture.dfpwm"
    header, data = movie.read_bytes().split(b"\n",1)
    assert header == b"IGSV1 24 10 4 8" and len(data) == 24*10*2*8
    assert max(data[::2])<=31 and len({data[i:i+480] for i in range(0,len(data),480)})>1
    assert audio.stat().st_size == 12000
    original = (checksum(movie), checksum(audio))
    process(*args,"--stem","Playback Fixture",success=False)
    assert original == (checksum(movie), checksum(audio)), "Converter overwrote an existing clip"
    process(*args,"--stem","Silent Fixture","--silent")
    assert (folder/"Silent Fixture.igsv").read_bytes() == movie.read_bytes()
    assert not (folder/"Silent Fixture.dfpwm").exists()
    process(*args,"--stem","../unsafe",success=False)
    assert len(list(folder.glob("*.igsv"))) == 2

print("Media encoder: local movie, DFPWM, silent export, no overwrite and filename guard passed")
