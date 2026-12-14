#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Copyright (C) 2026 Lionel Tchernatinsky mailto:lionel@tchernatins.ky

"""lhasm: a two-pass cross-assembler for the Sharp LH5801.

The instruction set comes from the decoder's own table,
sail-lh5801/ISA/lh5801.csv
(or lh5801v.csv with --v-register), so the assembler accepts exactly
the instructions that the model decodes.

Source syntax
-------------
    label:  MNEMONIC operand, operand   ; comment
    NAME    EQU expression
            ORG expression
            DB  expression | "string", ...
            DW  expression, ...        (big endian, like the CPU)
            DS  count [, fill]
            INCLUDE "file"
            END

Operands, with the manual's spelling:
    A  X  Y  U  S  P  XL XH YL YH UL UH   registers
    (X) (Y) (U)        ME0 memory through a register
    #(X) #(Y) #(U)     ME1 memory through a register
    (expr)  #(expr)    direct ME0 / ME1 address
    expr               immediate byte, 16-bit address, or branch target

    LDI A,12H   ANI (X),0FH   LDI S,0FF00H   SJP BDOS   BCH loop
    VEJ (C0H)   or VEJ C0H    LOP loop

For the relative branches (BCH, BCS, BCR, BZS, BZR, BHS, BHR, BVS, BVR)
and their vector forms, the operand is the target address; lhasm picks
the + or - opcode. LOP takes the target too (it only branches back).

Numbers: 1234, 12H, 0x12, $12, %1010, 'c'.  $ alone is the address of
the current line.  Operators: + - * / % & | ^ ~ << >>, HIGH(x), LOW(x).
"""

import argparse
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

REGS = {"A", "X", "Y", "U", "S", "P", "V",
        "XL", "XH", "YL", "YH", "UL", "UH", "VL", "VH"}
PTR = {"(X)", "(Y)", "(U)", "(V)", "#(X)", "#(Y)", "#(U)", "#(V)",
       "#X", "#Y", "#U", "#V"}
REL = {"BCH", "BCS", "BCR", "BZS", "BZR", "BHS", "BHR", "BVS", "BVR"}


class AsmError(Exception):
    pass


def load_isa(path):
    """Return {(mnemonic, pattern): [byte templates]}.

    pattern is the operand field of the CSV, e.g. 'A i', '(ab) i', '+i'.
    """
    table = {}
    with open(path) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            mnem, pat, enc = line.split(",", 2)
            if mnem == "INV":
                continue
            table[(mnem, pat)] = enc.split()
    return table


# ---------------------------------------------------------------- expressions

TOKEN = re.compile(r"""
    \s*(?:
      (?P<num>0[xX][0-9A-Fa-f]+|\$[0-9A-Fa-f]+|%[01]+|[0-9][0-9A-Fa-f]*[Hh]
              |[0-9]+)
    | (?P<chr>'(?:[^'\\]|\\.)')
    | (?P<name>[A-Za-z_.?@][A-Za-z0-9_.?@]*)
    | (?P<op><<|>>|[-+*/%&|^~()$])
    )""", re.X)


def parse_number(t):
    if t[:2] in ("0x", "0X"):
        return int(t[2:], 16)
    if t[0] == "$":
        return int(t[1:], 16)
    if t[0] == "%":
        return int(t[1:], 2)
    if t[-1] in "hH":
        return int(t[:-1], 16)
    return int(t, 10)


