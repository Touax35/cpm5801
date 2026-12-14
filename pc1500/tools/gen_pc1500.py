#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky
#
# Generates the KiCad 7 schematic of the original Sharp PC-1500 (pc1500/kicad/),
# transcribed from the Sharp manuals. See pc1500/README.md for the source of
# every sheet and for the spots that could not be read.
#
#   python3 pc1500/tools/gen_pc1500.py
#
# The drawing helpers are those of hardware/tools/gen_schematic.py: every
# symbol is a box drawn here, connections are global labels and power
# symbols on the pin ends, so the project needs no external library.

import os
import uuid

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'kicad')
PROJECT = 'pc1500'
NS = uuid.UUID('6c1b8a4e-1500-4c50-8000-000000001500')
G = 2.54

def uid(*parts):
    return str(uuid.uuid5(NS, '/'.join(str(p) for p in parts)))


def q(s):
    return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def f(v):
    v = round(v, 4)
    return ('%.4f' % v).rstrip('0').rstrip('.') if v != int(v) else str(int(v))


FONT = '(effects (font (size 1.27 1.27)))'
FONT_HIDE = '(effects (font (size 1.27 1.27)) hide)'

# ---------------------------------------------------------------------------
# Symbol library (embedded in each sheet as lib_symbols)
# ---------------------------------------------------------------------------

SYMBOLS = {}   # name -> dict(text=..., pins={number: (x, y, side)}, power=bool)


def P(num, name, typ='passive'):
    return (str(num), name, typ)


def box(name, left=(), right=(), top=(), bottom=(), width=20.32, ref='U',
        value=None, footprint='', datasheet='', descr=''):
    """A rectangular symbol. Pins are lists of P(...) or None (a gap)."""
    n = max(len(left), len(right), 1)
    if (n + 1) % 2:
        n += 1
    h = (n + 1) * G
    m = max(len(top), len(bottom))
    width = max(width, (m + 1) * G)
    w2 = round(width / 2 / G) * G
    h2 = h / 2
    pins = {}
    lines = []

    def pin(p, x, y, ang, side):
        num, nm, typ = p
        hide = ''
        lines.append(
            f'(pin {typ} line (at {f(x)} {f(y)} {ang}) (length 2.54){hide} '
            f'(name {q(nm)} {FONT}) (number {q(num)} {FONT}))')
        assert num not in pins, (name, num)
        pins[num] = (x, y, side)

    for i, p in enumerate(left):
        if p:
            pin(p, -w2 - G, h2 - G * (i + 1), 0, 'L')
    for i, p in enumerate(right):
        if p:
            pin(p, w2 + G, h2 - G * (i + 1), 180, 'R')
    for i, p in enumerate(top):
        if p:
            pin(p, (i - (len(top) - 1) / 2) * G, h2 + G, 270, 'T')
    for i, p in enumerate(bottom):
        if p:
            pin(p, (i - (len(bottom) - 1) / 2) * G, -h2 - G, 90, 'B')
    value = value or name
    text = (
        f'(symbol {q(PROJECT + ":" + name)} (pin_names (offset 1.016)) (in_bom yes) (on_board yes)\n'
        f'  (property "Reference" {q(ref)} (at {f(-w2)} {f(h2 + 1.27)} 0) (effects (font (size 1.27 1.27)) (justify left bottom)))\n'
        f'  (property "Value" {q(value)} (at {f(-w2)} {f(-h2 - 1.27)} 0) (effects (font (size 1.27 1.27)) (justify left top)))\n'
        f'  (property "Footprint" {q(footprint)} (at 0 0 0) {FONT_HIDE})\n'
        f'  (property "Datasheet" {q(datasheet)} (at 0 0 0) {FONT_HIDE})\n'
        f'  (property "Description" {q(descr)} (at 0 0 0) {FONT_HIDE})\n'
        f'  (symbol {q(name + "_0_1")} (rectangle (start {f(-w2)} {f(h2)}) (end {f(w2)} {f(-h2)}) '
        f'(stroke (width 0.254) (type default)) (fill (type background))))\n'
        f'  (symbol {q(name + "_1_1")}\n    ' + '\n    '.join(lines) + ')\n)')
    SYMBOLS[name] = dict(text=text, pins=pins, ref=ref, value=value,
                         footprint=footprint, power=False, h2=h2, w2=w2)


def two_pin(name, ref, graphic, horizontal=False, t1='passive', t2='passive',
            n1='1', n2='2', footprint='', length=1.27, span=3.81):
    """A two-pin part: vertical (pin 1 at the top) or horizontal (pin 1 left)."""
    if horizontal:
        p1 = (-span, 0, 0, 'L')
        p2 = (span, 0, 180, 'R')
    else:
        p1 = (0, span, 270, 'T')
        p2 = (0, -span, 90, 'B')
    hide = ' hide' if n1 == '1' else ''
    text = (
        f'(symbol {q(PROJECT + ":" + name)} (pin_numbers hide) (pin_names (offset 0){hide}) (in_bom yes) (on_board yes)\n'
        f'  (property "Reference" {q(ref)} (at {f(2.54 if not horizontal else 0)} {f(1.27 if not horizontal else 2.54)} 0) (effects (font (size 1.27 1.27)) (justify left)))\n'
        f'  (property "Value" {q(name)} (at {f(2.54 if not horizontal else 0)} {f(-1.27 if not horizontal else -2.54)} 0) (effects (font (size 1.27 1.27)) (justify left)))\n'
        f'  (property "Footprint" {q(footprint)} (at 0 0 0) {FONT_HIDE})\n'
        f'  (property "Datasheet" "" (at 0 0 0) {FONT_HIDE})\n'
        f'  (symbol {q(name + "_0_1")} {graphic})\n'
        f'  (symbol {q(name + "_1_1")}\n'
        f'    (pin {t1} line (at {f(p1[0])} {f(p1[1])} {p1[2]}) (length {f(length)}) (name {q(n1)} {FONT}) (number "1" {FONT}))\n'
        f'    (pin {t2} line (at {f(p2[0])} {f(p2[1])} {p2[2]}) (length {f(length)}) (name {q(n2)} {FONT}) (number "2" {FONT})))\n)')
    SYMBOLS[name] = dict(text=text, pins={'1': p1[:2] + (p1[3],), '2': p2[:2] + (p2[3],)},
                         ref=ref, value=name, footprint=footprint, power=False)


def power_sym(name, graphic, pin_type='power_in', ref='#PWR'):
    text = (
        f'(symbol {q(PROJECT + ":" + name)} (power) (pin_names (offset 0)) (in_bom yes) (on_board yes)\n'
        f'  (property "Reference" {q(ref)} (at 0 -3.81 0) {FONT_HIDE})\n'
        f'  (property "Value" {q(name)} (at 0 3.556 0) {FONT})\n'
        f'  (property "Footprint" "" (at 0 0 0) {FONT_HIDE})\n'
        f'  (property "Datasheet" "" (at 0 0 0) {FONT_HIDE})\n'
        f'  (symbol {q(name + "_0_1")} {graphic})\n'
        f'  (symbol {q(name + "_1_1")} (pin {pin_type} line (at 0 0 0) (length 0) hide (name {q(name)} {FONT}) (number "1" {FONT})))\n)')
    SYMBOLS[name] = dict(text=text, pins={'1': (0, 0, 'P')}, ref=ref, value=name,
                         footprint='', power=True)


STROKE = '(stroke (width 0.254) (type default))'
NOFILL = '(fill (type none))'

power_sym('GND', f'(polyline (pts (xy 0 0) (xy 0 -1.27) (xy 1.27 -1.27) (xy 0 -2.54) (xy -1.27 -1.27) (xy 0 -1.27)) {STROKE} {NOFILL})')
power_sym('F-GND', f'(polyline (pts (xy 0 0) (xy 0 -1.27)) {STROKE} {NOFILL}) (polyline (pts (xy -1.27 -1.27) (xy 1.27 -1.27)) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy -1.27 -1.27) (xy -1.905 -2.54)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -1.27) (xy -0.635 -2.54)) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy 1.27 -1.27) (xy 0.635 -2.54)) {STROKE} {NOFILL})')
for _p in ('VCC', 'VGG', 'VBAT'):
    power_sym(_p, f'(polyline (pts (xy 0 0) (xy 0 1.27)) {STROKE} {NOFILL}) (polyline (pts (xy -1.27 1.27) (xy 1.27 1.27)) {STROKE} {NOFILL})')

