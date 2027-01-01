#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""ccpm.py [options] FILE...: make a CP/M-5801 program from C sources.

FILE is a .c file, or a .asm file in the syntax of SDCC's assembler. The
options:

  -o NAME.COM   the program (default: the name of the first file)
  -b DIR        directory for the objects and the map (default: build/c/NAME)
  -I DIR, -D X  for the C compiler
  -X OPTION     any other option of sdcc, such as -X --opt-code-speed

The compiler is the SDCC of ../sdcc-pc1500 (or SDCC_ROOT). The C library is
made on the first call, in build/c/lib: the library of SDCC without its
PC-1500 part, and c/lib of this repository."""

import argparse
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SDCC = os.path.abspath(os.environ.get(
    "SDCC_ROOT", os.path.join(HERE, "../sdcc-pc1500/sdcc")))
DEV = os.path.join(SDCC, "device")
LIBDIR = os.path.join(HERE, "build/c/lib")
INCLUDES = ["-I" + os.path.join(HERE, "c/include"), "-I" + os.path.join(DEV, "include")]

# Sources of SDCC's own library that the lh5801 port replaces, and the
# ones that each port chooses: the lists of its build-lh5801.sh.
REPLACED = set("""memset strcpy printf_large _fsadd _fssub _fsmul _fsdiv _fslt
 _fseq _fsneq _fs2ulong _fs2slong _fs2uint _fs2sint _fs2uchar _fs2schar
 _ulong2fs _slong2fs _uint2fs _sint2fs _uchar2fs _schar2fs sqrtf""".split())
CHOSEN = """_muluchar _mulschar _mulint _mullong _mullonglong _divuchar
 _divschar _moduchar _modschar _divuint _divsint _moduint _modsint _divulong
 _divslonglong _divulonglong _modslonglong _modulonglong _srulonglong
 _srslonglong _slulonglong _slslonglong __itoa __ltoa strnlen memcpy div ldiv
 lldiv imaxdiv vprintf sprintf""".split()
# The PC-1500 part of the port's library, and what c/lib replaces
PC1500 = re.compile(r"(pc1500_|lcd_|bank_api|beep|delay|exit|heap|idle|"
                    r"keyboard|onkey|tape_)")

LAYOUT = ["HOME", "GSINIT", "GSFINAL", "CONST", "INITIALIZER", "CODE",
          "DATA", "INITIALIZED"]
JOBS = min(8, os.cpu_count() or 2)


def run(*cmd, cwd=None):
    r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
    out = "\n".join(x for x in (r.stdout + r.stderr).splitlines() if x.strip())
    if r.returncode:
        sys.exit(f"{' '.join(cmd)}\n{out}")
    return out


def build(src, out, flags=()):
    """Compile or assemble src to out/NAME.rel, if it is out of date."""
    name = os.path.splitext(os.path.basename(src))[0]
    rel = os.path.join(out, name + ".rel")
    asm = os.path.join(out, name + ".asm")
    if src.endswith(".c"):
        msg = run(SDCC + "/bin/sdcc", "-S", "-mlh5801", *flags, *INCLUDES, src, "-o", asm)
        errs = [x for x in msg.splitlines() if "warning" in x]
        if errs and out != LIBDIR:
            print("\n".join(errs))
        src = asm
    run(SDCC + "/bin/sdaslh5801", "-logs", "-o", rel, src)
    return rel


def library():
    """Make build/c/lib/cpm.lib. Returns its directory."""
    srcs = []
    incl = open(DEV + "/lib/incl.mk").read()
    for block in re.findall(r"^COMMON_[A-Z]* *=.*?\n\n", incl + "\n\n", re.S | re.M):
        srcs += [n for n in re.findall(r"(\w+)\.c\b", block) if n not in REPLACED]
    srcs = [f"{DEV}/lib/{n}.c" for n in CHOSEN + srcs]
    port = DEV + "/lib/lh5801"
    srcs += [f"{port}/{f}" for f in sorted(os.listdir(port))
             if f.endswith((".c", ".asm")) and not PC1500.match(f)]
    own = HERE + "/c/lib"
    srcs += [f"{own}/{f}" for f in sorted(os.listdir(own)) if f.endswith((".c", ".asm"))]
    srcs.append(HERE + "/c/crt0.asm")
    os.makedirs(LIBDIR, exist_ok=True)
    newest = max(os.path.getmtime(p) for p in
                 [SDCC + "/bin/sdcc", SDCC + "/src/sdcc", SDCC + "/bin/sdaslh5801"]
                 + [os.path.join(d, f) for d in (HERE + "/c/include", own)
                    for f in os.listdir(d) if f.endswith(".h")]
                 if os.path.exists(p))

    def one(src):
        name = os.path.splitext(os.path.basename(src))[0]
        rel = f"{LIBDIR}/{name}.rel"
        if not os.path.exists(rel) or os.path.getmtime(rel) < max(newest, os.path.getmtime(src)):
            build(src, LIBDIR, ["--std-c23"])
        return name

    with ThreadPoolExecutor(JOBS) as ex:
        names = list(ex.map(one, srcs))
    with open(LIBDIR + "/cpm.lib", "w") as f:
        f.write("".join(n + "\n" for n in names if n not in ("crt0", "main")))


def link(name, rels, out, bases):
    with open(f"{out}/{name}.lnk", "w") as f:
        f.write(f"-muwx\n-i {name}\n")
        for area, addr in bases:
            f.write(f"-a {area} = 0x{addr:04X}\n")
        f.write(f"-k {LIBDIR}\n-l cpm\n")
        f.write("".join(r + "\n" for r in rels) + "\n-e\n")
    msg = run(SDCC + "/bin/sdld", "-nf", name, cwd=out)
    if "Undefined" in msg or "Multiple" in msg:
        sys.exit(msg)
    # area -> size
    sizes = {}
    for line in open(f"{out}/{name}.map"):
        m = re.match(r"(\w+)\s+[0-9A-F]+\s+([0-9A-F]+) =\s+\d+\. bytes \((REL|ABS)", line)
        if m:
            sizes.setdefault(m[1], int(m[2], 16))
    return sizes


def main():
    ap = argparse.ArgumentParser(usage="ccpm.py [-o NAME.COM] [-b DIR] [-I DIR] "
                                 "[-D X] [-X OPTION] FILE...")
    ap.add_argument("files", nargs="*")
    ap.add_argument("-o")
    ap.add_argument("-b")
    ap.add_argument("-I", action="append", default=[])
    ap.add_argument("-D", action="append", default=[])
    ap.add_argument("-X", action="append", default=[])
    ap.add_argument("--lib-only", action="store_true", help="only make the C library")
    a = ap.parse_args()
    library()
    if a.lib_only:
        return
    if not a.files:
        ap.error("no source files")
    name = os.path.splitext(os.path.basename(a.o or a.files[0]))[0].lower()
    com = os.path.abspath(a.o or name + ".com")
    out = os.path.abspath(a.b or f"{HERE}/build/c/{name}")
    os.makedirs(out, exist_ok=True)
    flags = ["-Dmain=cpm_main", *["-I" + d for d in a.I], *["-D" + d for d in a.D], *a.X]
    with ThreadPoolExecutor(JOBS) as ex:
        rels = list(ex.map(lambda f: build(f, out, flags), a.files))
    rels = [LIBDIR + "/crt0.rel", LIBDIR + "/main.rel"] + rels

    # the size of each area first, then the areas one after the other
    sizes = link(name, rels, out, [("HOME", 0x100)])
    extra = [x for x in sizes if x not in LAYOUT + ["HEAP", "SSEG", "DSEG", "_CODE"]]
    bases, addr = [], 0x100
    for area in LAYOUT + extra + ["HEAP"]:
        bases.append((area, addr))
        addr += sizes.get(area, 0)
        if area == "CODE":
            image = addr
    if addr > 0xD000:
        sys.exit(f"{name}: too large, {addr:04X}H")
    link(name, rels, out, bases)

    mem = bytearray(0x10000)
    for line in open(f"{out}/{name}.ihx"):
        rec = bytes.fromhex(line.strip()[1:])
        if rec[3] == 0:
            at = rec[1] << 8 | rec[2]
            mem[at:at + rec[0]] = rec[4:4 + rec[0]]
    size = (image - 0x100 + 127) // 128 * 128
    with open(com, "wb") as f:
        f.write(mem[0x100:0x100 + size])
    print(f"CCPM  {os.path.relpath(com)}: {image - 0x100} bytes, free from {addr:04X}H")


if __name__ == "__main__":
    main()
