#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""mkdat.py GAME_DIR OUT_DIR: make the data of ADVENT from the PC-1500 game.

ADVENT.DAT gets the text of the three banks text_b1 to text_b3. The travel
table and the vocabulary stay in memory: their .asm files are copied with
the area CONST in place of the area of a bank."""

import os
import re
import sys

game, out = sys.argv[1:]


def data(name):
    text = open(f"{game}/{name}_data.asm").read()
    return bytes(int(x, 16) for line in re.findall(r"^\s*\.db\s+(.*)$", text, re.M)
                 for x in re.findall(r"0x([0-9A-Fa-f]{2})", line))


head = open(f"{game}/advdata.h").read()
value = {k: int(v) for k, v in re.findall(r"#define (\w+) (\d+)$", head, re.M)}
count = value["T_COUNT"]
index, body = b"", b""
for b in (1, 2, 3):
    d = data(f"text_b{b}")
    n = value[f"TEXT_B{b}_END"] - value[f"TEXT_B{b}_FIRST"]
    for i in range(n):
        at = d[2 * i] << 8 | d[2 * i + 1]
        if at == 0xFFFF:
            index += b"\xff" * 4
            continue
        start = 2 * n + at
        msg = d[start:d.index(0, start) + 1]
        index += (4 * count + len(body)).to_bytes(4, "big")
        body += msg
assert len(index) == 4 * count
with open(f"{out}/advent.dat", "wb") as f:
    f.write(index + body)
for name in ("travel", "vocab"):
    text = open(f"{game}/{name}_data.asm").read()
    with open(f"{out}/{name}_data.asm", "w") as f:
        f.write(re.sub(r"\.area CODE_\d", ".area CONST", text))