class Sheet:
    def __init__(self, fname, title, page, source=''):
        self.source = source
        self.fname = fname
        self.title = title
        self.page = page
        self.items = []
        self.used = set()
        self.sym_uuid = uid('sheet', fname)
        self.npwr = 0

    def path(self):
        return f'/{ROOT_UUID}/{self.sym_uuid}'

    def place(self, sym, ref, x, y, conns, value=None, extra_props=None):
        """Place a symbol. conns maps pin number -> net name, '~' (no connect),
        'PWR:<name>' (power symbol on the pin end)."""
        s = SYMBOLS[sym]
        self.used.add(sym)
        value = value or s['value']
        u = uid(self.fname, ref)
        sides = {p[2] for p in s['pins'].values()}
        if 'h2' in s:                      # box: reference above, value below
            rp, vp = (x, y - s['h2'] - 3.81, ''), (x, y + s['h2'] + 3.81, '')
        elif sym == 'SolderJumper_3':      # reference above, value hidden
            rp, vp = (x, y - 2.54, ''), (x, y, ' hide')
        elif sides == {'L', 'R'}:          # horizontal two-pin part
            rp, vp = (x, y - 3.81, ''), (x, y + 3.81, '')
        else:                              # vertical two-pin part: text on the right
            rp, vp = (x + 2.54, y - 1.27, 'L'), (x + 2.54, y + 1.27, 'L')

        def eff(p):
            if p[2] == 'L':
                return '(effects (font (size 1.27 1.27)) (justify left))'
            return '(effects (font (size 1.27 1.27))%s)' % p[2]
        props = [
            f'(property "Reference" {q(ref)} (at {f(rp[0])} {f(rp[1])} 0) {eff(rp)})',
            f'(property "Value" {q(value)} (at {f(vp[0])} {f(vp[1])} 0) {eff(vp)})',
            f'(property "Footprint" {q(s["footprint"])} (at {f(x)} {f(y)} 0) {FONT_HIDE})',
            f'(property "Datasheet" "" (at {f(x)} {f(y)} 0) {FONT_HIDE})',
        ]
        for k, v in (extra_props or {}).items():
            props.append(f'(property {q(k)} {q(v)} (at {f(x)} {f(y)} 0) {FONT_HIDE})')
        pins = ' '.join(f'(pin {q(n)} (uuid {uid(self.fname, ref, "pin", n)}))' for n in s['pins'])
        self.items.append(
            f'(symbol (lib_id {q(PROJECT + ":" + sym)}) (at {f(x)} {f(y)} 0) (unit 1) (in_bom yes) (on_board yes) (dnp no)\n'
            f'  (uuid {u})\n  ' + '\n  '.join(props) + f'\n  {pins}\n'
            f'  (instances (project {q(PROJECT)} (path {q(self.path())} (reference {q(ref)}) (unit 1))))\n)')
        for n, net in conns.items():
            n = str(n)
            assert n in s['pins'], (sym, ref, n)
            px, py, side = s['pins'][n]
            ax, ay = x + px, y - py
            if net == '~':
                self.items.append(f'(no_connect (at {f(ax)} {f(ay)}) (uuid {uid(self.fname, ref, n, "nc")}))')
            elif net.startswith('PWR:'):
                self.power(net[4:], ax, ay, side)
            else:
                self.label(net, ax, ay, side, key=(ref, n))
        missing = set(s['pins']) - {str(k) for k in conns}
        assert not missing, (ref, sorted(missing))

    def power(self, name, x, y, side='T'):
        self.used.add(name)
        self.npwr += 1
        ref = ('#FLG' if name == 'PWR_FLAG' else '#PWR') + f'{self.page}{self.npwr:02d}'
        # A ground points down; the other symbols point up. On a top pin the
        # symbol is drawn upward, which is the usual look.
        rot = 0
        if name == 'GND' and side == 'T':
            rot = 180
        elif name != 'GND' and side == 'B':
            rot = 180
        u = uid(self.fname, 'pwr', self.npwr)
        self.items.append(
            f'(symbol (lib_id {q(PROJECT + ":" + name)}) (at {f(x)} {f(y)} {rot}) (unit 1) (in_bom yes) (on_board yes) (dnp no)\n'
            f'  (uuid {u})\n'
            f'  (property "Reference" {q(ref)} (at {f(x)} {f(y)} 0) {FONT_HIDE})\n'
            f'  (property "Value" {q(name)} (at {f(x)} {f(y + (3.81 if name == "GND" else -3.81))} 0) {FONT})\n'
            f'  (property "Footprint" "" (at {f(x)} {f(y)} 0) {FONT_HIDE})\n'
            f'  (property "Datasheet" "" (at {f(x)} {f(y)} 0) {FONT_HIDE})\n'
            f'  (pin "1" (uuid {uid(self.fname, "pwr", self.npwr, "pin")}))\n'
            f'  (instances (project {q(PROJECT)} (path {q(self.path())} (reference {q(ref)}) (unit 1))))\n)')

    def label(self, net, x, y, side, key=None):
        ang, just = {'L': (180, 'right'), 'R': (0, 'left'), 'T': (90, 'left'), 'B': (270, 'right')}[side]
        u = uid(self.fname, 'lbl', net, x, y)
        self.items.append(
            f'(global_label {q(net)} (shape passive) (at {f(x)} {f(y)} {ang}) (fields_autoplaced)\n'
            f'  (effects (font (size 1.27 1.27)) (justify {just}))\n  (uuid {u})\n'
            f'  (property "Intersheetrefs" "${{INTERSHEET_REFS}}" (at {f(x)} {f(y)} 0) {FONT_HIDE})\n)')

    def text(self, s, x, y, size=1.5):
        u = uid(self.fname, 'text', x, y)
        self.items.append(f'(text {q(s)} (at {f(x)} {f(y)} 0) (effects (font (size {size} {size})) (justify left top)) (uuid {u}))')

    # Small helpers for two-pin parts drawn vertically: top net, bottom net.
    def v2(self, sym, ref, x, y, top, bottom, value=None):
        self.place(sym, ref, x, y, {'1': top, '2': bottom}, value=value)

    def h2(self, sym, ref, x, y, left, right, value=None):
        self.place(sym, ref, x, y, {'1': left, '2': right}, value=value)

    def decoupling(self, refs, x, y, value='100nF', net='PWR:VCC'):
        for i, r in enumerate(refs):
            self.v2('C', r, x + i * 7.62, y, net, 'PWR:GND', value=value)

    def write(self, root=False, sheets=()):
        lib = '\n'.join(SYMBOLS[n]['text'] for n in sorted(self.used))
        body = '\n'.join(self.items)
        extra = ''
        if root:
            for sh in sheets:
                extra += sh.sheet_block()
            extra += '\n(sheet_instances (path "/" (page "1")))\n'
        u = ROOT_UUID if root else uid('file', self.fname)
        txt = (f'(kicad_sch (version 20230121) (generator eeschema)\n'
               f'(uuid {u})\n(paper "A3")\n'
               f'(title_block (title {q(self.title)}) (date "2026-12-14") (rev "0.1") '
               f'(company "Sharp PC-1500 (schema original retranscrit)") (comment 1 "Genere par pc1500/tools/gen_pc1500.py, ne pas modifier a la main") '
               f'(comment 2 {q(self.source)}) (comment 3 "Les points douteux sont marques ? : voir pc1500/README.md"))\n'
               f'(lib_symbols\n{lib}\n)\n{body}\n{extra})\n')
        with open(os.path.join(OUT, self.fname), 'w') as fh:
            fh.write(txt)

    def sheet_block(self):
        x, y = SHEET_POS[self.fname]
        w, h = 50.8, 20.32
        return (f'(sheet (at {f(x)} {f(y)}) (size {f(w)} {f(h)}) (fields_autoplaced)\n'
                f'  (stroke (width 0.1524) (type solid)) (fill (color 0 0 0 0.0000))\n'
                f'  (uuid {self.sym_uuid})\n'
                f'  (property "Sheetname" {q(self.title)} (at {f(x)} {f(y - 0.7)} 0) (effects (font (size 1.27 1.27)) (justify left bottom)))\n'
                f'  (property "Sheetfile" {q(self.fname)} (at {f(x)} {f(y + h + 0.6)} 0) (effects (font (size 1.27 1.27)) (justify left top)))\n'
                f'  (instances (project {q(PROJECT)} (path "/{ROOT_UUID}" (page {q(self.page)})))))\n')