class Expr:
    """A tiny recursive-descent evaluator."""

    def __init__(self, text, symbols, pc, final):
        self.toks = []
        pos = 0
        text = text.strip()
        while pos < len(text):
            m = TOKEN.match(text, pos)
            if not m or m.end() == pos:
                raise AsmError("bad expression: %r" % text)
            pos = m.end()
            kind = m.lastgroup
            self.toks.append((kind, m.group(kind)))
        self.i = 0
        self.symbols = symbols
        self.pc = pc
        self.final = final
        self.unknown = False

    def peek(self):
        return self.toks[self.i] if self.i < len(self.toks) else (None, None)

    def take(self):
        t = self.peek()
        self.i += 1
        return t

    def value(self):
        v = self.bor()
        if self.i != len(self.toks):
            raise AsmError("junk in expression near %r" % (self.peek()[1],))
        return v

    def binary(self, sub, ops):
        v = sub()
        while self.peek()[0] == "op" and self.peek()[1] in ops:
            op = self.take()[1]
            w = sub()
            if op == "|": v |= w
            elif op == "^": v ^= w
            elif op == "&": v &= w
            elif op == "<<": v <<= w
            elif op == ">>": v >>= w
            elif op == "+": v += w
            elif op == "-": v -= w
            elif op == "*": v *= w
            elif op == "/": v = v // w if w else 0
            elif op == "%": v = v % w if w else 0
        return v

    def bor(self): return self.binary(self.bxor, {"|"})
    def bxor(self): return self.binary(self.band, {"^"})
    def band(self): return self.binary(self.shift, {"&"})
    def shift(self): return self.binary(self.add, {"<<", ">>"})
    def add(self): return self.binary(self.mul, {"+", "-"})
    def mul(self): return self.binary(self.unary, {"*", "/", "%"})

    def unary(self):
        kind, t = self.peek()
        if kind == "op" and t in "-+~":
            self.take()
            v = self.unary()
            return -v if t == "-" else (~v if t == "~" else v)
        return self.atom()

    def atom(self):
        kind, t = self.take()
        if kind == "num":
            return parse_number(t)
        if kind == "chr":
            body = t[1:-1]
            return ord(body.encode().decode("unicode_escape"))
        if kind == "op" and t == "$":
            return self.pc
        if kind == "op" and t == "(":
            v = self.bor()
            if self.take() != ("op", ")"):
                raise AsmError("missing )")
            return v
        if kind == "name":
            u = t.upper()
            if u in ("HIGH", "LOW") and self.peek() == ("op", "("):
                self.take()
                v = self.bor()
                if self.take() != ("op", ")"):
                    raise AsmError("missing )")
                return (v >> 8) & 0xFF if u == "HIGH" else v & 0xFF
            if u in self.symbols:
                return self.symbols[u]
            if self.final:
                raise AsmError("undefined symbol %s" % t)
            self.unknown = True
            return 0
        raise AsmError("bad expression near %r" % (t,))


# ------------------------------------------------------------------ operands

def split_operands(text):
    """Split at top-level commas, keeping strings and parentheses whole."""
    out, cur, depth, quote = [], "", 0, None
    for ch in text:
        if quote:
            cur += ch
            if ch == quote:
                quote = None
            continue
        if ch in "\"'":
            # 'c' is a char literal only if it closes within 2 chars; good
            # enough for DB strings and char constants alike.
            quote = ch
            cur += ch
            continue
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        if ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def strip_comment(line):
    quote = None
    for i, ch in enumerate(line):
        if quote:
            if ch == quote:
                quote = None
        elif ch in "\"'":
            # A lone ' in a comment-free line would break; char literals
            # are always 'x' or '\x'.
            quote = ch
        elif ch == ";":
            return line[:i]
    return line


def classify(op):
    """Return (pattern token, expression or None) for one operand."""
    u = op.upper().replace(" ", "")
    if u in REGS:
        return u, None
    if u in PTR:
        return u, None
    if u.startswith("#(") and u.endswith(")"):
        return "#(ab)", op.strip()[2:-1]
    if u.startswith("(") and u.endswith(")") and _balanced(u[1:-1]):
        return "(ab)", op.strip()[1:-1]
    return "e", op


def _balanced(s):
    d = 0
    for ch in s:
        if ch == "(":
            d += 1
        elif ch == ")":
            d -= 1
            if d < 0:
                return False
    return d == 0


# ----------------------------------------------------------------- assembler

