#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""mknano.py DIR A.img [B.img [C.img [D.img]]]: make the disk image files of the nano board.

DIR gets a.img, b.img, c.img and d.img, with the exact sizes that the boot ROM needs. Copy them to the
root folder of a microSD card with a FAT32 volume. A disk with no image, or with the file name -, is
empty (see tools/blankimg.py).
"""
import os
import sys

FLOPPY, HARD = 256256, 8388608
SIZES = {"a": FLOPPY, "b": FLOPPY, "c": HARD, "d": FLOPPY}


def main():
    if len(sys.argv) < 3 or len(sys.argv) > 6:
        sys.exit(__doc__)
    files = sys.argv[2:] + ["-"] * (6 - len(sys.argv))
    os.makedirs(sys.argv[1], exist_ok=True)
    for (name, size), path in zip(SIZES.items(), files):
        data = bytearray(b"\xe5" * size)
        data[-1] = 0x1A                         # for cpmtools, see tools/blankimg.py
        if path != "-":
            with open(path, "rb") as f:
                data = f.read()
            if len(data) != size:
                sys.exit(f"{path}: {len(data)} bytes, disk {name.upper()}: needs {size}")
        with open(os.path.join(sys.argv[1], name + ".img"), "wb") as f:
            f.write(data)


main()