ROOT_UUID = uid('root')
SHEET_POS = {}

# ---------------------------------------------------------------------------
# Graphics of the two-pin parts
# ---------------------------------------------------------------------------
RECT_V = f'(rectangle (start -1.016 2.54) (end 1.016 -2.54) {STROKE} {NOFILL})'
CAP_V = (f'(polyline (pts (xy -2.032 0.762) (xy 2.032 0.762)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy -2.032 -0.762) (xy 2.032 -0.762)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy 0 2.54) (xy 0 0.762)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -2.54) (xy 0 -0.762)) {STROKE} {NOFILL})')
CPOL_V = CAP_V + f' (polyline (pts (xy -1.778 1.778) (xy -0.762 1.778)) {STROKE} {NOFILL}) (polyline (pts (xy -1.27 2.286) (xy -1.27 1.27)) {STROKE} {NOFILL})'
DIODE_V = (f'(polyline (pts (xy -1.27 1.27) (xy 1.27 1.27) (xy 0 -1.27) (xy -1.27 1.27)) {STROKE} {NOFILL}) '
           f'(polyline (pts (xy -1.27 -1.27) (xy 1.27 -1.27)) {STROKE} {NOFILL}) '
           f'(polyline (pts (xy 0 2.54) (xy 0 1.27)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -2.54) (xy 0 -1.27)) {STROKE} {NOFILL})')
XTAL_H = (f'(rectangle (start -1.143 2.032) (end 1.143 -2.032) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy -1.905 1.27) (xy -1.905 -1.27)) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy 1.905 1.27) (xy 1.905 -1.27)) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy -2.54 0) (xy -1.905 0)) {STROKE} {NOFILL}) (polyline (pts (xy 2.54 0) (xy 1.905 0)) {STROKE} {NOFILL})')
SW_H = (f'(circle (center -2.032 0) (radius 0.508) {STROKE} {NOFILL}) (circle (center 2.032 0) (radius 0.508) {STROKE} {NOFILL}) '
        f'(polyline (pts (xy -1.524 0.254) (xy 1.524 1.524)) {STROKE} {NOFILL})')
KEY_H = (f'(circle (center 0 0) (radius 2.032) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy -2.54 0) (xy -2.032 0)) {STROKE} {NOFILL}) (polyline (pts (xy 2.54 0) (xy 2.032 0)) {STROKE} {NOFILL})')
BAT_V = (f'(polyline (pts (xy -2.032 1.27) (xy 2.032 1.27)) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy -1.016 0.508) (xy 1.016 0.508)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy -2.032 -0.508) (xy 2.032 -0.508)) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy -1.016 -1.27) (xy 1.016 -1.27)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy 0 2.54) (xy 0 1.27)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -2.54) (xy 0 -1.27)) {STROKE} {NOFILL})')
BUZ_V = (f'(circle (center 0 0) (radius 1.905) {STROKE} {NOFILL}) (rectangle (start -0.762 1.016) (end 0.762 -1.016) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy 0 2.54) (xy 0 1.905)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -2.54) (xy 0 -1.905)) {STROKE} {NOFILL})')
TH_V = RECT_V + f' (polyline (pts (xy -1.778 -2.032) (xy -1.778 -1.27) (xy 1.778 1.778)) {STROKE} {NOFILL})'

two_pin('R', 'R', RECT_V)
two_pin('C', 'C', CAP_V)
two_pin('CP', 'C', CPOL_V, n1='+', n2='-')
two_pin('D', 'D', DIODE_V, n1='A', n2='K')
two_pin('Crystal', 'X', XTAL_H, horizontal=True)
two_pin('Switch', 'SW', SW_H, horizontal=True)
two_pin('Key', 'K', KEY_H, horizontal=True)
two_pin('Battery', 'BT', BAT_V, n1='+', n2='-')
two_pin('Buzzer', 'BZ', BUZ_V)
two_pin('Thermistor', 'TH', TH_V)

I, O, B, T, W, PS, NCT = 'input', 'output', 'bidirectional', 'tri_state', 'power_in', 'passive', 'no_connect'


def trim(name, ref='VR'):
    """Variable resistor: 1 and 3 the ends, 2 the wiper."""
    g = (f'(rectangle (start -1.016 2.54) (end 1.016 -2.54) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy 2.54 0) (xy 1.27 0) (xy 1.778 0.508)) {STROKE} {NOFILL})')
    text = (
        f'(symbol {q(PROJECT + ":" + name)} (pin_numbers hide) (pin_names (offset 0) hide) (in_bom yes) (on_board yes)\n'
        f'  (property "Reference" {q(ref)} (at 3.81 1.27 0) (effects (font (size 1.27 1.27)) (justify left)))\n'
        f'  (property "Value" {q(name)} (at 3.81 -1.27 0) (effects (font (size 1.27 1.27)) (justify left)))\n'
        f'  (property "Footprint" "" (at 0 0 0) {FONT_HIDE})\n  (property "Datasheet" "" (at 0 0 0) {FONT_HIDE})\n'
        f'  (symbol {q(name + "_0_1")} {g})\n'
        f'  (symbol {q(name + "_1_1")}\n'
        f'    (pin passive line (at 0 3.81 270) (length 1.27) (name "1" {FONT}) (number "1" {FONT}))\n'
        f'    (pin passive line (at 3.81 0 180) (length 1.27) (name "W" {FONT}) (number "2" {FONT}))\n'
        f'    (pin passive line (at 0 -3.81 90) (length 1.27) (name "3" {FONT}) (number "3" {FONT})))\n)')
    SYMBOLS[name] = dict(text=text, pins={'1': (0, 3.81, 'T'), '2': (3.81, 0, 'R'), '3': (0, -3.81, 'B')},
                         ref=ref, value=name, footprint='', power=False)


trim('Trim')
trim('Jumper3', ref='JP')

# --- Sharp LSI (pin names as printed on the PC-1500 circuit diagram) -------
# LH5801: numbering of the TRM 2-2-4 figure; pin names of the circuit
# diagram (p. 154). The diagram prints ME1 on 30 and ME0 on 29, and the H
# pins in the order H0 H4 H2 H6 H1 H5 H3 H7 (27..20), unlike the TRM figure.
box('LH5801',
    left=[P(58, 'R/~{W}', O), P(59, 'PΦ', O), P(60, 'PV', O), P(61, 'PU', O), P(62, 'φOS', O),
          P(63, 'XL0', PS), P(64, 'XL1', PS), P(65, 'WAIT', I)] +
         [P(66 + i, f'IN{7 - i}', I) for i in range(8)] + [P(74, 'NC', NCT), P(75, 'NC', NCT), P(76, 'NC', NCT)],
    right=[P(38 - i, f'D{7 - i}', B) for i in range(8)] +
          [P(30, 'ME1', O), P(29, 'ME0', O), P(28, 'OD', O)] +
          [P(27 - i, n, O) for i, n in enumerate(['H0', 'H4', 'H2', 'H6', 'H1', 'H5', 'H3', 'H7'])],
    top=[P(57, 'NC', NCT)] + [P(56 - i, f'AD{15 - i}', O) for i in range(7)] + [P(49, 'VGG', W), P(48, 'AD8', O),
         P(47, 'GND', W)] + [P(46 - i, f'AD{7 - i}', O) for i in range(8)],
    bottom=[P(1, 'RESET', I), P(2, 'NC', NCT), P(3, 'BRQ', I), P(4, 'BFI', I), P(5, 'VGG', W), P(6, 'BFO', O),
            P(7, '~{OPF}', O), P(8, 'BAK', O), P(9, 'VCC', W), P(10, 'VGG', W), P(11, 'VM', PS), P(12, 'VDIS', PS),
            P(13, 'VA', PS), P(14, 'VB', PS), P(15, 'NMI', I), P(16, 'MI', I), P(17, '~{HIN}', PS), P(18, 'HA', PS),
            P(19, 'DIS', O)],
    width=55.88, value='LH5801', descr='Sharp LH5801 CPU (PC-1500)')

