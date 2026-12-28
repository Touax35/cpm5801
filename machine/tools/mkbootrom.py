#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""Make the VHDL package bootrom_pkg from an Intel hex file of the boot ROM.

usage: mkbootrom.py BOOT.hex OUT.vhd
The ROM is 2 KB at F800H-FFFFH: address F800H is word 0. Unused bytes are FFH.
"""
import sys

BASE, SIZE = 0xF800, 0x800


def read_hex(path):
    mem = {}
    for ln in open(path):
        ln = ln.strip()
        if not ln.startswith(':'):
            continue
        n, addr, typ = int(ln[1:3], 16), int(ln[3:7], 16), int(ln[7:9], 16)
        if typ == 0:
            for i in range(n):
                mem[addr + i] = int(ln[9 + 2 * i:11 + 2 * i], 16)
    return mem


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    mem = read_hex(sys.argv[1])
    bad = [a for a in mem if not BASE <= a < BASE + SIZE]
    if bad:
        sys.exit(f'bytes outside F800H-FFFFH: {min(bad):04X}..{max(bad):04X}')
    rom = [mem.get(BASE + i, 0xFF) for i in range(SIZE)]
    with open(sys.argv[2], 'w') as f:
        f.write('-- Made by tools/mkbootrom.py from %s. Do not edit.\n' % sys.argv[1].split('/')[-1])
        f.write('library IEEE;\nuse IEEE.STD_LOGIC_1164.ALL;\n\npackage bootrom_pkg is\n')
        f.write('    type boot_rom_t is array (0 to %d) of std_logic_vector(7 downto 0);\n' % (SIZE - 1))
        f.write('    constant boot_image : boot_rom_t := (\n')
        for i in range(0, SIZE, 8):
            f.write('        ' + ', '.join('x"%02X"' % b for b in rom[i:i + 8]) + (',\n' if i + 8 < SIZE else '\n'))
        f.write('    );\nend package bootrom_pkg;\n')
    print('%d bytes used' % len(mem))


main()
