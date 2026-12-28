#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""hex2com.py IN.hex OUT.com: make a CP/M .COM file from an Intel HEX
file of a program at 0100H. The file holds 0100H up to the last byte,
padded to whole 128-byte records. The gaps (.ds) and the padding are
zeros. Bytes at 8000H and up are put right after the bytes below 8000H
(see utils/ddt.asm)."""

import sys


def main():
    src, dst = sys.argv[1], sys.argv[2]
    mem = {}
    with open(src) as f:
        for line in f:
            line = line.strip()
            if not line.startswith(":"):
                continue
            rec = bytes.fromhex(line[1:])
            n, addr, kind = rec[0], (rec[1] << 8) | rec[2], rec[3]
            if kind == 0:
                for i in range(n):
                    mem[addr + i] = rec[4 + i]
    if not mem or min(mem) < 0x100:
        sys.exit(f"{src}: the program must start at 0100H")
    # A program with code at 8000H and up (DDT) has a loader at 0100H
    # that copies it there: that part follows the low part in the file.
    low = {a: v for a, v in mem.items() if a < 0x8000}
    high = {a: v for a, v in mem.items() if a >= 0x8000}
    if high:
        end = max(low) + 1
        base = min(high)
        for a, v in high.items():
            low[end + a - base] = v
        mem = low
    size = max(mem) + 1 - 0x100
    size = (size + 127) // 128 * 128
    data = bytes(mem.get(0x100 + i, 0) for i in range(size))
    with open(dst, "wb") as f:
        f.write(data)


if __name__ == "__main__":
    main()