box('LH5810',
    left=[P(46, 'φOS', I), P(47, 'CL1', PS), P(48, 'SD1', I), P(49, 'LC', NCT), P(50, 'CL0', PS), P(51, 'SD0', O)] +
         [P(52 + i, f'D{i}', B) for i in range(8)] + [P(60, 'PA0', B)],
    right=[P(30, 'RS1', I), P(29, 'RS0', I), P(28, '~{CS2}', I), P(27, 'CS1', I), P(26, 'CS0', I)] +
          [P(25 - i, f'PC{7 - i}', O) for i in range(8)] + [P(17, 'PΦ', PS), P(16, 'PB7', B)],
    top=[P(45, 'IRQ', I), P(44, 'RESET', O), P(43, 'INT', O), P(42, 'WAIT', O), P(41, 'DME1', O), P(40, 'DME0', O),
         P(39, 'VCC', W), P(38, 'GND', W), P(37, 'W1', I), P(36, 'W0', I), P(35, 'ME1', I), P(34, 'ME0', I),
         P(33, 'R/~{W}', I), P(32, 'RS3', I), P(31, 'RS2', I)],
    bottom=[P(i, f'PA{i}', B) for i in range(1, 8)] + [P(8, 'GND', W)] + [P(9 + i, f'PB{i}', B) for i in range(7)],
    width=50.8, value='LH5810', descr='Sharp LH5810 / LH5811 I/O port controller')

box('SC613128F',
    left=[P(23, 'A9', I), P(24, 'A8', I), P(25, 'A13', I), P(26, 'OE1', I), P(27, 'VCC', W), None,
          P(28, 'NC', NCT), P(29, 'A12', I), P(30, 'A7', I), P(31, 'A6', I), P(32, 'A5', I)],
    right=[P(5 - i, f'D{7 - i}', T) for i in range(5)] + [P(54, 'VSS', W)] + [P(53 - i, f'D{2 - i}', T) for i in range(3)] +
          [P(50, 'A0', I)],
    top=[P(22, 'A11', I), P(21, '~{OE2}', I)] + [P(n, 'NC', NCT) for n in range(20, 7, -1)] + [P(7, 'A10', I), P(6, '~{CS}', I)],
    bottom=[P(33, 'A4', I), P(34, 'A3', I)] + [P(n, 'NC', NCT) for n in range(35, 48)] + [P(48, 'A2', I), P(49, 'A1', I)],
    width=48.26, value='SC613128F', descr='Sharp 16K x 8 mask ROM (PC-1500 system ROM)')

box('SC882G',
    left=[P(24 + i, f'S{26 + i}', O) for i in range(5)] + [P(29, 'GND', W)] + [P(30 + i, f'S{31 + i}', O) for i in range(6)],
    right=[P(5 - i, f'S{7 - i}', O) for i in range(5)] + [P(60, 'S2', O), P(59, 'S1', O), P(58, 'B5', I), P(57, 'B7', I),
           P(56, 'B8', I), P(55, 'B1', I)],
    top=[P(23 - i, f'S{25 - i}', O) for i in range(18)],
    bottom=[P(36 + i, f'S{37 + i}', O) for i in range(4)] +
           [P(40, 'VA', PS), P(41, 'VB', PS), P(42, 'DIS', I), P(43, 'HA', I), P(44, 'DIO4', B), P(45, 'DIO3', B),
            P(46, 'DIO2', B), P(47, 'DIO1', B), P(48, 'VDD', W), P(49, 'R/~{W}', I), P(50, 'CE', I), P(51, 'B6', I),
            P(52, 'B4', I), P(53, 'B3', I), P(54, 'B2', I)],
    width=50.8, value='SC-882G', descr='Sharp LCD driver with display RAM (PC-1500)')

box('uPD1990AC', left=[P(1, 'C2', I), P(2, 'C1', I), P(3, 'C0', I), P(4, 'STB', I), P(5, 'CS', I), P(6, 'DATA IN', I),
                       P(7, 'GND', W)],
    right=[P(14, 'VDD', W), P(13, 'XTAL', PS), P(12, 'XTAL', PS), P(11, 'OUT ENBL', I), P(10, 'TP', O),
           P(9, 'DATA OUT', O), P(8, 'CLK', I)], width=15.24, value='µPD1990AC', descr='NEC serial RTC')

box('TC5514P', left=[P(1, 'A6', I), P(2, 'A5', I), P(3, 'A4', I), P(4, 'A3', I), P(5, 'A0', I), P(6, 'A1', I),
                     P(7, 'A2', I), P(8, '~{CE}', I), P(9, 'GND', W)],
    right=[P(18, 'VDD', W), P(17, 'A7', I), P(16, 'A8', I), P(15, 'A9', I), P(14, 'I/O1', B), P(13, 'I/O2', B),
           P(12, 'I/O3', B), P(11, 'I/O4', B), P(10, 'R/~{W}', I)], width=15.24, value='TC5514P',
    descr='Toshiba 1K x 4 CMOS SRAM')
box('HM6116', left=[P(1, 'A7', I), P(2, 'A6', I), P(3, 'A5', I), P(4, 'A4', I), P(5, 'A3', I), P(6, 'A2', I),
                    P(7, 'A1', I), P(8, 'A0', I), P(9, 'I/O1', B), P(10, 'I/O2', B), P(11, 'I/O3', B), P(12, 'GND', W)],
    right=[P(24, 'VDD', W), P(23, 'A8', I), P(22, 'A9', I), P(21, 'R/~{W}', I), P(20, '~{OE}', I), P(19, 'A10', I),
           P(18, '~{CS}', I), P(17, 'I/O8', B), P(16, 'I/O7', B), P(15, 'I/O6', B), P(14, 'I/O5', B), P(13, 'I/O4', B)],
    width=15.24, value='HM6116', descr='Hitachi 2K x 8 CMOS SRAM')
box('TC40H139F', left=[P(1, '~{1G}', I), P(2, '1A', I), P(3, '1B', I), P(4, '~{1Y0}', O), P(5, '~{1Y1}', O),
                       P(6, '~{1Y2}', O), P(7, '~{1Y3}', O), P(8, 'VSS', W)],
    right=[P(16, 'VDD', W), P(15, '~{2G}', I), P(14, '2A', I), P(13, '2B', I), P(12, '~{2Y0}', O), P(11, '~{2Y1}', O),
           P(10, '~{2Y2}', O), P(9, '~{2Y3}', O)], width=12.7, value='TC40H139F')
box('TC40H138F', left=[P(1, 'A', I), P(2, 'B', I), P(3, 'C', I), P(4, '~{G2A}', I), P(5, '~{G2B}', I), P(6, 'G1', I),
                       P(7, '~{Y7}', O), P(8, 'VSS', W)],
    right=[P(16, 'VDD', W), P(15, '~{Y0}', O), P(14, '~{Y1}', O), P(13, '~{Y2}', O), P(12, '~{Y3}', O), P(11, '~{Y4}', O),
           P(10, '~{Y5}', O), P(9, '~{Y6}', O)], width=12.7, value='TC40H138F')
box('TC40H000F', left=[P(1, '1A', I), P(2, '1B', I), None, P(4, '2A', I), P(5, '2B', I), None,
                       P(9, '3A', I), P(10, '3B', I), None, P(12, '4A', I), P(13, '4B', I)],
    right=[P(3, '1Y', O), None, None, P(6, '2Y', O), None, None, P(8, '3Y', O), None, None, P(11, '4Y', O)],
    top=[P(14, 'VDD', W)], bottom=[P(7, 'VSS', W)], width=10.16, value='TC40H000F', descr='Quad 2-input NAND')
