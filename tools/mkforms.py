#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""mkforms.py LH5801.CSV ASM REF: write every form of every LH5801
instruction, once for the ASM of CP/M-5801 (ASM, CR LF lines) and once
for AS5801 (REF), so that the test asm can compare their codes. The
values are 0x1234 (an address), 0x21 (a byte), +0x21 and -0x21 (raw
branches); then branches to labels, both ways."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mkdistab import fmt_of  # noqa: E402


def main():
    lines, seen = [], set()
    with open(sys.argv[1]) as f:
        for row in f:
            row = row.strip()
            if not row:
                continue
            mn, ops, _ = row.split(",")
            if mn == "VEJ":
                t = "0x" + ops
            elif mn == "LOP":
                t = "0x21"
            else:
                t = (fmt_of(mn, ops).replace("@", "0x1234")
                     .replace("$", "0x21").replace(">", "+0x21")
                     .replace("<", "-0x21"))
            line = ("%s %s" % (mn, t)).strip()
            if line not in seen:
                seen.add(line)
                lines.append("        " + line)
    lines += ["back:   NOP", "        BZS back", "        BZR fwd",
              "        BCH back", "        LOP .+2-back", "fwd:    NOP"]
    with open(sys.argv[2], "w", newline="") as o:
        o.write("        ORG 0x100\r\n")
        o.write("\r\n".join(lines) + "\r\n        END\r\n\x1a")
    with open(sys.argv[3], "w") as o:
        o.write("        .area CODE (ABS)\n        .org 0x100\n")
        o.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
