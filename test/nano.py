#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""nano.py [NAME...]: the disks of the nano board on FAT32 cards, in the emulator.

Each test makes a card with machine/tools/fatcard.py, boots CP/M from it and types commands. Then it
compares the card with the card before: only sectors of the image files may be different. "make
test-nano" runs it. The tests run at the same time, one for each processor. Files: build/test/nano/.
"""
import concurrent.futures
import os
import random
import shutil
import struct
import subprocess
import sys

TOP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(TOP, "build")
DIR = os.path.join(BUILD, "test", "nano")
FLOPPY, HARD = 256256, 8388608

# Files for B:. 20 KB takes more than one extent
random.seed(5801)
FILES = {n: bytes(random.randrange(256) for _ in range(k * 1024)) for n, k in
         (("one.dat", 2), ("two.dat", 5), ("big.dat", 20))}

DISKS = "DIR B:\nPIP C:=B:*.DAT\nPIP D:=C:ONE.DAT\nERA B:TWO.DAT\nPIP B:TWIN.DAT=C:ONE.DAT\nPIP C:COPY.DAT=C:BIG.DAT\nDIR C:\n"


# On the slow cards: with many pieces, each step back in C: follows the FAT again
SHORT = "PIP C:=B:TWO.DAT\nDIR C:TWO.DAT\n"


def short_checks(run):
    run.same("c", {"two.dat": "two.dat"})
    run.same("b", {"two.dat": "two.dat"})
    run.changed({"c.img"})


def write_checks(run):
    """After DISKS: the files are on the three disks."""
    run.same("c", {"one.dat": "one.dat", "two.dat": "two.dat", "big.dat": "big.dat",
                   "copy.dat": "big.dat"})
    run.same("d", {"one.dat": "one.dat"})
    run.same("b", {"one.dat": "one.dat", "twin.dat": "one.dat", "big.dat": "big.dat"})
    run.changed({"b.img", "c.img", "d.img"})
    assert "two.dat" not in run.ls("b"), "TWO.DAT is still on B:"


def no_write(run):
    run.changed(set())


class Run:
    def __init__(self, name):
        self.dir = os.path.join(DIR, name)
        shutil.rmtree(self.dir, ignore_errors=True)
        os.makedirs(self.dir)
        shutil.copy(os.path.join(TOP, "os", "diskdefs"), self.dir)

    def sh(self, *cmd, **kw):
        return subprocess.run(cmd, cwd=self.dir, check=True, capture_output=True, **kw).stdout

    def start(self, options, script, drop="", sizes=None, fill=0, code=0):
        """Make the images and the card, run the script. fill: put this many KB on C: before."""
        for d in "abcd":
            shutil.copy(os.path.join(BUILD, "nano", "card", d + ".img"), self.dir)
        for n, data in FILES.items():
            with open(os.path.join(self.dir, n), "wb") as f:
                f.write(data)
            self.sh("cpmcp", "-f", "cpm5801", "b.img", n, "0:" + n)
        if fill:
            # files of 32 KB, one directory entry each
            with open(os.path.join(self.dir, "c.img"), "r+b") as f:
                for i in range(fill // 32):
                    f.write(b"\0FILL%04dBIN\1\0\0\x80" % i + struct.pack("<8H", *range(8 + i * 8, 16 + i * 8)))
        for d, size in (sizes or {}).items():
            with open(os.path.join(self.dir, d + ".img"), "r+b") as f:
                f.truncate(size)
        self.sh(sys.executable, os.path.join(TOP, "machine", "tools", "fatcard.py"), "card.bin", "--list",
                "card.txt", *options, *[d + ".img" for d in "abcd" if d not in drop])
        self.sh("cp", "--sparse=always", "card.bin", "before.bin")
        p = subprocess.run([os.path.join(BUILD, "cpm5801"), "--card", "card.bin", "--rom",
                            os.path.join(BUILD, "os", "boot_nano.hex"), "--max-steps", "40000000", "--count"],
                           cwd=self.dir, input=script.encode(), timeout=300, capture_output=True)
        self.out = p.stdout.decode("latin-1").replace("\r", "")
        with open(os.path.join(self.dir, "console.txt"), "w") as f:
            f.write(self.out + p.stderr.decode())
        assert p.returncode == code, "the emulator: exit %d, see console.txt" % p.returncode
        # the pieces of the files, and the sectors of the card that changed
        self.pieces = {}
        with open(os.path.join(self.dir, "card.txt")) as f:
            for ln in f:
                n, first, count = ln.split()
                self.pieces.setdefault(n, []).append((int(first), int(count)))
        diff = subprocess.run(["cmp", "-l", "before.bin", "card.bin"], cwd=self.dir, capture_output=True).stdout
        self.diff = sorted({(int(ln.split()[0]) - 1) // 512 for ln in diff.splitlines()})

    def changed(self, want):
        owner = {s: n for n, ps in self.pieces.items() for first, count in ps for s in range(first, first + count)}
        got = {owner.get(s, "sector %d" % s) for s in self.diff}
        assert got == want, "changed: %s" % sorted(got)

    def image(self, d):
        """Read the image of the drive d back from the card."""
        path = os.path.join(self.dir, d + "-after.img")
        with open(os.path.join(self.dir, "card.bin"), "rb") as f, open(path, "wb") as g:
            for first, count in self.pieces[d + ".img"]:
                f.seek(first * 512)
                g.write(f.read(count * 512))
            g.truncate(HARD if d == "c" else FLOPPY)
        return path

    def ls(self, d):
        return self.sh("cpmls", "-f", "cpm5801", self.image(d)).decode()

    def same(self, d, files):
        img = self.image(d)
        for name, source in files.items():
            if d == "c":
                data = read_hard(img, name)
            else:
                self.sh("cpmcp", "-f", "cpm5801", img, "0:" + name, "got")
                with open(os.path.join(self.dir, "got"), "rb") as f:
                    data = f.read()
            assert data == FILES[source], "%s on %s: is different" % (name, d.upper())


def read_hard(path, name):
    """A file of user 0 on C:. The cpmtools 2.23 of Ubuntu crashes on a C: with many entries."""
    with open(path, "rb") as f:
        img = f.read()
    n, _, t = name.upper().partition(".")
    parts = []
    for i in range(1024):
        e = img[i * 32:i * 32 + 32]
        if e[:12] == b"\0" + n.ljust(8).encode() + t.ljust(3).encode():
            size = (e[12] & 1) * 16384 + e[15] * 128
            data = b"".join(img[b * 4096:b * 4096 + 4096] for b in struct.unpack("<8H", e[16:]) if b)
            parts.append((e[14] * 32 + e[12], data[:size]))
    return b"".join(data for _, data in sorted(parts))


def says(text):
    def check(run):
        assert text in run.out, "no '%s'" % text
        no_write(run)
    return check


def missing(run):
    """No b.img: an error, then back to A:. A wrong size of d.img is the same."""
    assert run.out.count("Bdos Err On B: Select") == 1 and run.out.count("Bdos Err On D: Select") == 1, "no error"
    assert run.out.count("DDT") == 2, "A: does not work after the errors"
    no_write(run)


# name: (options of fatcard.py, commands, check, options of Run.start)
TESTS = {
    "plain": ([], DISKS, write_checks, {}),
    "pieces": (["--frag", "3"], DISKS, write_checks, {}),
    "single": (["--frag", "1", "--spc", "1", "--mb", "64", "--no-mbr"], SHORT, short_checks, {}),
    "large": (["--mb", "30000", "--spc", "64", "--frag", "2"], DISKS, write_checks, {}),
    "spc128": (["--mb", "30000", "--spc", "128"], DISKS, write_checks, {}),
    "far": (["--frag", "7"], SHORT, short_checks, {"fill": 7900}),
    "missing": ([], "B:\n\nDIR\nD:\n\nDIR\n", missing, {"drop": "b", "sizes": {"d": FLOPPY - 128}}),
    "far-whole": ([], SHORT, short_checks, {"fill": 7900}),
    "no-a": ([], "", says("BOOT: no A.IMG"), {"drop": "a", "code": 5}),
}


def one(name):
    options, script, check, more = TESTS[name]
    run = Run(name)
    try:
        run.start(options, script, **more)
        check(run)
    except subprocess.CalledProcessError as e:
        return "%s: %s: exit %d\n%s%s" % (name, e.cmd[0], e.returncode, e.stdout.decode("latin-1")[-600:],
                                          e.stderr.decode("latin-1")[-600:])
    except (AssertionError, subprocess.TimeoutExpired) as e:
        return "%s: %s" % (name, e)
    for f in ("card.bin", "before.bin"):
        os.remove(os.path.join(run.dir, f))
    return None


def main():
    names = sys.argv[1:] or list(TESTS)
    bad = 0
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        for name, error in zip(names, pool.map(one, names)):
            print("FAIL  " + error if error else "PASS  " + name, flush=True)
            bad += error is not None
    sys.exit(1 if bad else 0)


main()
