#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later OR LGPL-3.0-or-later
"""Decode three synthetic devicecheck streams with FFmpeg, from a fresh client run."""
import argparse
from pathlib import Path
import json
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("directory", type=Path)
args = parser.parse_args()
for name in ("nv12", "bgra", "ordinary"):
    data = (args.directory / (name + ".264")).read_bytes()
    command = ["-v", "error", "-protocol_whitelist", "pipe", "-f", "h264", "-i", "pipe:0"]
    result = subprocess.run(["ffprobe", *command, "-show_entries", "stream=codec_name,width,height",
                             "-of", "json"], input=data, stdout=subprocess.PIPE, check=True)
    stream, = json.loads(result.stdout)["streams"]
    if (stream["codec_name"], stream["width"], stream["height"]) != ("h264", 1280, 800):
        raise SystemExit("Unexpected stream format for " + name)
    raw = subprocess.run(["ffmpeg", "-nostdin", "-xerror", *command, "-vf", "scale=16:10",
                          "-fps_mode", "passthrough", "-pix_fmt", "gray", "-f", "rawvideo", "pipe:1"],
                         input=data, stdout=subprocess.PIPE, check=True).stdout
    if len(raw) != 90 * 160 or len(set(raw[i:i+160] for i in range(0, len(raw), 160))) < 2:
        raise SystemExit("Expected 90 decoded frames with motion for " + name)
    print(name, "H.264, 1280 x 800, 90 frames with motion")