box('TC50H001F', left=[P(3, '3', PS), P(5, '5', PS), P(7, '7', PS), P(9, '9', PS), P(11, '11', PS), P(14, '14', PS),
                       None, P(13, 'NC', NCT), P(16, 'NC', NCT)],
    right=[P(2, '2', PS), P(4, '4', PS), P(6, '6', PS), P(10, '10', PS), P(12, '12', PS), P(15, '15', PS)],
    top=[P(1, 'VDD', W)], bottom=[P(8, 'VSS', W)], width=10.16, value='TC50H001F',
    descr='Hex buffer, 16 pins; buffer pairs 3-2, 5-4, 7-6, 9-10, 11-12, 14-15 (direction: see the sheet)')
box('NPN', left=[P(1, 'B', I)], right=[P(2, 'C', PS), P(3, 'E', PS)], width=7.62, ref='Q')
box('PNP', left=[P(1, 'B', I)], right=[P(2, 'C', PS), P(3, 'E', PS)], width=7.62, ref='Q')
box('NJFET', left=[P(1, 'G', I)], right=[P(2, 'D', PS), P(3, 'S', PS)], width=7.62, ref='Q')
box('PJFET', left=[P(1, 'G', I)], right=[P(2, 'D', PS), P(3, 'S', PS)], width=7.62, ref='Q')
box('Conn40', left=[P(i, f'{i}') for i in range(1, 21)], right=[P(i, f'{i}') for i in range(21, 41)],
    width=10.16, ref='CN', value='Connecteur 40 broches')
box('Conn60', left=[P(i, f'{i}') for i in range(1, 31)], right=[P(i, f'{i}') for i in range(31, 61)],
    width=10.16, ref='CN', value='Connecteur 60 broches')
box('Jack', left=[P(1, '+'), P(2, '-')], width=7.62, ref='J', value='ADAPTER Jack')

# ---------------------------------------------------------------------------
# Sheets. Net names: those printed on the diagram where it prints one,
# otherwise a descriptive name. Power: VGG (permanent supply), VCC (switched
# supply), GND, VBAT, F-GND.
# ---------------------------------------------------------------------------
SRC_154 = 'Source : Technical Reference Manual PC-1500, 5-1 PC-1500, p. 154 (photos)'
AD = [f'AD{i}' for i in range(16)]
D = [f'D{i}' for i in range(8)]


def pw(n):
    return 'PWR:' + n


# --- Sheet 2: CPU ------------------------------------------------------------
cpu = Sheet('cpu.kicad_sch', 'CPU LH5801', '2', SRC_154)
c = {'58': 'R/~{W}', '59': '~', '60': 'PV', '61': 'PU', '62': 'φOS', '63': 'XL0', '64': 'XL1', '65': 'WAIT',
     '74': '~', '75': '~', '76': '~', '30': 'ME1', '29': 'ME0', '28': 'OD', '57': '~', '49': pw('VGG'),
     '47': pw('GND'), '1': 'RESET', '2': '~', '3': 'BRQ?', '4': 'BF1', '5': pw('VGG'), '6': 'BFO', '7': '~',
     '8': '~', '9': pw('VCC'), '10': pw('VGG'), '11': 'VM', '12': 'VDISP', '13': 'VA', '14': 'VB', '15': pw('GND'),
     '16': 'INT', '17': 'HA', '18': 'HA', '19': 'DIS'}
for i in range(8):
    c[str(73 - i)] = f'IN{i}'
    c[str(31 + i)] = f'CD{i}'
for i in range(8):
    c[str(39 + i)] = AD[i]
for i in range(8, 16):
    c[str(48 if i == 8 else 41 + i)] = AD[i]
for pin, n in zip(range(27, 19, -1), ['H0', 'H4', 'H2', 'H6', 'H1', 'H5', 'H3', 'H7']):
    c[str(pin)] = n
cpu.place('LH5801', 'IC1', 190.5, 139.7, c)
cpu.h2('Crystal', 'X1', 101.6, 76.2, 'XL0', 'XL1', value='Ceramic 2.6MHz')
cpu.v2('C', 'C1', 91.44, 88.9, 'XL0', pw('GND'), value='100pF')
cpu.v2('C', 'C2', 111.76, 88.9, 'XL1', pw('GND'), value='100pF')
cpu.v2('R', 'R1', 76.2, 50.8, 'R/~{W}', pw('GND'), value='560Ω')
cpu.v2('R', 'R2', 274.32, 76.2, 'ME0', pw('GND'), value='560Ω')
cpu.v2('R', 'R3', 287.02, 76.2, 'DIS', pw('GND'), value='560Ω')
for i in range(16):
    cpu.v2('R', f'RA{i}', 40.64 + i * 7.62, 236.22, AD[i], pw('GND'), value='560Ω')
for i in range(8):
    cpu.h2('R', f'RD{i}', 299.72, 101.6 + i * 7.62, f'CD{i}', D[i], value='470Ω')
cpu.h2('R', 'R4', 299.72, 170.18, pw('VCC'), 'VCC_IO', value='10Ω')
cpu.text('Reseaux RA0-RA15 (« 560Ω×16 ») et RD0-RD7 (« 470Ω×8 ») : un composant par ligne ici.\n'
         'Le schema imprime 560Ω/470Ω ; la valeur reelle est peut-etre en kΩ (voir README).\n'
         'BRQ : destination non tracee (probablement GND). ~HIN et HA sont relies sur le schema.\n'
         'Numeros de broche : figure 2-2-4 du TRM ; noms : schema p. 154 (ME1 = 30, ME0 = 29).', 30.48, 20.32)

# --- Sheet 3: I/O port, clock, buzzer -----------------------------------------
io = Sheet('io.kicad_sch', 'E/S LH5810, horloge µPD1990AC, buzzer', '3', SRC_154)
c = {'46': 'φOS', '47': 'IO_CL', '50': 'IO_CL', '48': 'IO_SD1', '49': '~', '51': 'CMTOUT', '60': 'PA0',
     '30': 'AD1', '29': 'AD0', '28': 'IO_~{CS2}', '27': 'AD13', '26': 'AD12', '17': 'IO_PΦ?', '16': 'PB7',
     '45': 'INT(IRQ)', '44': 'RESET', '43': 'INT', '42': 'WAIT', '41': 'DME1', '40': 'DME0', '39': 'VCC_IO',
     '38': pw('GND'), '37': 'W1', '36': 'IO_W0', '35': 'ME1', '34': 'ME0', '33': 'R/~{W}', '32': 'AD3', '31': 'AD2',
     '8': pw('GND'), '9': 'PB0', '10': 'PB1', '11': 'CMTIN', '12': 'PB3', '13': pw('GND'), '14': 'RTC_TP',
     '15': 'RTC_DOUT'}
for i in range(8):
    c[str(52 + i)] = D[i]
    c[str(25 - i)] = f'PC{7 - i}'
for i in range(1, 8):
    c[str(i)] = f'PA{i}'
