#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later OR LGPL-3.0-or-later
"""Build a NEW, offline OpenCore image from an unmounted stock copy."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile

GATE = "RgfxGate.kext/Contents/MacOS/RgfxGate"
PREFIX = "::/EFI/OC/Kexts/"
STOCK = "468754794d176443f0e838eb91bd901759dff803e07744c8d4e3d88d7736e20b"


def require(condition, reason):
    if not condition:
        raise SystemExit(reason)


def run(*args):
    return subprocess.check_output(list(map(str, args)), stdin=subprocess.DEVNULL)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def build(original, products, destination):
    require(original.is_file() and not original.is_symlink(), "Supply an offline file copy.")
    require(not os.path.lexists(destination), "Output already exists.")
    info = json.loads(run("qemu-img", "info", "-f", "qcow2", "--output=json", original))
    require(info["virtual-size"] == 128 * 1024**2 and not info.get("backing-filename")
            and not info.get("snapshots") and not info.get("dirty-flag")
            and not info["format-specific"]["data"].get("data-file"), "Unsupported boot image.")
    run("qemu-img", "check", "-q", "-f", "qcow2", original)
    gate = products / GATE
    driver = products / "reims-graphics.bundle/Contents/MacOS/reims-graphics"
    binary = gate.read_bytes()
    require(binary[:4] == bytes.fromhex("cffaedfe") and binary[4:8] == bytes.fromhex("07000001")
            and driver.stat().st_size > 0 and binary.count(driver.read_bytes()) == 1,
            "Expected one matching embedded driver in an x86-64 gate.")
    with tempfile.TemporaryDirectory(dir=destination.parent) as tmp:
        raw = Path(tmp)/"efi.raw"
        run("qemu-img", "convert", "-f", "qcow2", "-O", "raw", original, raw)
        table = json.loads(run("sfdisk", "--json", raw))["partitiontable"]
        parts = table["partitions"]
        require(table["label"] == "gpt" and table["sectorsize"] == 512 and len(parts) == 1
                and parts[0]["start"] == 2048 and parts[0]["size"] == 260063
                and parts[0]["type"].upper() == "C12A7328-F81F-11D2-BA4B-00A0C93EC93B",
                "Unsupported EFI partition.")
        image = str(raw) + "@@1048576"

        def read(name):
            return run("mtype", "-i", image, name)

        def files():
            names = run("mdir", "-i", image, "-b", "-s", "::").decode().splitlines()
            require(all(n.startswith("::/EFI/") and ".." not in n for n in names), "Unexpected EFI tree.")
            return {n: None if n.endswith("/") else sha(read(n)) for n in names}

        before = files()
        path = PREFIX + GATE
        require(before.get(path) == STOCK, "The stock gate does not match revision 9260837.")
        plist = "RgfxGate.kext/Contents/Info.plist"
        require(read(PREFIX+plist) == (products/plist).read_bytes(), "Gate metadata mismatch.")
        config = plistlib.loads(read("::/EFI/OC/config.plist"))
        enabled = [k["BundlePath"] for k in config["Kernel"]["Add"] if k["Enabled"]]
        require(enabled == ["Graft.kext", "ReimsGraphics.kext", "RgfxGate.kext"], "Unexpected kext set.")
        run("mcopy", "-o", "-i", image, gate, path)
        require(sha(binary) != STOCK and files() == {**before, path: sha(binary)}, "EFI inventory mismatch.")
        fat = Path(tmp)/"partition.fat"
        with raw.open("rb") as f, fat.open("xb") as out:
            f.seek(1048576)
            for _ in range(260063 // 1024):
                out.write(f.read(512*1024))
            out.write(f.read(512*(260063 % 1024)))
        run("fsck.fat", "-n", fat)
        result = Path(tmp)/"candidate.qcow2"
        run("qemu-img", "convert", "-f", "raw", "-O", "qcow2", raw, result)
        run("qemu-img", "check", "-q", "-f", "qcow2", result)
        run("qemu-img", "compare", "-q", "-f", "raw", "-F", "qcow2", raw, result)
        os.link(result, destination)
        print("Verified EFI entries", len(before), "changed only", GATE)
        print("Expected installed executable SHA-256", sha(driver.read_bytes()))


if __name__ == "__main__":
    os.umask(0o077)
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ("offline_copy", "products", "new_image"):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    build(args.offline_copy.resolve(), args.products.resolve(), args.new_image.absolute())
