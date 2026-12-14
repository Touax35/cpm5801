#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky
"""mkdistab.py LH5801.CSV OUT.INC: make the disassembler tables of DDT
from the instruction list of ASLH5801 (tools/aslh5801/aslh5801/
lh5801.csv: mnemonic, operands, encoding).

Tables (ASxxxx source):
  dis_mn:  the mnemonics, 3 characters each; number 0 is "???".
  dis_fmt: the operand formats, zero ended, and dis_fa, their
           addresses (high byte first). In a format, '@' is a 16-bit
           address (2 bytes), '$' a byte, '>' and '<' a relative
           branch forward and back (1 byte), shown as its target, and
           '%' the opcode itself (the vector of VEJ).
  dis_t0, dis_fd: for each opcode, without and after the FD prefix,
           a mnemonic number and a format number."""

import sys


def fmt_of(mn, ops):
    """The format of the operands ops of mnemonic mn."""
    if ops in ("+i",):
        return ">"
    if ops in ("-i",):
        return "<"
    if mn == "LOP":
        return "<"
    if mn == "VEJ":
        return "%"                      # the vector is the opcode
    if mn in ("VMJ",) or (mn.startswith("V") and ops == "i"):
        return "$"                      # a vector number
    out = ops
    out = out.replace("ab", "@")
    if out.endswith(" i"):              # "A i", "(X) i", "#(ab) i"
        out = out[:-2] + ",#$"
    elif out == "i":
        out = "#$"
    out = out.replace("S @", "S,#@")    # LDI S,#ab
    return out


def main():
    rows = []
    with open(sys.argv[1]) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            mn, ops, enc = line.split(",")
            rows.append((mn, ops, enc.split()))
    t0, tfd = {}, {}
    for mn, ops, enc in rows:
        if enc[0] == "FD":
            table, op = tfd, int(enc[1], 16)
        else:
            table, op = t0, int(enc[0], 16)
        f = fmt_of(mn, ops)
        old = table.get(op)
        # several names for one opcode: keep the "A i" form (SBI A,#i
        # rather than SBC #i), else the first one
        if old is None or (ops.startswith("A ") and not old[2]):
            table[op] = (mn, f, ops.startswith("A "))
    mns = ["???"] + sorted({v[0] for t in (t0, tfd) for v in t.values()})
    fmts = sorted({v[1] for t in (t0, tfd) for v in t.values()})
    with open(sys.argv[2], "w") as o:
        o.write("; Made by tools/mkdistab.py from lh5801.csv: do not edit.\n\n")
        o.write("dis_mn:\n")
        for m in mns:
            o.write('        .ascii  "%-3s"\n' % m)
        o.write("\ndis_fa:\n")
        for i in range(len(fmts)):
            o.write("        .dw     dis_f%d\n" % i)
        o.write("\n")
        for i, f in enumerate(fmts):
            if f:
                o.write('dis_f%d: .ascii  "%s"\n        .db     0\n' % (i, f))
            else:
                o.write("dis_f%d: .db     0\n" % i)
        for name, t in (("dis_t0", t0), ("dis_fd", tfd)):
            o.write("\n%s:\n" % name)
            for op in range(256):
                if op in t:
                    mn, f, _ = t[op]
                    o.write("        .db     %d,%d  ; %02X %s %s\n"
                            % (mns.index(mn), fmts.index(f), op, mn, f))
                else:
                    o.write("        .db     0,%d  ; %02X\n"
                            % (fmts.index(""), op))


if __name__ == "__main__":
    main()