io.place('LH5810', 'IC2', 139.7, 139.7, c)
io.v2('R', 'R5', 76.2, 101.6, pw('VCC'), 'IO_SD1', value='100Ω')
io.v2('R', 'R6', 215.9, 76.2, pw('VCC'), 'IO_~{CS2}', value='3.3Ω')
io.v2('R', 'R7', 228.6, 76.2, 'IO_~{CS2}', pw('GND'), value='100Ω')
io.v2('D', 'D1', 241.3, 76.2, 'IO_~{CS2}', 'Y3', value='DAP202')
io.v2('R', 'R8', 60.96, 213.36, pw('VCC'), 'PB0', value='100Ω')
io.v2('R', 'R9', 73.66, 213.36, pw('VCC'), 'PB1', value='100Ω')
io.place('Jumper3', 'JP1', 101.6, 223.52, {'1': pw('GND'), '2': 'PB3', '3': pw('VCC')}, value='Japon GND / export VCC')
# INT(IRQ) and W1 from the 60-pin connector: 100Ω x 2 to GND
io.v2('R', 'R10', 254.0, 228.6, 'INT(IRQ)', pw('GND'), value='100Ω')
io.v2('R', 'R11', 266.7, 228.6, 'W1', pw('GND'), value='100Ω')
# ON/BREAK input on PB7: buffer 5 -> 4 of IC12 (TC50H001F, see connectors sheet)
io.v2('R', 'R12', 279.4, 180.34, 'PB7', 'BRK_N', value='560Ω')
io.v2('C', 'C3', 292.1, 180.34, 'BRK_N', pw('GND'), value='26pF')
io.v2('D', 'D2', 304.8, 180.34, 'BRK_N', pw('VCC'), value='DAP202')
io.v2('R', 'R13', 317.5, 180.34, 'BRK_N', 'BF1', value='56Ω')
io.v2('C', 'C4', 330.2, 180.34, 'BF1', pw('VGG'), value='0.1µF')
# Clock
io.place('uPD1990AC', 'IC3', 330.2, 101.6,
         {'1': 'PC5', '2': 'PC4', '3': 'PC3', '4': 'PC1', '5': 'RTC_~{CS}', '6': 'PC0', '7': pw('GND'),
          '14': pw('VGG'), '13': 'RTC_X1', '12': 'RTC_X2', '11': 'PC3', '10': 'RTC_TP', '9': 'RTC_DOUT', '8': 'PC2'})
io.h2('Crystal', 'X2', 381.0, 63.5, 'RTC_X1', 'RTC_X2', value='DT-38 32.768kHz')
io.v2('C', 'C5', 370.84, 76.2, 'RTC_X1', pw('GND'), value='CG 30pF')
io.v2('C', 'C6', 391.16, 76.2, 'RTC_X2', pw('GND'), value='CD 15pF')
io.v2('R', 'R14', 381.0, 127.0, pw('VCC'), 'RTC_TP', value='56Ω')
io.v2('R', 'R15', 393.7, 127.0, pw('VCC'), 'RTC_DOUT', value='56Ω')
io.v2('R', 'R16', 299.72, 63.5, pw('VCC'), 'RTC_~{CS}', value='100Ω')
io.place('NPN', 'Q1', 342.9, 152.4, {'1': 'Q1_B', '2': 'RTC_~{CS}', '3': pw('GND')}, value='2SC2412')
io.h2('R', 'R17', 317.5, 152.4, 'RESET', 'Q1_B', value='5.6Ω')
# Buzzer: gate 3 of IC9 (TC40H000F, see memory sheet)
io.v2('R', 'R18', 241.3, 248.92, pw('VCC'), 'BUZ_A', value='100Ω')
io.v2('D', 'D3', 254.0, 248.92, 'BUZ_A', 'PC6', value='DAP202')
io.v2('D', 'D4', 266.7, 248.92, 'BUZ_A', 'BUZ_D4?', value='DAP202')
io.v2('Buzzer', 'BZ1', 292.1, 248.92, 'BUZ_OUT', pw('VGG'), value='BUZZER')
io.text('Horloge : C0-C2, STB, CLK, DATA IN sur PC0-PC5, TP et DATA OUT sur PB5/PB6 (lu sur le schema,\n'
        'recoupe avec MAME pc1500.cpp). OUT ENBL est relie a C0 (PC3).\n'
        'RS0 : le schema ecrit « AD2 » ; la carte memoire du TRM (registres F004H-F00FH) impose AD0.\n'
        'PB3 : cavalier Japon = GND, export = VCC. PB4 a GND.\n'
        'BUZ_D4? et l\'entree 10 de la porte du buzzer : destination non tracee.', 30.48, 20.32)

# --- Sheet 4: ROM, RAM, chip select, reset --------------------------------------
mem = Sheet('mem.kicad_sch', 'ROM, RAM, selection de boitiers, reset', '4', SRC_154)
c = {'6': 'Y3', '21': '~{INHIBIT}', '26': 'DME0', '27': pw('VCC'), '54': pw('GND'), '28': '~'}
for n in list(range(8, 21)) + list(range(35, 48)):
    c[str(n)] = '~'
rom_a = {50: 0, 49: 1, 48: 2, 34: 3, 33: 4, 32: 5, 31: 6, 30: 7, 24: 8, 23: 9, 7: 10, 22: 11, 29: 12, 25: 13}
for pin, a in rom_a.items():
    c[str(pin)] = AD[a]
for pin, d in {51: 0, 52: 1, 53: 2, 1: 3, 2: 4, 3: 5, 4: 6, 5: 7}.items():
    c[str(pin)] = D[d]
mem.place('SC613128F', 'IC4', 88.9, 88.9, c)
mem.v2('R', 'R19', 30.48, 50.8, 'DME0', pw('GND'), value='560Ω')
mem.v2('R', 'R20', 45.72, 40.64, pw('VCC'), '~{INHIBIT}', value='100Ω')


def ram5514(ref, x, y, amap, dmap):
    c = {'8': 'S7', '9': pw('GND'), '18': pw('VGG'), '10': 'RAM_R/~{W}'}
    for pin, a in amap.items():
        c[str(pin)] = AD[a]
    for pin, d in dmap.items():
        c[str(pin)] = D[d]
    mem.place('TC5514P', ref, x, y, c)


# pins: 1 A6, 2 A5, 3 A4, 4 A3, 5 A0, 6 A1, 7 A2, 17 A7, 16 A8, 15 A9; 14..11 I/O1..I/O4
ram5514('IC5', 190.5, 63.5, {1: 7, 2: 6, 3: 9, 4: 8, 5: 5, 6: 3, 7: 1, 17: 4, 16: 2, 15: 0},
        {14: 3, 13: 2, 12: 1, 11: 0})
ram5514('IC6', 246.38, 63.5, {1: 8, 2: 2, 3: 0, 4: 6, 5: 5, 6: 4, 7: 3, 17: 9, 16: 1, 15: 7},
        {14: 4, 13: 5, 12: 6, 11: 7})
c = {'12': pw('GND'), '24': pw('VGG'), '21': 'R/~{W}', '20': 'OD', '18': 'S0'}
for pin, a in {1: 3, 2: 4, 3: 5, 4: 2, 5: 1, 6: 9, 7: 8, 8: 10, 23: 6, 22: 7, 19: 0}.items():
    c[str(pin)] = AD[a]
for pin, d in {9: 6, 10: 5, 11: 4, 17: 0, 16: 1, 15: 2, 14: 3, 13: 7}.items():
    c[str(pin)] = D[d]
mem.place('HM6116', 'IC7', 304.8, 66.04, c)
mem.v2('D', 'D5', 210.82, 114.3, 'R/~{W}', 'RAM_R/~{W}', value='DAN202')
mem.v2('D', 'D6', 223.52, 114.3, 'AD10', 'RAM_R/~{W}', value='DAN202')
mem.v2('R', 'R21', 236.22, 114.3, 'RAM_R/~{W}', pw('GND'), value='5.6Ω')
mem.place('TC40H139F', 'IC8', 71.12, 190.5,
          {'1': 'BFO', '2': 'AD14', '3': 'AD15', '4': 'Y0', '5': 'Y1', '6': 'Y2', '7': 'Y3', '8': pw('GND'),
           '16': pw('VGG'), '15': 'S6', '14': 'AD8', '13': 'DME0', '12': '~', '11': '~', '10': '~{2Y2}', '9': '~{2Y3}'})
mem.place('TC40H138F', 'IC10', 132.08, 190.5,
          {'1': 'AD11', '2': 'AD12', '3': 'AD13', '4': 'Y1', '5': 'RST_DLY', '6': 'ME0', '7': 'S7', '8': pw('GND'),
           '16': pw('VGG'), '15': 'S0', '14': 'S1', '13': 'S2', '12': 'S3', '11': 'S4', '10': '~', '9': 'S6'})
mem.place('TC40H000F', 'IC9', 195.58, 190.5,
          {'1': '~{2Y2}', '2': '~{2Y2}', '3': 'V2', '4': '~{2Y3}', '5': '~{2Y3}', '6': 'V3',
           '9': 'BUZ_A', '10': 'BUZ_B?', '8': 'BUZ_OUT', '12': 'S6', '13': '~{WEX}', '11': 'IO_W0',
           '14': pw('VGG'), '7': pw('GND')})
