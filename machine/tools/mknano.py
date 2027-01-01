#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""mknano.py OUT A.img [B.img [C.img [D.img]]]: make the microSD card image of the nano board.

The four disks are fixed areas of the card (machine/doc/io.md), in blocks of 512 bytes. A disk
with no image, or with the file name -, is filled with E5H (an empty directory), with 1AH as its last byte.
Write OUT to the card with dd.
"""
import os
import sys

BLOCK = 512
# name, first block, size in bytes
DISKS = [("A", 0, 256256), ("B", 1024, 256256), ("C", 4096, 8388608), ("D", 2048, 256256)]


def main():
    if len(sys.argv) < 3 or len(sys.argv) > 6:
        sys.exit(__doc__)
    files = sys.argv[2:] + ["-"] * (6 - len(sys.argv))
    card = bytearray(max(first * BLOCK + size for _, first, size in DISKS))
    for (name, first, size), path in zip(DISKS, files):
        data = bytearray(b"\xe5" * size)
        data[-1] = 0x1A                         # for cpmtools, see tools/blankimg.py
        if path != "-" and os.path.exists(path):
            with open(path, "rb") as f:
                img = f.read()
            if len(img) > size:
                sys.exit(f"{path}: {len(img)} bytes, disk {name}: holds {size}")
            data[:len(img)] = img
        card[first * BLOCK:first * BLOCK + size] = data
    with open(sys.argv[1], "wb") as f:
        f.write(card)


main()
