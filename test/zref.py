#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""zref.py - a small Z-machine, version 3, to check ZM (apps/zm) against.

It shares no code with ZM. It has the same random numbers, so the same
commands must give the same text. The output is not wrapped.

usage: zref.py STORY SEED < COMMANDS
"""
import sys

A2 = " \n0123456789.,!?_#'\"/\\-:()"
ALPHABETS = ["abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ", A2]


def signed(v):
    return v - 65536 if v & 0x8000 else v


class Story:
    def __init__(self, data, seed):
        self.original = bytes(data)
        self.m = bytearray(data)
        self.m[1] &= 0x0F
        self.seed = seed
        self.pc = self.w(6)
        self.frames = [[[], [], None, None]]    # locals, stack, return, result
        self.text = []
        self.saved = None
        self.memory_output = None

    def w(self, a):
        return self.m[a] << 8 | self.m[a + 1]

    def put(self, a, v):
        self.m[a], self.m[a + 1] = v >> 8 & 255, v & 255

    def byte(self):
        self.pc += 1
        return self.m[self.pc - 1]

    def word(self):
        self.pc += 2
        return self.w(self.pc - 2)

    def get(self, n, peek=False):
        local, stack = self.frames[-1][:2]
        if n == 0:
            return stack[-1] if peek else stack.pop()
        return local[n - 1] if n < 16 else self.w(self.w(12) + 2 * (n - 16))

    def set(self, n, v, replace=False):
        v &= 0xFFFF
        local, stack = self.frames[-1][:2]
        if n == 0:
            if replace:
                stack.pop()
            stack.append(v)
        elif n < 16:
            local[n - 1] = v
        else:
            self.put(self.w(12) + 2 * (n - 16), v)

    def store(self, v):
        self.set(self.byte(), v)

    def out(self, s):
        if self.memory_output is not None:
            a = self.memory_output
            for c in s:
                n = self.w(a)
                self.m[a + 2 + n] = ord(c)
                self.put(a, n + 1)
        else:
            self.text.append(s)

    def string(self, a, inside=False):
        """The text at a, and the address after it."""
        z = []
        while True:
            v = self.w(a)
            a += 2
            z += [v >> 10 & 31, v >> 5 & 31, v & 31]
            if v & 0x8000:
                break
        s, shift, i = "", 0, 0
        while i < len(z):
            c = z[i]
            i += 1
            if c in (1, 2, 3) and i < len(z):
                s += self.string(2 * self.w(self.w(24) + 2 * (32 * (c - 1) + z[i])))[0]
                i += 1
            elif c == 0:
                s += " "
            elif c in (4, 5):
                shift = c - 3
                continue
            elif c == 6 and shift == 2:
                if i + 1 < len(z):
                    s += chr(z[i] << 5 | z[i + 1])
                i += 2
            elif c >= 6:
                s += ALPHABETS[shift][c - 6]
            shift = 0
        return s, a

    def obj(self, n):
        return self.w(10) + 62 + 9 * (n - 1)

    def name(self, n):
        return self.string(self.w(self.obj(n) + 7) + 1)[0]

    def props(self, n):
        """(number, address of the data, length) of each property."""
        a = self.w(self.obj(n) + 7)
        a += 1 + 2 * self.m[a]
        while self.m[a]:
            yield self.m[a] & 31, a + 1, (self.m[a] >> 5) + 1
            a += 2 + (self.m[a] >> 5)

    def unlink(self, n):
        o = self.obj(n)
        parent = self.m[o + 4]
        if parent:
            a = self.obj(parent) + 6
            while self.m[a] != n:
                a = self.obj(self.m[a]) + 5
            self.m[a] = self.m[o + 5]
        self.m[o + 4] = self.m[o + 5] = 0

    def branch(self, condition):
        b = self.byte()
        offset = b & 63
        if not b & 64:
            offset = offset << 8 | self.byte()
            if offset & 0x2000:
                offset -= 0x4000
        if bool(condition) == bool(b & 128):
            if offset in (0, 1):
                self.leave(offset)
            else:
                self.pc += offset - 2

    def leave(self, v):
        _, _, self.pc, result = self.frames.pop()
        self.set(result, v)

    def random(self, n):
        n = signed(n)
        if n <= 0:
            self.seed = -n or 1
            return 0
        self.seed = (self.seed * 25173 + 13849) & 0xFFFF
        return ((self.seed >> 8 | self.seed << 8) & 0x7FFF) % n + 1

    def tokenise(self, line, text, parse):
        dictionary = self.w(8)
        count = self.m[dictionary]
        separators = self.m[dictionary + 1:dictionary + 1 + count].decode()
        a = dictionary + 1 + count
        size, entries = self.m[a], self.w(a + 1)
        words = {}
        for i in range(entries):
            e = a + 3 + i * size
            words.setdefault(bytes(self.m[e:e + 4]), e)
        tokens, start = [], None
        for i, c in enumerate(line + " "):
            if c == " " or c in separators:
                if start is not None:
                    tokens.append((line[start:i], start))
                    start = None
                if c != " ":
                    tokens.append((c, i))
            elif start is None:
                start = i
        tokens = tokens[:self.m[parse]]
        self.m[parse + 1] = len(tokens)
        for i, (word, at) in enumerate(tokens):
            z = []
            for c in word:
                if c in ALPHABETS[0]:
                    z.append(ALPHABETS[0].index(c) + 6)
                elif c in A2[2:]:
                    z += [5, A2.index(c) + 6]
                else:
                    z += [5, 6, ord(c) >> 5, ord(c) & 31]
            z = (z + [5] * 6)[:6]
            key = (z[0] << 10 | z[1] << 5 | z[2]) << 16 | z[3] << 10 | z[4] << 5 | z[5]
            key = (key | 0x8000).to_bytes(4, "big")
            self.put(parse + 2 + 4 * i, words.get(key, 0))
            self.m[parse + 4 + 4 * i] = len(word)
            self.m[parse + 5 + 4 * i] = at + 1

    def run(self, line=None):
        """Run to the next input, or to the end. Returns the text. A line
        goes to the input that waits."""
        if line is not None:
            text, parse = self.waits
            line = line.lower()[:self.m[text] - 1]
            self.m[text + 1:text + 2 + len(line)] = line.encode() + b"\0"
            self.tokenise(line, text, parse)
        self.text = []
        while True:
            r = self.step()
            if r:
                return "".join(self.text), r == "end"

    def step(self):
        op = self.byte()
        operand = {0: self.word, 1: self.byte, 2: lambda: self.get(self.byte())}
        if op < 0x80:
            a = [operand[2 if op & 0x40 else 1](), operand[2 if op & 0x20 else 1]()]
            return self.two(op & 31, a)
        if op < 0xB0:
            return self.one(op & 15, operand[op >> 4 & 3]())
        if op < 0xC0:
            return self.zero(op & 15)
        types, a = self.byte(), []
        for shift in (6, 4, 2, 0):
            t = types >> shift & 3
            if t == 3:
                break
            a.append(operand[t]())
        return self.two(op & 31, a) if op < 0xE0 else self.var(op & 31, a)

    def two(self, op, a):
        x, y = a[0], a[1]
        sx, sy = signed(x), signed(y)
        o = self.obj(x)
        attribute = o + (y >> 3), 0x80 >> (y & 7)
        if op == 1:
            self.branch(x in a[1:])
        elif op == 2:
            self.branch(sx < sy)
        elif op == 3:
            self.branch(sx > sy)
        elif op in (4, 5):
            v = signed((self.get(x) + (1 if op == 5 else -1)) & 0xFFFF)
            self.set(x, v)
            self.branch(v > sy if op == 5 else v < sy)
        elif op == 6:
            self.branch(self.m[o + 4] == y)
        elif op == 7:
            self.branch(x & y == y)
        elif op == 8:
            self.store(x | y)
        elif op == 9:
            self.store(x & y)
        elif op == 10:
            self.branch(self.m[attribute[0]] & attribute[1])
        elif op == 11:
            self.m[attribute[0]] |= attribute[1]
        elif op == 12:
            self.m[attribute[0]] &= ~attribute[1]
        elif op == 13:
            self.set(x, y, True)
        elif op == 14:
            self.unlink(x)
            p = self.obj(y)
            self.m[o + 4], self.m[o + 5], self.m[p + 6] = y, self.m[p + 6], x
        elif op == 15:
            self.store(self.w(x + 2 * y & 0xFFFF))
        elif op == 16:
            self.store(self.m[x + y & 0xFFFF])
        elif op == 17:
            v = self.w(self.w(10) + 2 * (y - 1))
            for n, at, size in self.props(x):
                if n == y:
                    v = self.m[at] if size == 1 else self.w(at)
            self.store(v)
        elif op == 18:
            self.store(sum(at for n, at, _ in self.props(x) if n == y))
        elif op == 19:
            numbers = [n for n, _, _ in self.props(x)] + [0]
            self.store(numbers[numbers.index(y) + 1] if y else numbers[0])
        elif op == 20:
            self.store(x + y)
        elif op == 21:
            self.store(x - y)
        elif op == 22:
            self.store(x * y)
        elif op in (23, 24):
            q = abs(sx) // abs(sy) * (1 if sx * sy >= 0 else -1)
            self.store(q if op == 23 else sx - q * sy)
        else:
            raise ValueError(f"2OP {op}")

    def one(self, op, x):
        o = self.obj(x)
        if op == 0:
            self.branch(x == 0)
        elif op in (1, 2):
            v = self.m[o + (5 if op == 1 else 6)]
            self.store(v)
            self.branch(v)
        elif op == 3:
            self.store(self.m[o + 4])
        elif op == 4:
            self.store((self.m[x - 1] >> 5) + 1 if x else 0)
        elif op in (5, 6):
            self.set(x, self.get(x) + (1 if op == 5 else -1))
        elif op == 7:
            self.out(self.string(x)[0])
        elif op == 9:
            self.unlink(x)
        elif op == 10:
            self.out(self.name(x))
        elif op == 11:
            self.leave(x)
        elif op == 12:
            self.pc += signed(x) - 2
        elif op == 13:
            self.out(self.string(2 * x)[0])
        elif op == 14:
            self.store(self.get(x, True))
        elif op == 15:
            self.store(~x)
        else:
            raise ValueError(f"1OP {op}")

    def zero(self, op):
        if op in (0, 1):
            self.leave(1 - op)
        elif op in (2, 3):
            s, self.pc = self.string(self.pc)
            self.out(s)
            if op == 3:
                self.out("\n")
                self.leave(1)
        elif op == 4:
            pass
        elif op == 5:
            self.saved = bytes(self.m), self.pc, [[list(f[0]), list(f[1]), *f[2:]]
                                                 for f in self.frames]
            self.branch(True)
        elif op == 6:
            if self.saved:
                m, self.pc, frames = self.saved
                self.m = bytearray(m)
                self.frames = [[list(f[0]), list(f[1]), *f[2:]] for f in frames]
            self.branch(self.saved)
        elif op == 7:
            self.__init__(self.original, self.seed)
        elif op == 8:
            self.leave(self.get(0))
        elif op == 9:
            self.get(0)
        elif op == 10:
            return "end"
        elif op == 11:
            self.out("\n")
        elif op == 12:
            pass
        elif op == 13:
            self.branch(sum(self.original[64:2 * self.w(26)]) & 0xFFFF == self.w(28))
        else:
            raise ValueError(f"0OP {op}")
        return None

    def var(self, op, a):
        if op == 0:
            if a[0] == 0:
                self.store(0)
                return None
            result, back, at = self.byte(), self.pc, 2 * a[0]
            count = self.m[at]
            local = [self.w(at + 1 + 2 * i) for i in range(count)]
            local[:len(a) - 1] = a[1:count + 1]
            self.frames.append([local[:count], [], back, result])
            self.pc = at + 1 + 2 * count
        elif op == 1:
            self.put(a[0] + 2 * a[1] & 0xFFFF, a[2])
        elif op == 2:
            self.m[a[0] + a[1] & 0xFFFF] = a[2] & 255
        elif op == 3:
            for n, at, size in self.props(a[0]):
                if n == a[1]:
                    if size == 1:
                        self.m[at] = a[2] & 255
                    else:
                        self.put(at, a[2])
        elif op == 4:
            self.waits = a[0], a[1]
            return "input"
        elif op == 5:
            self.out(chr(a[0]))
        elif op == 6:
            self.out(str(signed(a[0])))
        elif op == 7:
            self.store(self.random(a[0]))
        elif op == 8:
            self.frames[-1][1].append(a[0])
        elif op == 9:
            v = self.get(0)
            self.set(a[0], v, True)
        elif op == 19:
            if signed(a[0]) == 3:
                self.memory_output = a[1]
                self.put(a[1], 0)
            elif signed(a[0]) == -3:
                self.memory_output = None
        elif op in (10, 11, 20, 21):
            pass
        else:
            raise ValueError(f"VAR {op}")
        return None


def main():
    story = Story(open(sys.argv[1], "rb").read(), int(sys.argv[2]))
    text, end = story.run()
    print(text, end="")
    for line in sys.stdin:
        if end:
            break
        line = line.rstrip("\n")
        text, end = story.run(line)
        print(line + "\n" + text, end="")
    print()


if __name__ == "__main__":
    main()