class Assembler:
    def __init__(self, isa):
        self.isa = isa
        self.by_mnem = {}
        for (m, p) in isa:
            self.by_mnem.setdefault(m, []).append(p)
        self.symbols = {}
        self.mem = {}
        self.listing = []

    def eval(self, text, final):
        e = Expr(text, self.symbols, self.pc, final)
        return e.value()

    def encode(self, mnem, ops, final, where):
        pats = self.by_mnem.get(mnem)
        if pats is None:
            raise AsmError("unknown mnemonic %s" % mnem)
        kinds = [classify(o) for o in ops]

        # VEJ: the operand names the opcode itself.
        if mnem == "VEJ":
            if len(ops) != 1:
                raise AsmError("VEJ takes one operand")
            k, e = kinds[0]
            e = e if e is not None else ops[0]
            m = re.match(r"^([0-9A-Fa-f]{2})[Hh]?$", e.strip())
            if m:   # the manual's spelling: VEJ (C0), VEJ C0H
                v = int(m.group(1), 16)
            else:
                v = self.eval(e, final) & 0xFF
            pat = "%02X" % v
            if (mnem, pat) not in self.isa:
                if final:
                    raise AsmError("VEJ %02XH is not an instruction" % v)
                pat = pats[0]
            return [int(self.isa[(mnem, pat)][0], 16)]

        # Relative branches: pick + or - from the target.
        if mnem in REL or mnem == "LOP":
            if len(ops) != 1 or kinds[0][0] != "e":
                raise AsmError("%s takes a target address" % mnem)
            target = self.eval(ops[0], final)
            nxt = self.pc + 2
            d = target - nxt
            if mnem == "LOP":
                if final and not 0 <= -d <= 255:
                    raise AsmError("LOP target out of range (%d)" % d)
                return [int(self.isa[("LOP", "i")][0], 16), (-d) & 0xFF]
            if final and not -255 <= d <= 255:
                raise AsmError("branch target out of range (%d)" % d)
            pat = "+i" if d >= 0 else "-i"
            return [int(self.isa[(mnem, pat)][0], 16), abs(d) & 0xFF]

        # Everything else: match the operand pattern.
        cand = []
        tokens = [k for k, _ in kinds]
        for pat in pats:
            ptoks = pat.split() if pat else []
            if len(ptoks) != len(tokens):
                continue
            ok = True
            for pt, (k, _) in zip(ptoks, kinds):
                if pt in ("i", "ab"):
                    ok = ok and k == "e"
                else:
                    ok = ok and pt == k
            if ok:
                cand.append(pat)
        if not cand:
            raise AsmError("no form of %s takes %s" % (mnem, ", ".join(ops)))
        if len(cand) > 1:
            raise AsmError("ambiguous operands for %s: %s" % (mnem, cand))
        pat = cand[0]
        values = {}
        ptoks = pat.split() if pat else []
        for pt, (k, e) in zip(ptoks, kinds):
            if pt in ("i", "ab", "(ab)", "#(ab)"):
                v = self.eval(e, final)
                values["ab" if pt != "i" else "i"] = v
        out = []
        for b in self.isa[(mnem, pat)]:
            if b == "a":
                out.append((values["ab"] >> 8) & 0xFF)
            elif b == "b":
                out.append(values["ab"] & 0xFF)
            elif b == "i":
                v = values["i"]
                if final and not -128 <= v <= 255:
                    raise AsmError("byte value out of range: %d" % v)
                out.append(v & 0xFF)
            else:
                out.append(int(b, 16))
        return out

    def data(self, directive, ops, final):
        out = []
        if directive == "DB":
            for o in ops:
                if len(o) >= 2 and o[0] == '"' and o[-1] == '"':
                    out += list(o[1:-1].encode("latin-1").decode(
                        "unicode_escape").encode("latin-1"))
                else:
                    out.append(self.eval(o, final) & 0xFF)
        elif directive == "DW":
            for o in ops:
                v = self.eval(o, final)
                out += [(v >> 8) & 0xFF, v & 0xFF]
        return out

    def run_pass(self, lines, final):
        self.pc = 0
        self.listing = []
        for (fname, lineno, raw) in lines:
            where = "%s:%d" % (fname, lineno)
            try:
                self.line(raw, final, where)
            except AsmError as e:
                raise AsmError("%s: %s" % (where, e))

    def line(self, raw, final, where):
        text = strip_comment(raw).rstrip()
        start = self.pc
        out = []
        if not text.strip():
            self.listing.append((None, [], raw))
            return
        label = None
        m = re.match(r"^([A-Za-z_.?@][A-Za-z0-9_.?@]*):", text)
        if m:
            label = m.group(1).upper()
            text = text[m.end():]
        elif text[0] not in " \t":
            # A name in column 1 without a colon: a label, or NAME EQU x.
            m = re.match(r"^([A-Za-z_.?@][A-Za-z0-9_.?@]*)", text)
            label = m.group(1).upper()
            text = text[m.end():]
        parts = text.strip().split(None, 1)
        op = parts[0].upper() if parts else ""
        args = split_operands(parts[1]) if len(parts) > 1 else []

        if op == "EQU":
            if not label:
                raise AsmError("EQU without a name")
            v = self.eval(args[0], final)
            self.define(label, v, final)
            self.listing.append((v, [], raw))
            return
        if label:
            self.define(label, self.pc, final)
        if op == "":
            pass
        elif op == "ORG":
            self.pc = self.eval(args[0], True) & 0xFFFF
            start = self.pc
        elif op in ("DB", "DW"):
            out = self.data(op, args, final)
        elif op == "DS":
            n = self.eval(args[0], True)
            fill = self.eval(args[1], final) & 0xFF if len(args) > 1 else None
            if fill is not None:
                out = [fill] * n
            else:
                self.pc += n
        elif op == "END":
            pass
        else:
            out = self.encode(op, args, final, where)
        for i, b in enumerate(out):
            a = (self.pc + i) & 0xFFFF
            if final:
                if a in self.mem and self.mem[a] != b:
                    raise AsmError("overlapping code at %04XH" % a)
                self.mem[a] = b
        self.listing.append((start, out, raw))
        self.pc += len(out)

    def define(self, name, value, final):
        if final:
            if self.symbols.get(name) != value:
                raise AsmError("symbol %s changed between passes (phase "
                               "error)" % name)
        else:
            if name in self.pass1_defined:
                raise AsmError("symbol %s defined twice" % name)
            self.pass1_defined.add(name)
            self.symbols[name] = value

    def assemble(self, lines):
        self.pass1_defined = set()
        self.run_pass(lines, False)
        # A second non-final pass settles forward references that changed
        # the + or - choice of nothing (sizes never depend on values), so
        # one more pass is enough.
        self.mem = {}
        self.run_pass(lines, True)