mem.v2('R', 'R22', 236.22, 175.26, pw('VGG'), '~{WEX}', value='100Ω')
# Power-on reset
mem.v2('CP', 'C7', 279.4, 160.02, pw('VCC'), 'PON_N1', value='1µF 50V')
mem.v2('R', 'R23', 292.1, 177.8, 'PON_N1', pw('GND'), value='33Ω')
mem.v2('D', 'D7', 304.8, 177.8, pw('GND'), 'PON_N1', value='DAP202')
mem.place('TC50H001F', 'IC11', 330.2, 200.66,
          {'9': 'PON_N1', '10': 'PON', '1': pw('VCC'), '8': pw('GND'), '13': '~', '16': '~',
           '2': '~', '3': '~', '4': '~', '5': '~', '6': '~', '7': '~', '11': '~', '12': '~', '14': '~', '15': '~'})
mem.h2('R', 'R24', 370.84, 175.26, 'PON', 'RESET', value='10Ω')
mem.h2('R', 'R25', 370.84, 190.5, 'RESET', 'RST_DLY', value='33kΩ')
mem.v2('D', 'D8', 391.16, 203.2, 'PON', 'RST_DLY', value='DIODE')
mem.v2('CP', 'C8', 403.86, 203.2, 'RST_DLY', pw('GND'), value='1µF 50V')
mem.text('Selection : TC40H139F 1G = BFO ; Y0-Y3 tranches de 16 Ko (Y1 valide le TC40H138F, Y3 = ROM et E/S).\n'
         'TC40H138F : S0-S7 tranches de 2 Ko dans 4000H-7FFFH (ME0). S7 = RAM systeme, S0 = RAM utilisateur.\n'
         'RAM_R/~{W} = R/W OU AD10 (diodes DAN202) : les TC5514P ne s\'ecrivent que sous AD10 = 0.\n'
         'Lignes d\'adresse de la ROM : le schema ne dessine que des fils vers le bus AD ; Ax = ADx suppose.\n'
         'PON (sortie du tampon de reset) part aussi « vers µPD1990AC » : broche non identifiee.\n'
         'La sortie Y5 du TC40H138F n\'est pas reliee ; Y4 = S4 (connecteur 40 broches, NC selon la date).', 30.48, 20.32)

# --- Sheet 5: display -------------------------------------------------------------
lcd = Sheet('lcd.kicad_sch', 'Affichage : 4 x SC-882G', '5', SRC_154)
BMAP = {'58': 'AD0', '57': 'AD6', '56': 'AD7', '55': 'AD1', '51': 'AD5', '52': 'AD4', '53': 'AD3', '54': 'AD2'}
for n, (x, y) in enumerate([(88.9, 88.9), (215.9, 88.9), (88.9, 200.66), (215.9, 200.66)], start=1):
    low = n in (1, 2)
    dio = ['D3', 'D2', 'D1', 'D0'] if low else ['D7', 'D6', 'D5', 'D4']
    c = {'29': pw('GND'), '40': 'VA', '41': 'VB', '42': 'DIS', '43': 'HA', '48': pw('VGG'), '49': 'R/~{W}',
         '50': 'V2' if n in (1, 3) else 'V3'}
    for pin, net in zip(('44', '45', '46', '47'), dio):
        c[pin] = net
    c.update(BMAP)
    for k in range(1, 41):
        pin = {1: 59, 2: 60}.get(k, k - 2 if k <= 25 else (k - 2 if k <= 30 else (k - 1)))
        c[str(pin)] = f'DP{n}_S{k}'
    lcd.place('SC882G', f'IC{12 + n}', x, y, c)
lcd.text('SC-882G : DIO4-DIO1 = D3-D0 (puces 1 et 2) ou D7-D4 (puces 3 et 4). CE = V2 (puces 1 et 3) ou V3 (2 et 4).\n'
         'Bits d\'adresse imprimes B1..B8 : B5 = AD0, B7 = AD6, B8 = AD7, B1 = AD1, B6 = AD5, B4 = AD4, B3 = AD3, B2 = AD2.\n'
         'VDD : rail non identifie avec certitude, VGG suppose. Les options en pointille (diode, condensateur,\n'
         '560Ω) pres de S37-S40 ne sont pas reprises.\n'
         'Les sorties DPn_Sk vont au LCD LF8082GE (feuille a completer : photos de la barrette demandees).', 30.48, 20.32)

# --- Sheet 6: connectors and bus buffers ---------------------------------------------
cn = Sheet('connecteurs.kicad_sch', 'Connecteurs 40 et 60 broches, tampons', '6', SRC_154 + ' ; tableaux TRM 4-3-1, 4-3-2')
c = {'1': pw('VCC'), '2': 'PV', '3': 'PU', '4': 'Y0', '5': 'S4', '6': 'DME0', '15': '~{INHIBIT}', '16': 'S1',
     '17': 'S2', '18': 'S3', '19': 'Y2', '20': pw('VGG'), '21': pw('GND'), '38': 'OD', '39': 'R/~{W}', '40': pw('GND')}
for i in range(8):
    c[str(7 + i)] = D[7 - i]
for i in range(16):
    c[str(22 + i)] = AD[15 - i]
cn.place('Conn40', 'CN1', 76.2, 101.6, c)
c = {'9': 'PB0', '10': 'PC7', '11': pw('VCC'), '12': pw('VCC'), '13': '~', '14': '~', '15': 'PV', '16': 'PU',
     '25': '~{INHIBIT}', '26': '~{WEX}', '27': 'CMTIN', '28': 'W1', '29': 'CMTOUT', '30': 'INT(IRQ)', '39': 'PB1',
     '40': '~', '41': pw('VCC'), '42': pw('VCC'), '43': pw('F-GND'), '49': '~', '50': 'BFO', '51': 'φOS_60',
     '56': 'DME0_60', '57': 'R/~{W}_60', '58': 'DME1', '59': 'ME1_60', '60': 'OD_60'}
for i in range(8):
    c[str(1 + i)] = AD[7 - i]
    c[str(17 + i)] = D[7 - i]
    c[str(31 + i)] = AD[8 + i]
for n in range(44, 49):
    c[str(n)] = pw('VBAT')
for n in range(52, 56):
    c[str(n)] = pw('GND')
cn.place('Conn60', 'CN2', 228.6, 127.0, c)
cn.place('TC50H001F', 'IC12', 355.6, 101.6,
         {'11': 'R/~{W}', '12': 'R/~{W}_60', '14': 'OD', '15': 'OD_60', '9': 'ME1', '10': 'ME1_60',
          '3': 'DME0', '2': 'DME0_60', '7': 'φOS', '6': 'φOS_B', '5': 'BRK_N', '4': 'PB7',
          '1': pw('VCC'), '8': pw('GND'), '13': '~', '16': '~'})
cn.h2('R', 'R26', 355.6, 152.4, 'φOS_B', 'φOS_60', value='1Ω')
cn.text('CN1 : connecteur 40 broches (module memoire). CN2 : connecteur 60 broches (CE-150...).\n'
        'Le schema dessine le 40 broches et la liste des signaux du 60 broches ; l\'affectation des\n'
        'broches vient des tableaux 4-3-1 et 4-3-2 du TRM. CN1-5 (S4) peut etre NC selon la date de production.\n'
        'IC12 (TC50H001F) : 11->12 R/W, 14->15 OD, 9->10 ME1, 3->2 DME0, 7->6 φOS, 5->4 ON/BREAK vers PB7.', 30.48, 20.32)

