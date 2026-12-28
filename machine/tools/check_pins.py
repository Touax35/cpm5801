#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
#
# Compares the pin numbers of the standard parts drawn by gen_schematic.py
# with the symbols of the KiCad library (kicad-symbols package).
#
#   python3 machine/tools/check_pins.py [/usr/share/kicad/symbols]
#
# For each part: the same set of pin numbers, and for each pin the same
# function (power pins by name, logic pins by their role in the gate).

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_schematic as g  # noqa: E402  (generates the schematic as a side effect)

LIB = sys.argv[1] if len(sys.argv) > 1 else '/usr/share/kicad/symbols'


def parse(s):
    tok = re.findall(r'\(|\)|"(?:[^"\\]|\\.)*"|[^\s()]+', s)
    st = [[]]
    for t in tok:
        if t == '(':
            st.append([])
        elif t == ')':
            x = st.pop()
            st[-1].append(x)
        else:
            st[-1].append(t[1:-1] if t.startswith('"') else t)
    return st[0][0]


_cache = {}


def lib_pins(lib, sym):
    if lib not in _cache:
        with open(os.path.join(LIB, lib + '.kicad_sym')) as fh:
            _cache[lib] = parse(fh.read())
    e = next(x for x in _cache[lib][1:] if isinstance(x, list) and x[0] == 'symbol' and x[1] == sym)
    for x in e:
        if isinstance(x, list) and x[0] == 'extends':
            return lib_pins(lib, x[1])
    out = {}

    def walk(n):
        for x in n:
            if isinstance(x, list):
                if x[0] == 'symbol':
                    walk(x)
                elif x[0] == 'pin':
                    name = next(y for y in x if isinstance(y, list) and y[0] == 'name')[1]
                    num = next(y for y in x if isinstance(y, list) and y[0] == 'number')[1]
                    out[num] = (name, x[1])
    walk(e)
    return out


def my_pins(sym):
    text = g.SYMBOLS[sym]['text']
    return {m.group(3): (m.group(2), m.group(1))
            for m in re.finditer(r'\(pin (\w+) line .*?\(name "([^"]*)".*?\(number "([^"]*)"', text)}


CHECKS = [
    ('74HC688', '74xx', '74HC688'), ('74HC138', '74xx', '74HC138'), ('74HC30', '74xx', '74LS30'),
    ('74HC10', '74xx', '74LS10'), ('74HC32', '74xx', '74LS32'), ('74HCT14', '74xx', '74LS14'),
    ('74HC74', '74xx', '74HC74'), ('74LVC125', '74xx', '74LVC125'), ('74AHCT1G125', '74xGxx', '74AHCT1G125'),
    ('AS6C1008', 'Memory_RAM', 'AS6C1008-xxP'), ('AT28C64B', 'Memory_EPROM', '27C64'),
    ('TPS63000', 'Regulator_Switching', 'TPS63000'), ('MCP1700-3302E', 'Regulator_Linear', 'MCP1700x-330xxTT'),
    ('Micro_SD_Card_Det', 'Connector', 'Micro_SD_Card_Det1'),
]
# Names that differ on purpose: the EEPROM has /WE where the EPROM has /PGM,
# and NC where the EPROM has VPP; the 628128 calls the data pins Q.
ALIAS = {'~{PGM}': '~{WE}', 'VPP': 'NC', '~{CS1}': '~{CE1}', 'CS2': 'CE2', 'VO': 'VO', 'VI': 'VI',
         'PGND': ('PGND', 'PAD'), 'P=R': '~{P=R}', 'G': '~{G}'}


def norm(name):
    return re.sub(r'^Q(\d)$', r'D\1', name)


bad = 0
for mine, lib, sym in CHECKS:
    a, b = my_pins(mine), lib_pins(lib, sym)
    if mine == 'Micro_SD_Card_Det':   # the shield pad is 'SH' in KiCad 10, '10' here
        b = {('10' if k == 'SH' else k): v for k, v in b.items()}
    extra = {n for n in set(a) - set(b) if a[n][0] == 'NC'}   # NC pins the library leaves out
    a = {n: v for n, v in a.items() if n not in extra}
    if set(a) != set(b):
        print(f'{mine}: pin numbers differ: only here {sorted(set(a) - set(b))}, only in {lib}:{sym} {sorted(set(b) - set(a))}')
        bad += 1
        continue
    for n in sorted(a, key=int):
        my_name, lib_name = a[n][0], b[n][0]
        if lib_name in ('~', ''):          # unnamed gate pin: compare the direction only
            ok = (b[n][1] == 'input') == (a[n][1] == 'input')
        else:
            want = ALIAS.get(lib_name, lib_name)
            want = want if isinstance(want, tuple) else (want,)
            ok = norm(my_name) in [norm(w) for w in want] or norm(my_name) == norm(lib_name)
            parts = [q.strip('~{}') for q in lib_name.split('/')]   # KiCad 10: 'CS1/CE1', 'DQ0'
            ok = ok or my_name.strip('~{}') in parts or my_name.replace('D', 'DQ', 1) == lib_name
            if lib in ('74xx',) and sym in ('74HC74',):
                ok = my_name.lstrip('~{').rstrip('}').lstrip('12') in lib_name or my_name[-1] == lib_name[-1]
        if not ok:
            print(f'{mine} pin {n}: "{my_name}" ({a[n][1]}) here, "{lib_name}" ({b[n][1]}) in {lib}:{sym}')
            bad += 1
    print(f'{mine:18s} = {lib}:{sym} ({len(a)} pins)')
print('errors:', bad)
sys.exit(1 if bad else 0)
