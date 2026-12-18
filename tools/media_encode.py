#!/usr/bin/env python3
# Copyright © 2026 Infinite Gaming Servers
"""Convert a video you can share into Media Room's IGSV1 + DFPWM files."""
import argparse
import collections
import functools
import shutil
import subprocess
import tempfile
from pathlib import Path

PALETTE = (
    0xF0F0F0, 0xF2B233, 0xE57FD8, 0x99B2F2, 0xDEDE6C, 0x7FCC19, 0xF2B2CC, 0x4C4C4C,
    0x999999, 0x4C99B2, 0xB266E5, 0x3366CC, 0x7F664C, 0x57A64E, 0xCC4C4C, 0x111111,
)
COLORS = tuple((c >> 16, (c >> 8) & 255, c & 255) for c in PALETTE)
MAX_BYTES = 16 * 1024 * 1024  # stock ATM10 8.7 per-response HTTP cap


def distance(a, b):
    return sum((p - q) ** 2 for p, q in zip(a, b))


@functools.lru_cache(maxsize=32768)
def quantize(r, g, b):
    return min(range(16), key=lambda i: distance((r, g, b), COLORS[i]))


def encode_frame(frame, columns, lines):
    step = columns * 2 * 3
    output = bytearray()
    for y in range(lines):
        for x in range(columns):
            start = y * 3 * step + x * 6
            colors = []
            for row in range(3):
                for col in range(2):
                    off = start + row * step + col * 3
                    rgb = tuple(min(255, (v & 248) + 4) for v in frame[off:off + 3])
                    colors.append(quantize(*rgb))
            picks = collections.Counter(colors).most_common(2)
            first = picks[0][0]
            second = picks[1][0] if len(picks) == 2 else first
            chosen = [
                first if distance(COLORS[c], COLORS[first]) <= distance(COLORS[c], COLORS[second])
                else second for c in colors
            ]
            # CC semigraphics use five foreground bits, with the lower-right always background.
            bg = chosen[5]
            fg = second if bg == first else first
            mask = sum((fg != bg and chosen[i] == fg) << i for i in range(5))
            output.extend((mask, fg * 16 + bg))
    return output


def convert(args):
    source = args.source.resolve(strict=True)
    if not source.is_file():
        raise ValueError("Enter a regular local video file")
    if not args.output.is_dir():
        raise ValueError("The output folder must already exist")
    if not args.stem.isascii() or not args.stem or not args.stem[0].isalnum() or not all(
        c.isalnum() or c in "_.- " for c in args.stem
    ) or len(args.stem) > 110:
        raise ValueError("Use a simple filename stem beginning with a letter or digit")
    width, height, fps = args.width, args.height, args.fps
    frame_bytes = width * height * 2
    if frame_bytes * fps * args.seconds + 64 > MAX_BYTES:
        raise ValueError("Reduce dimensions, FPS or duration to fit the 16 MiB media cap")
    if args.seconds * 6000 > MAX_BYTES:
        raise ValueError("Choose a shorter clip")
    video, audio = (args.output / (args.stem + ext) for ext in (".igsv", ".dfpwm"))
    if video.exists() or audio.exists():
        raise FileExistsError("Output already exists; choose another --stem")
    command = ["ffmpeg", "-nostdin", "-loglevel", "error", "-protocol_whitelist", "file,pipe", "-i", str(source)]
    w, h = width * 2, height * 3
    filter_ = f"fps={fps},scale={w}:{h}:force_original_aspect_ratio=decrease,pad={w}:{h}:(ow-iw)/2:(oh-ih)/2"
    with tempfile.TemporaryDirectory(dir=args.output) as temp:
        working = Path(temp)
        raw_video = working / "frames"
        with open(raw_video, "wb") as unwrapped, subprocess.Popen(
            command + ["-t", str(args.seconds), "-an", "-map", "0:v:0", "-vf", filter_,
                       "-pix_fmt", "rgb24", "-threads", "1", "-f", "rawvideo", "pipe:1"],
            stdout=subprocess.PIPE,
        ) as process:
            count = 0
            assert process.stdout is not None
            while frame := process.stdout.read(w * h * 3):
                if len(frame) != w * h * 3:
                    raise ValueError("FFmpeg produced an incomplete frame")
                count += 1
                unwrapped.write(encode_frame(frame, width, height))
            if process.wait() or count == 0:
                raise ValueError("FFmpeg could not decode a video stream")
        duration = count / fps
        audio_file = working / "audio.dfpwm"
        sound = b""
        if not args.silent:
            sound = subprocess.check_output(
                ["ffprobe", "-v", "error", "-protocol_whitelist", "file,pipe", "-select_streams", "a:0",
                 "-show_entries", "stream=index", "-of", "csv=p=0", str(source)],
                stderr=subprocess.PIPE)
        if sound.strip():
            subprocess.run(command + ["-map", "0:a:0?", "-vn", "-af", "apad", "-t", str(duration),
                           "-ac", "1", "-ar", "48000", "-f", "dfpwm", str(audio_file)],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        staged_video = working / "video.igsv"
        with staged_video.open("wb") as packed, raw_video.open("rb") as unwrapped:
            packed.write(f"IGSV1 {width} {height} {fps} {count}\n".encode("ascii"))
            shutil.copyfileobj(unwrapped, packed)
        if audio_file.exists() and audio_file.stat().st_size:
            with audio.open("xb") as dest, audio_file.open("rb") as data:
                shutil.copyfileobj(data, dest)
        with video.open("xb") as dest, staged_video.open("rb") as data:
            shutil.copyfileobj(data, dest)
    print(f"{video.name}: {duration:.2f}s, {width}x{height} CC cells, {video.stat().st_size:,} bytes")
    if audio.exists():
        print(f"{audio.name}: {audio.stat().st_size:,} bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--stem", default="movie")
    parser.add_argument("--width", type=int, choices=range(4, 81), default=32, metavar="4..80")
    parser.add_argument("--height", type=int, choices=range(3, 37), default=12, metavar="3..36")
    parser.add_argument("--fps", type=int, choices=range(1, 9), default=4, metavar="1..8")
    parser.add_argument("--seconds", type=int, choices=range(1, 1201), default=20, metavar="1..1200")
    parser.add_argument("--silent", action="store_true", help="Export only movie frames")
    args = parser.parse_args()
    try:
        convert(args)
    except (OSError, ValueError, subprocess.CalledProcessError) as err:
        if getattr(err, "stderr", None):
            parser.exit(1, err.stderr.decode("utf-8", "replace"))
        parser.exit(1, f"{err}\n")


if __name__ == "__main__":
    main()