# --- Sheet 7: power supply ------------------------------------------------------
SRC_SM = 'Source : Service Manual PC-1500A, 5. Key & power supply circuit (« Same as PC-1500 »)'
box('HI-MIC', left=[P(14, 'IN (VBAT)', PS), P(12, 'RESET', PS), P(11, 'RV wiper', PS), P(10, 'RV / MA151K', PS),
                    P(7, 'thermistance', PS), P(6, 'RV 250k', PS), P(5, 'GND', W)],
    right=[P(13, 'VGG', PS), P(9, 'BFO', PS), P(8, 'VCC', PS), P(3, 'VA', PS), P(2, 'VM', PS), P(1, 'VB', PS),
           P(4, 'Vdisp', PS)], width=25.4, ref='HM', value='HI-MIC (MA1066 ou EHM718L70)',
    descr='Hybrid regulator module of the PC-1500 (12 pins)')
alim = Sheet('alim.kicad_sch', 'Alimentation', '7', SRC_SM)
alim.place('Jack', 'J1', 38.1, 76.2, {'1': 'ADP+', '2': pw('GND')})
alim.v2('D', 'D9', 76.2, 63.5, 'ADP+', 'ADP_D', value='1S1588?')
alim.v2('D', 'D10', 76.2, 78.74, 'ADP_D', pw('VBAT'), value='1S1588?')
alim.v2('Battery', 'BT1', 101.6, 101.6, 'BAT+', pw('GND'), value='SUM-3 x 4')
alim.v2('D', 'D11', 114.3, 78.74, 'BAT+', pw('VBAT'), value='1SS98')
alim.v2('C', 'C9', 50.8, 127.0, 'ADP+', pw('F-GND'), value='0.1µF')
alim.v2('C', 'C10', 63.5, 127.0, pw('GND'), pw('F-GND'), value='0.1µF')
alim.place('HI-MIC', 'HM1', 190.5, 101.6,
           {'14': pw('VBAT'), '12': 'ALL_RESET', '11': 'HM_11', '10': 'HM_10', '7': 'HM_7', '6': 'HM_6',
            '5': pw('GND'), '13': pw('VGG'), '9': 'BFO', '8': pw('VCC'), '3': 'VA', '2': 'VM', '1': 'VB', '4': 'VDISP'})
alim.place('Trim', 'VR1', 139.7, 139.7, {'1': 'ALL_RESET', '2': 'HM_11', '3': 'HM_10'}, value='220kΩ')
alim.v2('D', 'D12', 152.4, 162.56, 'HM_10', 'MA_K', value='MA151K')
alim.v2('R', 'R27', 165.1, 162.56, 'MA_K', pw('GND'), value='120Ω')
alim.place('Switch', 'SW1', 139.7, 190.5, {'1': 'ALL_RESET', '2': pw('GND')}, value='ALL Reset')
alim.v2('Thermistor', 'TH1', 254.0, 76.2, pw('VCC'), 'HM_7', value='154KD')
alim.place('Trim', 'VR2', 254.0, 139.7, {'1': 'HM_6', '2': pw('GND'), '3': pw('GND')}, value='250kΩ')
alim.v2('CP', 'C11', 279.4, 114.3, pw('VGG'), pw('GND'), value='220µF 10V')
alim.v2('CP', 'C12', 292.1, 114.3, pw('VGG'), pw('GND'), value='220µF 10V')
alim.text('HM1 : module hybride HI-MIC (MA1066 ou EHM718L70). Le Service Manual dessine son interieur :\n'
          'ballast 2SB710 (PNP) pilote par 2SC1623, 2SK160 et RV 220kΩ sur les broches 10-12 (reglage de VGG),\n'
          'sortie VCC par 2SB779 + 3,2Ω (broche 9 = BFO), pont 1M/82/82 et RV 250kΩ, 2SJ84, et le diviseur\n'
          '22/13/13/22 Ω avec 2 x 0,1µF qui donne VA, VM, VB pour le LCD. Ces composants sont internes au module.\n'
          'D9/D10 : le scan imprime « 1S88L1 x2 » (lecture incertaine). Thermistance « 154KD » (サーミスタ).\n'
          'Les parties externes (RV 220kΩ, MA151K, 120Ω, RV 250kΩ, thermistance) : limites lues sur les pointilles.', 30.48, 20.32)

# --- Sheet 8: keyboard ---------------------------------------------------------------
kb = Sheet('clavier.kicad_sch', 'Matrice du clavier', '8', SRC_SM + ' ; TRM 4-4')
KEYS = [['2', '.', '1', ') >', '+', '=', 'INS ▶', '3'],
        ['5', '-', '4', 'L', '*', 'DEL ◀', 'MODE', '6'],
        ['8', 'OFF', '7', 'O', '/', 'P', 'CA CL', '9'],
        ['H', 'S', 'J', 'K', 'D', 'F', 'A', 'G'],
        ['SHIFT', '! F1', '% F5', '& F6', '" F2', '# F3', 'DEF', '$ F4'],
        ['Y', 'W', 'U', 'I', 'E', 'R', 'Q', 'T'],
        ['N', 'X', 'M', '( <', 'C', 'V', 'Z', 'B'],
        ['√ ↑', '⇕', '0', 'ENTER', 'RCL', '^', 'SML', 'π ↓']]
n = 0
for r, row in enumerate(KEYS):
    for col, k in enumerate(row):
        n += 1
        kb.place('Key', f'K{n}', 50.8 + col * 38.1, 50.8 + r * 25.4, {'1': f'IN{r}', '2': f'PA{col}'}, value=k)
kb.place('Key', 'K65', 50.8, 266.7, {'1': pw('VGG'), '2': 'BRK_KEY'}, value='BREAK ON')
kb.h2('R', 'R28', 88.9, 266.7, 'BRK_KEY', 'BF1', value='10Ω')
kb.text('Lignes IN0-IN7 (entrees du LH5801), colonnes PA0-PA7 (LH5810). Touche BREAK/ON entre VGG et BF1.\n'
        'Legendes des touches : Service Manual (symbole imprime) ; F1-F6 : codes de touche du TRM 4-4.', 30.48, 20.32)

# ---------------------------------------------------------------------------
SHEETS = [cpu, io, mem, lcd, cn, alim, kb]
for i, s in enumerate(SHEETS):
    SHEET_POS[s.fname] = (30.48 + (i % 4) * 76.2, 60.96 + (i // 4) * 40.64)

root = Sheet(PROJECT + '.kicad_sch', 'Sharp PC-1500 : schema original', '1', SRC_154)
root.text('Sharp PC-1500 : schema retranscrit des manuels Sharp\n\n'
          'Carte principale : Technical Reference Manual, 5-1 PC-1500, p. 154.\n'
          'Alimentation et clavier : Service Manual PC-1500A (identiques au PC-1500).\n'
          'Les reperes (IC1, R1...) sont attribues ici : le schema Sharp n\'en imprime pas.\n'
          'Sources, lectures incertaines, travail restant : pc1500/README.md', 30.48, 160.02, size=2)
os.makedirs(OUT, exist_ok=True)
for s in SHEETS:
    s.write()
root.write(root=True, sheets=SHEETS)
with open(os.path.join(OUT, PROJECT + '.kicad_pro'), 'w') as fh:
    fh.write('{\n  "meta": {\n    "filename": "%s.kicad_pro",\n    "version": 1\n  },\n'
             '  "schematic": {\n    "legacy_lib_dir": "",\n    "legacy_lib_list": []\n  },\n'
             '  "sheets": [\n%s\n  ]\n}\n' % (
                 PROJECT,
                 ',\n'.join('    ["%s", "%s"]' % (u, t) for u, t in
                            [(ROOT_UUID, 'Root')] + [(s.sym_uuid, s.title) for s in SHEETS])))
with open(os.path.join(OUT, PROJECT + '.kicad_sym'), 'w') as fh:
    body = '\n'.join(v['text'].replace(f'(symbol "{PROJECT}:', '(symbol "', 1) for k, v in sorted(SYMBOLS.items()))
    fh.write(f'(kicad_symbol_lib (version 20220914) (generator gen_pc1500)\n{body}\n)\n')
with open(os.path.join(OUT, 'sym-lib-table'), 'w') as fh:
    fh.write(f'(sym_lib_table\n  (lib (name "{PROJECT}")(type "KiCad")(uri "${{KIPRJMOD}}/{PROJECT}.kicad_sym")(options "")(descr "Sharp PC-1500"))\n)\n')
print('written to', os.path.normpath(OUT))