def read_source(path, seen=None):
    seen = seen or set()
    path = os.path.abspath(path)
    if path in seen:
        raise AsmError("recursive INCLUDE of %s" % path)
    seen = seen | {path}
    lines = []
    with open(path, encoding="latin-1") as f:
        for n, raw in enumerate(f, 1):
            raw = raw.rstrip("\n")
            m = re.match(r'^\s*INCLUDE\s+"([^"]+)"', raw, re.I)
            if m:
                inc = os.path.join(os.path.dirname(path), m.group(1))
                lines += read_source(inc, seen)
            else:
                lines.append((os.path.basename(path), n, raw))
    return lines


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("source")
    ap.add_argument("-o", "--output", help="binary output file")
    ap.add_argument("-l", "--listing", help="listing file")
    ap.add_argument("-s", "--symbols", help="symbol file")
    ap.add_argument("--base", help="first address of the binary "
                    "(default: lowest address written)")
    ap.add_argument("--fill", default="0", help="byte for gaps (default 0)")
    ap.add_argument("--v-register", action="store_true",
                    help="use lh5801v.csv (V_REGISTER=1 model)")
    ap.add_argument("--isa", help="instruction table to use")
    a = ap.parse_args(argv)

    isa = a.isa or os.path.join(
        ROOT, "sail-lh5801", "ISA", "lh5801v.csv" if a.v_register else "lh5801.csv")
    asm = Assembler(load_isa(isa))
    try:
        asm.assemble(read_source(a.source))
    except (AsmError, OSError) as e:
        print("lhasm: %s" % e, file=sys.stderr)
        return 1

    if a.output:
        if asm.mem:
            lo = int(a.base, 0) if a.base else min(asm.mem)
            hi = max(asm.mem)
            fill = int(a.fill, 0)
            blob = bytes(asm.mem.get(x, fill) for x in range(lo, hi + 1))
        else:
            blob = b""
        with open(a.output, "wb") as f:
            f.write(blob)
    if a.listing:
        with open(a.listing, "w") as f:
            for addr, out, raw in asm.listing:
                hexb = " ".join("%02X" % b for b in out[:6])
                left = ("%04X  " % addr if addr is not None else "      ")
                f.write("%s%-18s %s\n" % (left, hexb, raw))
    if a.symbols:
        with open(a.symbols, "w") as f:
            for k in sorted(asm.symbols):
                f.write("%-16s %04X\n" % (k, asm.symbols[k] & 0xFFFF))
    return 0


if __name__ == "__main__":
    sys.exit(main())
