#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""apps.py - tests of the programs of apps/: play them on the emulator.

usage: apps.py [NAME...]        (from the directory cpm5801, default: all)

A full-screen program reads the console status while it prints. The emulator
gives a piped key only when the program waits without output, so these programs
need a terminal. Each test boots CP/M with the program on B:, on a
pseudo-terminal, draws the screen of the ADM-3A in memory, types keys and looks
at the screen. The tests run at the same time. They work in build/test/apps.
"""
import concurrent.futures
import os
import pty
import random
import re
import select
import shutil
import signal
import subprocess
import sys
import termios
import time

import zref

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build")
WORK = os.path.join(BUILD, "test", "apps")
LIMIT = 30                      # seconds to wait for a text


class Failure(Exception):
    pass


class Screen:
    """24 rows of 80 characters with the control codes of the ADM-3A."""

    def __init__(self):
        self.clear()
        self.escape = b""

    def clear(self):
        self.rows = [[" "] * 80 for _ in range(24)]
        self.x = self.y = 0

    def down(self):
        if self.y < 23:
            self.y += 1
        else:
            self.rows = self.rows[1:] + [[" "] * 80]

    def put(self, c):
        if self.escape:
            self.escape += bytes([c])
            if self.escape[:2] != b"\x1b=":
                self.escape = b""
            elif len(self.escape) == 4:
                self.y = min(max(self.escape[2] - 32, 0), 23)
                self.x = min(max(self.escape[3] - 32, 0), 79)
                self.escape = b""
            return
        if c == 0x1B:
            self.escape = b"\x1b"
        elif c == 8:
            self.x = max(self.x - 1, 0)
        elif c == 9:
            self.x = min((self.x | 7) + 1, 79)
        elif c == 10:
            self.down()
        elif c == 11:
            self.y = max(self.y - 1, 0)
        elif c == 12:
            self.x = min(self.x + 1, 79)
        elif c == 13:
            self.x = 0
        elif c == 0x1A:
            self.clear()
        elif c == 0x1E:
            self.x = self.y = 0
        elif c & 0x7F >= 32:
            self.rows[self.y][self.x] = chr(c & 0x7F)
            self.x += 1
            if self.x == 80:
                self.x = 0
                self.down()

    def text(self):
        return "\n".join("".join(r).rstrip() for r in self.rows).rstrip("\n")


class Session:
    """CP/M on a pseudo-terminal, with FILES on B:."""

    def __init__(self, name, files, options=()):
        self.dir = os.path.join(WORK, name)
        shutil.rmtree(self.dir, ignore_errors=True)
        os.makedirs(self.dir)
        shutil.copy(os.path.join(ROOT, "os", "diskdefs"), self.dir)
        emulator = os.path.join(BUILD, "cpm5801")
        system = [x for p in ("ccp", "bdos", "bios")
                  for x in ("--hex", os.path.join(BUILD, "os", p + ".hex"))]
        self.run([emulator, "--drive", "A=a.img", *system, "--sysgen", "A"])
        self.run([sys.executable, os.path.join(ROOT, "tools", "blankimg.py"),
                  str(77 * 26 * 128), "b.img"])
        for path in files:
            self.run(["cpmcp", "-f", "cpm5801", "b.img", path,
                      "0:" + os.path.basename(path)])
        self.screen = Screen()
        self.log = ""              # the output since the last keys
        self.pid, self.tty = pty.fork()
        if self.pid == 0:
            os.chdir(self.dir)
            os.execv(emulator, [emulator, "--rom",
                                os.path.join(BUILD, "os", "boot.hex"),
                                "--drive", "A=a.img", "--drive", "B=b.img",
                                *options])
        mode = termios.tcgetattr(self.tty)
        mode[3] &= ~termios.ECHO
        termios.tcsetattr(self.tty, termios.TCSANOW, mode)
        self.wait("A>")

    def run(self, command):
        r = subprocess.run(command, cwd=self.dir, capture_output=True, text=True)
        if r.returncode:
            raise Failure(f"{command[0]}: {r.stderr or r.stdout}")

    def close(self):
        os.kill(self.pid, signal.SIGKILL)
        os.waitpid(self.pid, 0)
        os.close(self.tty)

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()

    def read(self, seconds):
        if not select.select([self.tty], [], [], seconds)[0]:
            return False
        try:
            data = os.read(self.tty, 65536)
        except OSError:
            raise Failure("the emulator stopped\n" + self.screen.text())
        self.log += data.decode("latin-1")
        for c in data:
            self.screen.put(c)
        return True

    def send(self, text):
        self.log = ""
        os.write(self.tty, text.encode("latin-1"))

    def until(self, test, what):
        """Read until test() is true. Returns its value."""
        end = time.monotonic() + LIMIT
        while not (value := test()):
            if time.monotonic() > end:
                raise Failure(f"not seen: {what}\n{self.screen.text()}")
            self.read(0.1)
        return value

    def wait(self, text):
        self.until(lambda: text in self.log, text)

    def play(self, *steps):
        """Steps: a text to wait for, then the keys to type, and so on."""
        for n, step in enumerate(steps):
            if n % 2:
                self.send(step)
            else:
                self.wait(step)


def expect(condition, message):
    if not condition:
        raise Failure(message)


def app(name):
    return os.path.join(BUILD, "apps", name)


# ---------------------------------------------------------------- the tests

def test_2048():
    """Play to the end of a game. Check each move against the rules."""
    def board():
        rows = [s.screen.text().split("\n")[r] for r in (4, 8, 12, 16)]
        return [[int(c.strip().strip(".") or 0) for c in r[24:55].split("|")]
                for r in rows]

    def score():
        return int(s.screen.text().split("\n")[0][48:])

    def slide(row):
        row, out, gain = [c for c in row if c], [], 0
        while row:
            if len(row) > 1 and row[0] == row[1]:
                out.append(2 * row[0])
                gain += 2 * row[0]
                row = row[2:]
            else:
                out.append(row[0])
                row = row[1:]
        return out + [0] * (4 - len(out)), gain

    def turn(b):
        return [list(r) for r in zip(*b)]

    def move(b, key):
        if key in "ws":
            b = turn(b)
        rows = [slide(r[::-1] if key in "sd" else r) for r in b]
        b = [r[::-1] if key in "sd" else r for r, _ in rows]
        return (turn(b) if key in "ws" else b), sum(g for _, g in rows)

    def added(before, after):
        new = [(x, y) for r, q in zip(before, after) for x, y in zip(r, q) if x != y]
        return len(new) == 1 and new[0][0] == 0 and new[0][1] in (2, 4)

    # Each move draws the board twice, then puts the cursor in its place.
    parked = "\x1b=" + chr(32) + chr(32 + 56)
    with Session("2048", [app("2048.com")]) as s:
        s.play("A>", "B:2048\r", "Press a key", " ", "Arrows")
        now, points, moves = board(), 0, 0
        expect(sum(map(sum, now)) in (4, 6, 8), "the first two tiles are wrong")
        while True:
            # Prefer two sides: this gives longer games.
            keys = [k for k in "asdw" if move(now, k)[0] != now]
            if not keys:
                break
            goal, gain = move(now, keys[0])
            s.send(keys[0])
            s.until(lambda: s.log.count(parked) == 2 and s.log.endswith(parked),
                    "the end of the drawing")
            expect(score() == points + gain and added(goal, board()),
                    f"{keys[0]} from {now}, score {points}: {goal}, +{gain}\n"
                   + s.screen.text())
            now, points, moves = board(), points + gain, moves + 1
        s.play("GAME OVER!", "n", "A>")
        return f"{moves} moves, {points} points"


def test_cpmtris():
    """A robot plays until 5 lines are full, or until it loses. The screen must agree with it."""
    source = open(os.path.join(ROOT, "apps", "cpmtris", "cpmtris.asm")).read()
    table = [int(x, 16) for x in
             re.findall(r"0x(..)", source.split("\nshapes:")[1].split("mtitle")[0])]
    frames = [[(i % 4, i // 4) for i in range(16)
               if (table[2 * n] << 8 | table[2 * n + 1]) >> (15 - i) & 1]
              for n in range(28)]

    def cells():
        return {(x, y) for y, row in enumerate(s.screen.rows[:20])
                for x in range(10) if row[2 * x] == "["}

    def fits(shape, x, y):
        return all(0 <= x + a < 10 and y + b < 20 and (x + a, y + b) not in fixed
                   for a, b in shape)

    def land(shape, x):
        y = 0
        while fits(shape, x, y + 1):
            y += 1
        new = fixed | {(x + a, y + b) for a, b in shape}
        full = [r for r in range(20) if all((c, r) in new for c in range(10))]
        return ({(c, r + sum(f > r for f in full)) for c, r in new if r not in full},
                len(full))

    def cost(result):
        new, full = result
        tops = [min((r for c, r in new if c == x), default=20) for x in range(10)]
        holes = sum((x, r) not in new for x in range(10) for r in range(tops[x], 20))
        return (sum(20 - t for t in tops) + 8 * holes - 10 * full
                + 2 * sum(abs(a - b) for a, b in zip(tops, tops[1:])))

    def block():
        """The number of the frame that is at the top of the screen."""
        new = cells() - fixed
        if len(new) != 4 or not fixed <= cells():
            return None
        for n, shape in enumerate(frames):
            if new in ({(4 + a, b + d) for a, b in shape} for d in range(2)):
                return (n,)
        return None

    fixed, lines, blocks = set(), 0, 0
    with Session("cpmtris", [app("cpmtris.com")], ("--mhz", "10")) as s:
        s.play("A>", "B:CPMTRIS 34\r", "Press a key", " ")
        while lines < 5:
            n = s.until(block, f"a new block, over {sorted(fixed)}")[0]
            best = None
            for turns in range(4):
                shape = frames[n // 4 * 4 + (n + turns) % 4]
                if not all(fits(frames[n // 4 * 4 + (n + t) % 4], 4, d)
                           for t in range(turns + 1) for d in range(3)):
                    break
                for way in (-1, 1):
                    x = 4
                    while all(fits(shape, x, d) for d in range(3)):
                        result = land(shape, x)
                        if best is None or cost(result) < best[0]:
                            keys = "s" * turns + ("k" if x < 4 else "l") * abs(x - 4)
                            best = cost(result), keys, result
                        x += way
            if best is None:    # bad luck
                expect(lines, "the robot lost the game with no line")
                break
            _, keys, (fixed, full) = best
            s.send(keys + "d")
            lines += full
            blocks += 1
            s.until(lambda: fixed <= cells() and len(cells() - fixed) == 4
                    and f"Lines:{lines:4d}" in s.screen.text(),
                    f"{keys}d: {sorted(fixed)}, {lines} lines")
        if best:
            s.send("q")
        s.play("Again?", "n", "A>")
    return f"{blocks} blocks, {lines} lines"


def test_zork1():
    """Zork I: the same text as another interpreter (zref.py), in each turn.
    Then the saved game, in a new run."""
    ready = re.compile(r"\x1b=  .*\x1b=7.$", re.S)       # the cursor after the prompt

    def words(text):
        text = re.sub(r"\x1b=..|[\x80-\xff\x1a]|File name \(.*?\): ", "", text, flags=re.S)
        return text.split()

    def turn(line):
        s.send(line + "\r")
        s.until(lambda: ready.search(s.log), f"the prompt after {line!r}")
        got = words(s.log)
        return got[len(line.split()):]

    def same(line, got, want):
        want = want.split()
        expect(got == want, f"{line!r}\ngot:  {' '.join(got)}\nwant: {' '.join(want)}")

    path = os.path.join(ROOT, "apps", "zm", "zork1.z3")
    story = zref.Story(open(path, "rb").read(), 7)
    with open(os.path.join(ROOT, "test", "zork.in")) as f:
        lines = f.read().split("\n")[:-1]
    with Session("zork1", [app("zm.com"), path]) as s:
        s.play("A>", "B:\r", "B>", "ZM ZORK1 7\r")
        s.until(lambda: ready.search(s.log), "the first prompt")
        same("start", words(s.log.split("story...")[1]), story.run()[0])
        turns = 0
        while len(lines) > 1:
            line = lines.pop(0)
            if line in ("save", "restore"):
                s.send(line + "\r")
                s.wait("SAV): ")
                got = turn(lines.pop(0))
            else:
                got = turn(line)
            same(line, got, story.run(line)[0])
            turns += 1
        s.send(lines[0] + "\r")
        s.play("B>", "ZM ZORK1 1\r")
        s.until(lambda: ready.search(s.log), "the first prompt")
        s.send("restore\r")
        s.wait("SAV): ")
        got = turn("zork1")
        expect(got[0] == "Ok.", "restore failed")
        expect("troll" not in turn("look"), "the troll is back")
        expect("35" in turn("score"), "the score is not that of the saved game")
    return f"{turns} turns"


def test_advent():
    """Colossal Cave: the lamp and the keys, then the saved game."""
    with Session("advent", [app("advent.com"), app("advent.dat")]) as s:
        s.play("A>", "B:\r", "B>", "ADVENT 12345\r",
               "instructions?", "no\r", "small brick building", "in\r",
               "bottle of water here", "get lamp\r", "OK", "get keys\r",
               "OK", "out\r", "end of road again", "suspend\r",
               "acceptable?", "yes\r", "B>", "ADVENT 12345\r",
               "saved adventure?", "yes\r", "end of road again", "invent\r",
               "Brass lantern", "quit\r", "really", "yes\r", "32 out of", "",
               "B>")
    return "a saved game goes on"


def test_mazezam():
    """The title, the first moves, the end."""
    with Session("mazezam", [app("mazezam.com")]) as s:
        s.play("A>", "B:MAZEZAM\r", "Press SPACE", " ")
        s.until(lambda: "Humble Origins" in s.screen.text(), "the level")
        s.send("6")
        row = lambda y: s.screen.text().split("\n")[y][35:45]
        s.until(lambda: row(11).startswith("O P"), "the first step")
        s.send("6")
        s.until(lambda: row(11).startswith("O  P"), "the second step")
        s.send("q")
        s.until(lambda: "GAME OVER" in s.screen.text(), "the end")
    return "played"


def test_qe():
    """Edit a file, save it, print it."""
    note = os.path.join(WORK, "note.txt")
    with open(note, "w") as f:
        f.write("One line\r\nTwo lines\r\nThree lines\r\n\x1a")
    with Session("qe", [app("qe.com"), note]) as s:
        s.play("A>", "B:QE B:NOTE.TXT\r", "Three lines",
               "iHello \x1bjjddGoThe last line\rand more\x1b", "more", ":",
               ":", "w\r", "Renaming", "q\r", "A>", "TYPE B:NOTE.TXT\r",
               "more")
        s.until(lambda: "NOTE.TXT\nHello One line\nTwo lines\nThe last line\n"
                "and more\n" in s.screen.text(), "the new text")
    return "edited a file"


def test_clib():
    """The C library: test/clib.c prints "ok" or "FAILED" for each check."""
    with Session("clib", [os.path.join(BUILD, "test", "clib.com")]) as s:
        s.play("A>", "B:CLIB one two\r", "name? ", "Bob\r", "hello, Bob")
        s.until(lambda: "A>" in s.log, "the end of the program")
        text = s.screen.text()
        expect("FAILED" not in text, text)
        expect(text.count(": ok") == 14, text)
    return "14 checks"


def main():
    tests = {k[5:]: v for k, v in globals().items() if k.startswith("test_")}
    names = sys.argv[1:] or list(tests)
    for name in names:
        if name not in tests:
            sys.exit(f"apps.py: no test {name}. Tests: {' '.join(tests)}")
    os.makedirs(WORK, exist_ok=True)
    bad = 0
    with concurrent.futures.ProcessPoolExecutor(4) as pool:
        jobs = {name: pool.submit(tests[name]) for name in names}
        for name, job in jobs.items():
            try:
                print(f"ok    {name}: {job.result()}", flush=True)
            except Exception as e:
                bad += 1
                print(f"FAIL  {name}: {e}", flush=True)
    print(f"{len(names) - bad} of {len(names)} programs passed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
