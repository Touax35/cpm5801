#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""Make the card contents for tb/sd_card_model.vhd: one hex byte on each line, from block 0.

usage: mksdhex.py PAYLOAD.hex LOADADR OUT.txt
PAYLOAD.hex is an Intel hex file; the bytes from LOADADR on are put at the start of the card.
"""
import sys


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    base = int(sys.argv[2], 0)
    mem = {}
    for ln in open(sys.argv[1]):
        ln = ln.strip()
        if ln.startswith(':') and int(ln[7:9], 16) == 0:
            n, addr = int(ln[1:3], 16), int(ln[3:7], 16)
            for i in range(n):
                mem[addr + i] = int(ln[9 + 2 * i:11 + 2 * i], 16)
    end = max(mem) + 1
    data = [mem.get(base + i, 0) for i in range(end - base)]
    with open(sys.argv[3], 'w') as f:
        f.write(''.join('%02X\n' % b for b in data))
    print('%d bytes' % len(data))


main()
