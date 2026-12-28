#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
#
# Generates the KiCad 7 schematic of the CP/M-5801 machine (machine/kicad/).
#
#   python3 machine/tools/gen_schematic.py
#
# Every symbol is drawn here as a box, so the project needs no external
# symbol library. The pin numbers of the standard parts (74HC, memories,
# regulators) are those of the KiCad libraries: machine/tools/check_pins.py
# compares them. The pin numbers of the LH5801 come from the pin table of
# Chapter 2 of the LH5801 manual (pc1500/datasheets/Chapter_2_LH5801_Complete.md)
# and from the terminal list of the PC-1500 Technical Reference Manual
# (4-3-3). Those two sources differ on a few pins: the pins whose name ends
# in "?" and the solder jumpers JP3, JP4, JP5, JP15 to JP17 cover them (see
# machine/doc/cpu-interface.md). The LH5810 pins come from its specification
# (pc1500/components/doc/LH5810_specification.md, 3-3-3).
#
# Connections are made with global labels and power symbols placed on the
# pin ends, so the generator needs no wire routing.

import os
import uuid

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'kicad')
PROJECT = 'cpm5801'
NS = uuid.UUID('6c1b8a4e-5801-4c50-8000-000000005801')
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
for _p in ('VCC', '+3V3', 'VBAT'):
    power_sym(_p, f'(polyline (pts (xy 0 0) (xy 0 1.27)) {STROKE} {NOFILL}) (polyline (pts (xy -1.27 1.27) (xy 1.27 1.27)) {STROKE} {NOFILL})')
power_sym('PWR_FLAG', f'(polyline (pts (xy 0 0) (xy 0 1.27) (xy -1.016 1.905) (xy 0 2.54) (xy 1.016 1.905) (xy 0 1.27)) {STROKE} {NOFILL})',
          pin_type='power_out', ref='#FLG')

RECT_V = f'(rectangle (start -1.016 2.54) (end 1.016 -2.54) {STROKE} {NOFILL})'
RECT_H = f'(rectangle (start -2.54 1.016) (end 2.54 -1.016) {STROKE} {NOFILL})'
CAP_V = (f'(polyline (pts (xy -2.032 0.762) (xy 2.032 0.762)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy -2.032 -0.762) (xy 2.032 -0.762)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy 0 2.54) (xy 0 0.762)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -2.54) (xy 0 -0.762)) {STROKE} {NOFILL})')
IND_V = (f'(arc (start 0 2.54) (mid 0.635 1.905) (end 0 1.27) {STROKE} {NOFILL}) '
         f'(arc (start 0 1.27) (mid 0.635 0.635) (end 0 0) {STROKE} {NOFILL}) '
         f'(arc (start 0 0) (mid 0.635 -0.635) (end 0 -1.27) {STROKE} {NOFILL}) '
         f'(arc (start 0 -1.27) (mid 0.635 -1.905) (end 0 -2.54) {STROKE} {NOFILL})')
LED_V = (f'(polyline (pts (xy -1.27 1.27) (xy 1.27 1.27) (xy 0 -1.27) (xy -1.27 1.27)) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy -1.27 -1.27) (xy 1.27 -1.27)) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy 0 2.54) (xy 0 1.27)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -2.54) (xy 0 -1.27)) {STROKE} {NOFILL})')
XTAL_H = (f'(rectangle (start -1.143 2.032) (end 1.143 -2.032) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy -1.905 1.27) (xy -1.905 -1.27)) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy 1.905 1.27) (xy 1.905 -1.27)) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy -2.54 0) (xy -1.905 0)) {STROKE} {NOFILL}) (polyline (pts (xy 2.54 0) (xy 1.905 0)) {STROKE} {NOFILL})')
SW_H = (f'(circle (center -2.032 0) (radius 0.508) {STROKE} {NOFILL}) (circle (center 2.032 0) (radius 0.508) {STROKE} {NOFILL}) '
        f'(polyline (pts (xy -1.524 0.254) (xy 1.524 1.524)) {STROKE} {NOFILL})')
SWPB_H = (f'(circle (center -2.032 0) (radius 0.508) {STROKE} {NOFILL}) (circle (center 2.032 0) (radius 0.508) {STROKE} {NOFILL}) '
          f'(polyline (pts (xy -2.54 1.27) (xy 2.54 1.27)) {STROKE} {NOFILL}) (polyline (pts (xy 0 1.27) (xy 0 2.54)) {STROKE} {NOFILL})')
BAT_V = (f'(polyline (pts (xy -2.032 1.27) (xy 2.032 1.27)) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy -1.016 0.508) (xy 1.016 0.508)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy -2.032 -0.508) (xy 2.032 -0.508)) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy -1.016 -1.27) (xy 1.016 -1.27)) (stroke (width 0.508) (type default)) {NOFILL}) '
         f'(polyline (pts (xy 0 2.54) (xy 0 1.27)) {STROKE} {NOFILL}) (polyline (pts (xy 0 -2.54) (xy 0 -1.27)) {STROKE} {NOFILL})')
SJ2_H = (f'(arc (start -0.254 1.016) (mid -1.27 0) (end -0.254 -1.016) (stroke (width 0) (type default)) (fill (type outline))) '
         f'(arc (start 0.254 -1.016) (mid 1.27 0) (end 0.254 1.016) (stroke (width 0) (type default)) (fill (type outline))) '
         f'(rectangle (start -0.508 0.508) (end 0.508 -0.508) (stroke (width 0) (type default)) (fill (type outline)))')

two_pin('R', 'R', RECT_V, footprint='Resistor_SMD:R_0805_2012Metric')
two_pin('C', 'C', CAP_V, footprint='Capacitor_SMD:C_0805_2012Metric')
two_pin('L', 'L', IND_V, footprint='Inductor_SMD:L_Taiyo-Yuden_NR-40xx')
two_pin('LED', 'D', LED_V, n1='A', n2='K', footprint='LED_SMD:LED_0805_2012Metric')
two_pin('Crystal', 'Y', XTAL_H, horizontal=True, footprint='Crystal:Crystal_HC49-4H_Vertical')
two_pin('SW_Power', 'SW', SW_H, horizontal=True, footprint='Button_Switch_THT:SW_Slide_SPDT_Straight_CK_OS102011MS2Q')
two_pin('SW_Reset', 'SW', SWPB_H, horizontal=True, footprint='Button_Switch_SMD:SW_SPST_TL3342')
two_pin('Battery_3xAA', 'BT', BAT_V, n1='+', n2='-', footprint='Battery:BatteryHolder_Keystone_2462_2xAA')
two_pin('SolderJumper_2_Bridged', 'JP', SJ2_H, horizontal=True, footprint='Jumper:SolderJumper-2_P1.3mm_Bridged_RoundedPad1.0x1.5mm')


def jumper3():
    name = 'SolderJumper_3'
    g = (f'(rectangle (start -2.54 1.27) (end 2.54 -1.27) {STROKE} {NOFILL}) '
         f'(polyline (pts (xy -1.27 0) (xy -0.508 0)) {STROKE} {NOFILL}) (polyline (pts (xy 1.27 0) (xy 0.508 0)) {STROKE} {NOFILL})')
    text = (
        f'(symbol {q(PROJECT + ":" + name)} (pin_numbers hide) (pin_names (offset 0) hide) (in_bom yes) (on_board yes)\n'
        f'  (property "Reference" "JP" (at -2.54 2.54 0) (effects (font (size 1.27 1.27)) (justify left)))\n'
        f'  (property "Value" {q(name)} (at 3.81 -2.54 0) (effects (font (size 1.27 1.27)) (justify left)))\n'
        f'  (property "Footprint" "Jumper:SolderJumper-3_P1.3mm_Open_RoundedPad1.0x1.5mm" (at 0 0 0) {FONT_HIDE})\n'
        f'  (property "Datasheet" "" (at 0 0 0) {FONT_HIDE})\n'
        f'  (symbol {q(name + "_0_1")} {g})\n'
        f'  (symbol {q(name + "_1_1")}\n'
        f'    (pin passive line (at -5.08 0 0) (length 2.54) (name "A" {FONT}) (number "1" {FONT}))\n'
        f'    (pin passive line (at 0 -3.81 90) (length 2.54) (name "C" {FONT}) (number "2" {FONT}))\n'
        f'    (pin passive line (at 5.08 0 180) (length 2.54) (name "B" {FONT}) (number "3" {FONT})))\n)')
    SYMBOLS[name] = dict(text=text, pins={'1': (-5.08, 0, 'L'), '2': (0, -3.81, 'B'), '3': (5.08, 0, 'R')},
                         ref='JP', value=name, footprint='', power=False)


jumper3()


def conn(n, name=None):
    name = name or f'Conn_01x{n:02d}'
    box(name, left=[P(i + 1, f'Pin_{i + 1}') for i in range(n)], width=5.08, ref='J',
        footprint=f'Connector_PinHeader_2.54mm:PinHeader_1x{n:02d}_P2.54mm_Vertical')


for _n in (3, 6, 8, 10, 12):
    conn(_n)

I, O, B, T, W, PI, PS, NCT = ('input', 'output', 'bidirectional', 'tri_state', 'power_in',
                              'power_in', 'passive', 'no_connect')

# --- LH5801 -----------------------------------------------------------------
# Pin table of Chapter 2 of the LH5801 manual (2-2-4) and the PC-1500
# Technical Reference Manual 4-3-3. "?" = the two sources differ (pins 29,
# 30, 48, 49) or the pin is not used and its function is not certain.
box('LH5801',
    left=[P(1, 'RESET', I), P(15, 'NMI', I), P(16, 'MI', I), P(65, 'WAIT', I),
          None,
          P(3, 'BRQ', I), P(4, 'BFI', I), P(6, 'BFO', PS),
          P(5, 'VGG?', PS), P(10, 'VGG?', PS),
          None,
          P(63, 'XL0', PS), P(64, 'XL1', PS), P(62, 'φOS', O), P(59, 'φP', PS),
          None,
          P(73, 'IN0', I), P(72, 'IN1', I), P(71, 'IN2', I), P(70, 'IN3', I),
          P(69, 'IN4', I), P(68, 'IN5', I), P(67, 'IN6', I), P(66, 'IN7', I),
          None,
          P(7, 'OPF', O), P(8, 'BAK', O), P(28, 'OD', PS), P(61, 'PU', O), P(60, 'PV', O),
          None,
          P(2, 'NC', NCT), P(57, 'NC', NCT),
          P(74, 'NC', PS), P(75, 'NC', PS), P(76, 'NC', PS), P(77, 'NC?', PS),
          P(78, 'NC?', PS), P(79, 'NC?', PS), P(80, 'NC?', PS)],
    right=[P(39 + i, f'AD{i}', O) for i in range(8)] +
          [P(48, 'AD8 / GND ?', PS), P(49, 'GND / AD8 ?', PS)] +
          [P(50 + i, f'AD{9 + i}', O) for i in range(7)] +
          [None] + [P(31 + i, f'D{i}', B) for i in range(8)] +
          [None, P(29, 'ME1 / ME0 ?', O), P(30, 'ME0 / ME1 ?', O), P(58, 'R/~{W}', O),
           None, P(19, 'DISP', PS), P(17, 'HIN', PS), P(18, 'HA', PS), P(13, 'VA', PS), P(14, 'VB', PS),
           P(11, 'VM', PS), P(12, 'VDIS', PS)] + [P(27 - i, f'H{i}', PS) for i in range(8)],
    top=[P(9, 'VCC', W)],
    bottom=[P(47, 'GND', W)],
    width=25.4, value='LH5801', footprint='',
    descr='Sharp LH5801 CMOS 8-bit CPU (PC-1500)')

# --- LH5810 -----------------------------------------------------------------
# LH5810 specification 3-3-3 (pin description).
box('LH5810',
    left=[P(52 + i, f'D{i}', B) for i in range(8)] + [None] +
         [P(29, 'RS0', I), P(30, 'RS1', I), P(31, 'RS2', I), P(32, 'RS3', I), None,
          P(26, 'CS0', I), P(27, 'CS1', I), P(28, 'CS2', I), None,
          P(33, 'R/~{W}', I), P(34, 'ME0', I), P(35, 'ME1', I), P(36, 'W0', I), P(37, 'W1', I), None,
          P(46, 'φOS', I), P(44, 'RESET', I), P(45, 'IRQ', I), P(17, 'PΦ', I), None,
          P(40, 'DME0', O), P(41, 'DME1', O), P(42, 'WAIT', O), P(43, 'INT', O), None,
          P(47, 'CL1', I), P(48, 'SD1', I), P(49, 'LC', PS), P(50, 'CL0', B), P(51, 'SD0', B)],
    right=[P(60, 'PA0', B)] + [P(i, f'PA{i}', B) for i in range(1, 8)] + [None] +
          [P(9 + i, f'PB{i}', B) for i in range(8)] + [None] +
          [P(18 + i, f'PC{i}', O) for i in range(8)],
    top=[P(39, 'VCC', W)],
    bottom=[P(8, 'GND', W), P(38, 'GND', W)],
    width=25.4, value='LH5810', footprint='',
    descr='Sharp LH5810/LH5811 I/O port controller, 60 pins (PC-1500)')

# --- Standard logic (pin numbers checked against the KiCad 74xx library) ---
DIP14 = 'Package_DIP:DIP-14_W7.62mm'
DIP16 = 'Package_DIP:DIP-16_W7.62mm'
DIP20 = 'Package_DIP:DIP-20_W7.62mm'
box('74HC688', left=[P(2, 'P0', I), P(4, 'P1', I), P(6, 'P2', I), P(8, 'P3', I), P(11, 'P4', I),
                     P(13, 'P5', I), P(15, 'P6', I), P(17, 'P7', I), None, P(1, '~{G}', I)],
    right=[P(3, 'R0', I), P(5, 'R1', I), P(7, 'R2', I), P(9, 'R3', I), P(12, 'R4', I),
           P(14, 'R5', I), P(16, 'R6', I), P(18, 'R7', I), None, P(19, '~{P=R}', O)],
    top=[P(20, 'VCC', W)], bottom=[P(10, 'GND', W)], width=15.24, footprint=DIP20)
box('74HC138', left=[P(1, 'A0', I), P(2, 'A1', I), P(3, 'A2', I), None, P(6, 'E2', I), P(4, '~{E0}', I), P(5, '~{E1}', I)],
    right=[P(15, '~{Y0}', O), P(14, '~{Y1}', O), P(13, '~{Y2}', O), P(12, '~{Y3}', O),
           P(11, '~{Y4}', O), P(10, '~{Y5}', O), P(9, '~{Y6}', O), P(7, '~{Y7}', O)],
    top=[P(16, 'VCC', W)], bottom=[P(8, 'GND', W)], width=12.7, footprint=DIP16)
box('74HC30', left=[P(n, f'I{i}', I) for i, n in enumerate((1, 2, 3, 4, 5, 6, 11, 12))],
    right=[P(8, 'Y', O), P(9, 'NC', NCT), P(10, 'NC', NCT), P(13, 'NC', NCT)],
    top=[P(14, 'VCC', W)], bottom=[P(7, 'GND', W)], width=10.16, footprint=DIP14)
box('74HC10', left=[P(1, '1A', I), P(2, '1B', I), P(13, '1C', I), None, P(3, '2A', I), P(4, '2B', I), P(5, '2C', I),
                    None, P(9, '3A', I), P(10, '3B', I), P(11, '3C', I)],
    right=[P(12, '1Y', O), None, None, None, P(6, '2Y', O), None, None, None, P(8, '3Y', O)],
    top=[P(14, 'VCC', W)], bottom=[P(7, 'GND', W)], width=10.16, footprint=DIP14)
box('74HC32', left=[P(1, '1A', I), P(2, '1B', I), None, P(4, '2A', I), P(5, '2B', I), None,
                    P(9, '3A', I), P(10, '3B', I), None, P(12, '4A', I), P(13, '4B', I)],
    right=[P(3, '1Y', O), None, None, P(6, '2Y', O), None, None, P(8, '3Y', O), None, None, P(11, '4Y', O)],
    top=[P(14, 'VCC', W)], bottom=[P(7, 'GND', W)], width=10.16, footprint=DIP14)
box('74HCT14', left=[P(1, '1A', I), P(3, '2A', I), P(5, '3A', I), P(9, '4A', I), P(11, '5A', I), P(13, '6A', I)],
    right=[P(2, '1Y', O), P(4, '2Y', O), P(6, '3Y', O), P(8, '4Y', O), P(10, '5Y', O), P(12, '6Y', O)],
    top=[P(14, 'VCC', W)], bottom=[P(7, 'GND', W)], width=10.16, footprint=DIP14)
box('74HC74', left=[P(2, '1D', I), P(3, '1C', I), P(4, '~{1S}', I), P(1, '~{1R}', I), None,
                    P(12, '2D', I), P(11, '2C', I), P(10, '~{2S}', I), P(13, '~{2R}', I)],
    right=[P(5, '1Q', O), P(6, '~{1Q}', O), None, None, None, P(9, '2Q', O), P(8, '~{2Q}', O)],
    top=[P(14, 'VCC', W)], bottom=[P(7, 'GND', W)], width=10.16, footprint=DIP14)
box('74LVC125', left=[P(2, '1A', I), P(1, '~{1OE}', I), P(5, '2A', I), P(4, '~{2OE}', I),
                      P(9, '3A', I), P(10, '~{3OE}', I), P(12, '4A', I), P(13, '~{4OE}', I)],
    right=[P(3, '1Y', T), None, P(6, '2Y', T), None, P(8, '3Y', T), None, P(11, '4Y', T)],
    top=[P(14, 'VCC', W)], bottom=[P(7, 'GND', W)], width=10.16,
    footprint='Package_SO:SOIC-14_3.9x8.7mm_P1.27mm')
box('74AHCT1G125', left=[P(2, 'A', I), P(1, '~{OE}', I)], right=[P(4, 'Y', T)],
    top=[P(5, 'VCC', W)], bottom=[P(3, 'GND', W)], width=7.62,
    footprint='Package_TO_SOT_SMD:SOT-23-5')

# --- Memories -----------------------------------------------------------------
box('AS6C1008', left=[P(12, 'A0', I), P(11, 'A1', I), P(10, 'A2', I), P(9, 'A3', I), P(8, 'A4', I),
                      P(7, 'A5', I), P(6, 'A6', I), P(5, 'A7', I), P(27, 'A8', I), P(26, 'A9', I),
                      P(23, 'A10', I), P(25, 'A11', I), P(4, 'A12', I), P(28, 'A13', I), P(3, 'A14', I),
                      P(31, 'A15', I), P(2, 'A16', I)],
    right=[P(13, 'D0', T), P(14, 'D1', T), P(15, 'D2', T), P(17, 'D3', T), P(18, 'D4', T),
           P(19, 'D5', T), P(20, 'D6', T), P(21, 'D7', T), None,
           P(22, '~{CE1}', I), P(30, 'CE2', I), P(24, '~{OE}', I), P(29, '~{WE}', I), None,
           P(1, 'NC', NCT)],
    top=[P(32, 'VCC', W)], bottom=[P(16, 'GND', W)], width=15.24, value='AS6C1008-55',
    footprint='Package_DIP:DIP-32_W15.24mm', descr='128K x 8 CMOS SRAM (pinout of the 628128)')
box('AT28C64B', left=[P(10, 'A0', I), P(9, 'A1', I), P(8, 'A2', I), P(7, 'A3', I), P(6, 'A4', I),
                      P(5, 'A5', I), P(4, 'A6', I), P(3, 'A7', I), P(25, 'A8', I), P(24, 'A9', I),
                      P(21, 'A10', I), P(23, 'A11', I), P(2, 'A12', I)],
    right=[P(11, 'D0', T), P(12, 'D1', T), P(13, 'D2', T), P(15, 'D3', T), P(16, 'D4', T),
           P(17, 'D5', T), P(18, 'D6', T), P(19, 'D7', T), None,
           P(20, '~{CE}', I), P(22, '~{OE}', I), P(27, '~{WE}', I), None, P(1, 'NC', NCT), P(26, 'NC', NCT)],
    top=[P(28, 'VCC', W)], bottom=[P(14, 'GND', W)], width=15.24, value='AT28C64B',
    footprint='Package_DIP:DIP-28_W15.24mm', descr='8K x 8 EEPROM (pinout of the 27C64, pin 27 = /WE)')

# --- Power ----------------------------------------------------------------------
box('TPS63000', left=[P(5, 'VIN', W), None, P(8, 'VINA', W), None, P(6, 'EN', I), None, P(7, 'PS/SYNC', I)],
    right=[P(1, 'VOUT', 'power_out'), None, None, None, P(10, 'FB', I)],
    top=[P(4, 'L1', PS), None, None, P(2, 'L2', PS)],
    bottom=[P(9, 'GND', W), None, P(3, 'PGND', W), None, P(11, 'PAD', PS)], width=22.86,
    footprint='Package_SON:Texas_S-PVSON-N10_ThermalVias', descr='Buck-boost converter 1.8-5.5 V in')
box('MCP1700-3302E', left=[P(3, 'VI', W)], right=[P(2, 'VO', 'power_out')], bottom=[P(1, 'GND', W)],
    width=10.16, footprint='Package_TO_SOT_SMD:SOT-23', descr='LDO 3.3 V 250 mA, Iq 1.6 uA')
box('DMG2305UX', left=[P(3, 'D', PS)], right=[P(2, 'S', PS)], bottom=[P(1, 'G', PS)], width=7.62, ref='Q',
    footprint='Package_TO_SOT_SMD:SOT-23', descr='P-MOSFET, reverse battery protection')
box('Micro_SD_Card_Det', left=[P(5, 'CLK', I), P(3, 'CMD', I), P(2, 'DAT3/CD', B), P(7, 'DAT0', B),
                               P(8, 'DAT1', B), P(1, 'DAT2', B), None, P(9, 'DET', PS)],
    right=[None], top=[P(4, 'VDD', W)], bottom=[P(6, 'VSS', W), P(10, 'SHIELD', PS)], width=15.24, ref='J',
    footprint='Connector_Card:microSD_HC_Hirose_DM3AT-SF-PEJM5', descr='microSD socket with card detect')
box('R_Network08', left=[P(i + 2, f'R{i + 1}', PS) for i in range(8)], bottom=[P(1, 'COM', PS)], width=7.62,
    ref='RN', footprint='Resistor_THT:R_Array_SIP9')

# ---------------------------------------------------------------------------
# Sheets
# ---------------------------------------------------------------------------


class Sheet:
    def __init__(self, fname, title, page):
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
               f'(company "CP/M-5801") (comment 1 "Generated by machine/tools/gen_schematic.py, do not edit by hand") '
               f'(comment 2 "Pins whose name ends with ? are not verified: see machine/doc/cpu-interface.md"))\n'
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
# Sheet 2: CPU
# ---------------------------------------------------------------------------
cpu = Sheet('cpu.kicad_sch', 'CPU LH5801, horloge, reset', '2')
AD = [f'AD{i}' for i in range(16)]
D = [f'D{i}' for i in range(8)]
c = {'1': 'RESET', '15': 'NMI', '16': 'MI', '65': 'WAIT',
     '3': 'CPU_BRQ', '4': 'CPU_BFI', '6': 'CPU_BFO', '5': 'CPU_VGG', '10': 'CPU_P10',
     '63': 'XL0', '64': 'XL1', '62': 'PHI_OS', '59': '~',
     '7': '~', '8': '~', '28': '~', '61': '~', '60': '~',
     '2': '~', '57': '~', '29': 'CPU_P29', '30': 'CPU_P30', '58': 'R_~{W}',
     '19': '~', '17': '~', '18': '~', '13': '~', '14': '~', '11': '~', '12': '~',
     '9': 'PWR:VCC', '47': 'PWR:GND', '48': 'CPU_P48', '49': 'CPU_P49'}
for i, n in enumerate((73, 72, 71, 70, 69, 68, 67, 66)):
    c[str(n)] = f'IN{i}'
for n in range(74, 81):
    c[str(n)] = '~'
for i in range(8):
    c[str(39 + i)] = AD[i]
    c[str(31 + i)] = D[i]
for i in range(7):
    c[str(50 + i)] = AD[9 + i]
for n in range(20, 28):
    c[str(n)] = '~'
cpu.place('LH5801', 'U1', 279.4, 139.7, c)

# Clock: 2.4576 MHz crystal, CPU clock 1.2288 MHz (= 128 x 9600 Bd).
cpu.h2('Crystal', 'Y1', 40.64, 50.8, 'XL0', 'XL1', value='2.4576MHz')
cpu.v2('C', 'C1', 30.48, 63.5, 'XL0', 'PWR:GND', value='22pF')
cpu.v2('C', 'C2', 50.8, 63.5, 'XL1', 'PWR:GND', value='22pF')
cpu.text('Horloge : quartz 2,4576 MHz entre XL0/XL1.\nCPU = 1,2288 MHz = 128 x 9600 Bd (UART logicielle exacte).\n'
         'Le PC-1500 utilise 2,6 MHz (1,3 MHz).', 25.4, 22.86)

# Reset: RC + button, Schmitt trigger in U11 (sheet E/S) makes RESET and /RESET.
cpu.v2('R', 'R1', 30.48, 99.06, 'PWR:VCC', 'RST_RC', value='100k')
cpu.v2('C', 'C3', 30.48, 114.3, 'RST_RC', 'PWR:GND', value='1uF')
cpu.h2('SW_Reset', 'SW2', 45.72, 106.68, 'RST_RC', 'PWR:GND', value='RESET')
cpu.text('Reset : RC 100k/1uF (~70 ms) + bouton.\nU11 (74HCT14, feuille E/S) donne RESET (haut)\net /RESET (bas).', 25.4, 78.74)

# RESET is active high on the LH5801 (manual, 2-2-4) and on the LH5810
# (specification 3-4-4): both pins take the RESET net, no jumper.

# ME0/ME1: Chapter 2 of the LH5801 manual gives 29 = ME1, 30 = ME0; the
# terminal list of the PC-1500 TRM (OCR) gives the reverse. JP3/JP4 route
# the pins. Default A-C = Chapter 2.
cpu.place('SolderJumper_3', 'JP3', 129.54, 50.8, {'1': 'CPU_P30', '2': 'ME0', '3': 'CPU_P29'})
cpu.place('SolderJumper_3', 'JP4', 129.54, 68.58, {'1': 'CPU_P29', '2': 'ME1', '3': 'CPU_P30'})
cpu.text('JP3/JP4 : ME0/ME1. Defaut A-C : 29 = ME1, 30 = ME0\n(chapitre 2 du manuel LH5801). B-C si la mesure\ndonne l\'inverse (table TRM 4-3-3).', 147.32, 50.8)

# AD8: pin 48 (Chapter 2) or pin 49 (TRM 4-3-3); the other pin is GND.
cpu.place('SolderJumper_3', 'JP15', 129.54, 93.98, {'1': 'AD8', '2': 'CPU_P48', '3': 'PWR:GND'})
cpu.place('SolderJumper_3', 'JP16', 129.54, 111.76, {'1': 'AD8', '2': 'CPU_P49', '3': 'PWR:GND'})
cpu.text('JP15/JP16 : AD8 est sur la broche 48 ou 49, l\'autre est GND.\nDefaut TRM 4-3-3 : 48 = GND (JP15 B-C), 49 = AD8 (JP16 A-C).\n'
         'Chapitre 2 : 48 = AD8 (JP15 A-C), 49 = GND (JP16 B-C).\nUn seul des deux ponts doit relier AD8.', 147.32, 93.98)

# VGG (pins 5 and 10): ground in Chapter 2. To VCC or GND by JP5 and JP17.
cpu.place('SolderJumper_3', 'JP5', 129.54, 132.08, {'1': 'PWR:VCC', '2': 'CPU_VGG', '3': 'PWR:GND'})
cpu.place('SolderJumper_3', 'JP17', 129.54, 149.86, {'1': 'PWR:VCC', '2': 'CPU_P10', '3': 'PWR:GND'})
cpu.text('JP5/JP17 : VGG (broches 5 et 10). Defaut B-C = GND\n(chapitre 2 : "VGG, masse 0 V"). Le TRM les donne comme\nalimentation de l\'ecran : verifier avant de souder.', 147.32, 132.08)

# BRQ, BFI, BFO (pins 3, 4, 6): pulled low; none is used.
for k, (pin, nm, xx) in enumerate((('3', 'CPU_BRQ', 30.48), ('4', 'CPU_BFI', 55.88), ('6', 'CPU_BFO', 81.28))):
    cpu.v2('R', f'R{2 + k}', xx, 172.72, nm, 'PWR:GND', value='10k')
cpu.text('Broches 3 (BRQ), 4 (BFI), 6 (BFO) : tirage bas 10k, non utilisees.\n'
         'Le tirage bas est sans danger pour une sortie, quel que soit l\'ordre des broches.', 25.4, 147.32)

# MI: the LH5810 INT output idles low.
cpu.v2('R', 'R5', 106.68, 172.72, 'MI', 'PWR:GND', value='10k')
cpu.text('R5 : MI tire bas (sortie INT du LH5810 au repos = bas).', 96.52, 160.02)

# NMI unused: pull-down. IN0-IN7: pull-downs and an expansion header.
cpu.v2('R', 'R8', 30.48, 205.74, 'NMI', 'PWR:GND', value='10k')
cpu.place('R_Network08', 'RN1', 55.88, 220.98, {str(i + 2): f'IN{i}' for i in range(8)} | {'1': 'PWR:GND'}, value='8x10k')
cpu.place('Conn_01x10', 'J1', 88.9, 220.98, {str(i + 1): f'IN{i}' for i in range(8)} | {'9': 'PWR:VCC', '10': 'PWR:GND'},
          value='IN0-IN7')
cpu.text('NMI inutilise (tirage bas). Port IN0-IN7 du LH5801 :\ntirage bas + connecteur d\'extension J1.', 25.4, 193.04)

cpu.decoupling(['C4', 'C5'], 340.36, 50.8)
cpu.v2('C', 'C6', 355.6, 50.8, 'PWR:VCC', 'PWR:GND', value='10uF')
cpu.text('Broches LCD (H0-H7, VA, VB, VM, VDIS, DISP, HIN, HA), OPF, BAK, OD, PU, PV, phiP : non utilisees.\n'
         'Les noms suivis de ? sont a verifier : machine/doc/cpu-interface.md.', 25.4, 254.0)

# ---------------------------------------------------------------------------
# Sheet 3: memory and decoding
# ---------------------------------------------------------------------------
mem = Sheet('mem.kicad_sch', 'Memoire et decodage', '3')
c = {str(n): AD[i] for i, n in enumerate((12, 11, 10, 9, 8, 7, 6, 5, 27, 26, 23, 25, 4, 28, 3, 31))}
c.update({'2': 'ME1', '22': '~{RAM_CE1}', '30': 'RAM_CE2', '24': '~{RD}', '29': 'R_~{W}', '1': '~',
          '32': 'PWR:VCC', '16': 'PWR:GND'})
c.update({str(n): D[i] for i, n in enumerate((13, 14, 15, 17, 18, 19, 20, 21))})
mem.place('AS6C1008', 'U3', 60.96, 88.9, c)
mem.text('U3 : 128 Ko SRAM. A16 = ME1 : 0-64K = ME0 (CP/M), 64-128K = ME1.\n'
         'Remplace les HM6116 (2 Ko) du PC-1500. /WE = R/W, la validation\n'
         'temporelle vient de CE2 (DME0+DME1 du LH5810, ou ME0+ME1 via JP9).', 25.4, 22.86)

c = {str(n): AD[i] for i, n in enumerate((10, 9, 8, 7, 6, 5, 4, 3, 25, 24, 21))}
c.update({'23': 'PWR:GND', '2': 'PWR:GND', '20': '~{ROM_CS}', '22': '~{ROM_CS}', '27': 'PWR:VCC',
          '1': '~', '26': '~', '28': 'PWR:VCC', '14': 'PWR:GND'})
c.update({str(n): D[i] for i, n in enumerate((11, 12, 13, 15, 16, 17, 18, 19))})
mem.place('AT28C64B', 'U4', 60.96, 200.66, c)
mem.text('U4 : ROM de boot 2 Ko (F800H-FFFFH en ME0, lecture seule).\nA11/A12 a GND. EEPROM programmee hors carte.', 25.4, 160.02)

# Page decoder: 74HC688 compares AD15-AD8 with F0H.
c = {'2': 'AD8', '4': 'AD9', '6': 'AD10', '8': 'AD11', '11': 'AD12', '13': 'AD13', '15': 'AD14', '17': 'AD15',
     '3': 'PWR:GND', '5': 'PWR:GND', '7': 'PWR:GND', '9': 'PWR:GND',
     '12': 'PWR:VCC', '14': 'PWR:VCC', '16': 'PWR:VCC', '18': 'PWR:VCC',
     '1': 'PWR:GND', '19': '~{PAGE_F0}', '20': 'PWR:VCC', '10': 'PWR:GND'}
mem.place('74HC688', 'U5', 172.72, 55.88, c)
c = {'1': 'AD4', '2': 'AD5', '3': 'AD6', '6': 'ME1', '4': '~{PAGE_F0}', '5': 'AD7',
     '15': '~{IO_PIO}', '14': '~{IO_ROMOFF}', '13': '~', '12': '~', '11': '~', '10': '~', '9': '~', '7': '~',
     '16': 'PWR:VCC', '8': 'PWR:GND'}
mem.place('74HC138', 'U6', 172.72, 116.84, c)
mem.text('Decodage E/S (ME1 uniquement) :\nU5 : AD15-AD8 = F0H -> /PAGE_F0\nU6 : ME1 & /PAGE_F0 & AD7=0 :\n'
         '  /Y0 = F000H-F00FH : LH5810 (registres 4-F)\n  /Y1 = F010H-F01FH : ROM_OFF (ecriture)', 142.24, 22.86)

c = {'1': 'AD15', '2': 'AD14', '3': 'AD13', '4': 'AD12', '5': 'AD11', '6': 'ME0', '11': 'ROMEN', '12': 'R_~{W}',
     '8': '~{ROM_CS}', '9': '~', '10': '~', '13': '~', '14': 'PWR:VCC', '7': 'PWR:GND'}
mem.place('74HC30', 'U7', 172.72, 172.72, c)
mem.text('U7 : /ROM_CS = ME0 & AD15-11=1 & ROMEN & lecture\n(F800H-FFFFH, comme l\'emulateur : les ecritures vont en RAM)', 142.24, 152.4)

c = {'1': '~{IO_PIO}', '2': '~{IO_ROMOFF}', '13': '~{ROM_CS}', '12': '~{RAM_CE1}',
     '3': 'R_~{W}', '4': 'R_~{W}', '5': 'R_~{W}', '6': '~{RD}',
     '9': '~{IO_PIO}', '10': '~{IO_PIO}', '11': '~{IO_PIO}', '8': '~',
     '14': 'PWR:VCC', '7': 'PWR:GND'}
mem.place('74HC10', 'U8', 172.72, 226.06, c)
mem.text('U8 : /RAM_CE1 = NAND(/IO_PIO, /IO_ROMOFF, /ROM_CS)\n/RD = NOT R/W (3e porte inutilisee)', 142.24, 203.2)

c = {'1': 'DME0', '2': 'DME1', '3': 'DME_ANY', '4': 'ME0', '5': 'ME1', '6': 'ME_ANY',
     '9': '~{IO_ROMOFF}', '10': 'R_~{W}', '8': 'ROMOFF_CLK', '12': 'PWR:GND', '13': 'PWR:GND', '11': '~',
     '14': 'PWR:VCC', '7': 'PWR:GND'}
mem.place('74HC32', 'U9', 279.4, 76.2, c)
mem.place('SolderJumper_3', 'JP9', 312.42, 116.84, {'1': 'DME_ANY', '2': 'RAM_CE2', '3': 'ME_ANY'})
mem.text('JP9 : CE2 de la SRAM. A-C = DME0+DME1 (signaux temporises\ndu LH5810, defaut) ; B-C = ME0+ME1 du CPU.', 254.0, 22.86)

c = {'2': 'PWR:GND', '3': 'ROMOFF_CLK', '4': '~{RESET}', '1': 'PWR:VCC', '5': 'ROMEN', '6': '~',
     '12': 'PWR:VCC', '11': 'PWR:VCC', '10': 'PWR:VCC', '13': 'PWR:VCC', '9': '~', '8': '~',
     '14': 'PWR:VCC', '7': 'PWR:GND'}
mem.place('74HC74', 'U10', 279.4, 172.72, c)
mem.text('U10 : bascule ROM_OFF. /RESET force ROMEN = 1.\nToute ecriture en ME1 F010H-F01FH (ROM_OFF = F01FH)\n'
         'charge D = 0 : la ROM disparait, F800H-FFFFH = RAM.', 254.0, 139.7)

mem.decoupling(['C10', 'C11', 'C12', 'C13', 'C14', 'C15', 'C16', 'C17'], 25.4 + 228.6, 241.3)

# ---------------------------------------------------------------------------
# Sheet 4: I/O (LH5810, serial, printer)
# ---------------------------------------------------------------------------
io = Sheet('io.kicad_sch', 'E-S : LH5810, console, imprimante', '4')
c = {str(52 + i): D[i] for i in range(8)}
c.update({'29': 'AD0', '30': 'AD1', '31': 'AD2', '32': 'AD3',
          '26': 'AD12', '27': 'AD13', '28': '~{IO_PIO}',
          '33': 'R_~{W}', '34': 'ME0', '35': 'ME1', '36': 'PWR:GND', '37': 'PWR:GND',
          '46': 'PHI_OS', '44': 'RESET', '45': 'IRQ', '17': 'PWR:GND',
          '40': 'DME0', '41': 'DME1', '42': 'WAIT', '43': 'MI',
          '47': 'PIO_CL1', '48': 'PIO_SD1', '49': '~', '50': 'PIO_CL0', '51': 'CON_TX',
          '39': 'PWR:VCC', '8': 'PWR:GND', '38': 'PWR:GND'})
pa = ['LPT_D0', 'LPT_D1', 'LPT_D2', 'LPT_D3', 'LPT_D4', 'LPT_D5', 'LPT_D6', 'LPT_D7']
c['60'] = pa[0]
for i in range(1, 8):
    c[str(i)] = pa[i]
pb = ['SD_MISO5', 'SD_DET', 'LPT_BUSY', 'AUX_RX', 'PB4', 'PB5', 'PB6', 'CON_RX']
pc = ['PC0', 'SD_SCK5', 'SD_MOSI5', '~{SD_CS5}', '~{LPT_STB}', 'AUX_TX', 'LED_DISK', '~{CON_RTS}']
for i in range(8):
    c[str(9 + i)] = pb[i]
    c[str(18 + i)] = pc[i]
io.place('LH5810', 'U2', 152.4, 139.7, c)
io.text('U2 LH5810 en ME1 F000H-F00FH (registres F004H-F00FH, comme le PC-1500).\n'
        'PA0-7 : donnees imprimante. PB0 MISO SD, PB1 detection carte, PB2 BUSY,\n'
        'PB3 RX auxiliaire, PB7 RX console (front montant -> IF -> INT -> MI).\n'
        'SD0 : TX console (serie materielle 8N2, F = phi/128 = 9600 Bd).\n'
        'PC1-3 SCK/MOSI//CS SD, PC4 /STROBE, PC5 TX aux, PC6 LED, PC7 /RTS, PC0 libre (J5).',
        25.4, 22.86)

# Chip select, as on the PC-1500: CS0 = AD12, CS1 = AD13, CS2 = /IO_PIO
# (the chip is selected for CS2:CS1:CS0 = 0:1:1, specification 3-4-1).
io.text('Selection : CS0 = AD12, CS1 = AD13, CS2 = /IO_PIO (decodeur U6, feuille memoire).\n'
        'Selectionne pour CS2:CS1:CS0 = 0:1:1 (specification LH5810 3-4-1).\n'
        'RESET actif haut (specification 3-4-4). PΦ (broche 17) a GND comme sur le PC-1500.\n'
        'W0, W1 a GND : pas d\'attente pour la RAM.', 25.4, 160.02)

io.v2('R', 'R10', 30.48, 205.74, 'IRQ', 'PWR:GND', value='10k')
io.v2('R', 'R11', 40.64, 205.74, 'PIO_CL1', 'PWR:GND', value='100k')
io.v2('R', 'R12', 50.8, 205.74, 'PWR:VCC', 'PIO_SD1', value='100k')
io.place('Conn_01x08', 'J5', 81.28, 213.36,
         {'1': 'PB4', '2': 'PB5', '3': 'PB6', '4': 'IRQ', '5': 'PC0', '6': 'PIO_CL0', '7': 'PWR:VCC', '8': 'PWR:GND'},
         value='EXT LH5810')

# Inputs: Schmitt inverters. RX idle high -> inverted, so the start bit is a
# rising edge on PB7, which sets the PB7 flag of IF and requests INT (MI).
c = {'1': 'RST_RC', '2': 'RESET', '3': 'RESET', '4': '~{RESET}',
     '5': 'CON_RX_IN', '6': 'CON_RX', '9': 'AUX_RX_IN', '8': 'AUX_RX',
     '11': 'PWR:GND', '10': '~', '13': 'PWR:GND', '12': '~', '14': 'PWR:VCC', '7': 'PWR:GND'}
io.place('74HCT14', 'U11', 264.16, 55.88, c)
io.text('U11 74HCT14 : seuils TTL, accepte un adaptateur 3,3 V ou 5 V.\nRX inverse : le bit de start donne un front\nmontant sur PB7.', 248.92, 22.86)

io.place('R_Network08', 'RN2', 299.72, 106.68,
         {'2': 'SD_DET', '3': 'LPT_BUSY', '4': 'PB4', '5': 'PB5', '6': 'PB6', '7': 'CON_RX_IN',
          '8': 'AUX_RX_IN', '9': '~', '1': 'PWR:VCC'}, value='8x47k')

# Console: FTDI-style 6-pin header (GND, CTS, VCC, TXD, RXD, RTS of the cable).
io.place('Conn_01x06', 'J2', 365.76, 55.88,
         {'1': 'PWR:GND', '2': '~{CON_RTS}', '3': '~', '4': 'CON_RX_IN', '5': 'CON_TX', '6': '~'},
         value='CONSOLE (FTDI)')
io.text('J2 console : cable USB-serie TTL type FTDI\n(1 GND, 2 CTS, 3 VCC non relie, 4 TXD, 5 RXD, 6 RTS).\n'
        '9600 Bd 8N1. Le cable n\'alimente pas la carte.', 330.2, 22.86)
io.place('Conn_01x03', 'J3', 365.76, 99.06, {'1': 'PWR:GND', '2': 'AUX_RX_IN', '3': 'AUX_TX'},
         value='AUX (RDR/PUN)')
io.place('Conn_01x12', 'J4', 365.76, 154.94,
         {str(i + 1): pa[i] for i in range(8)} | {'9': '~{LPT_STB}', '10': 'LPT_BUSY', '11': 'PWR:GND', '12': 'PWR:GND'},
         value='IMPRIMANTE')
io.text('J4 : imprimante parallele\n(D0-D7, /STROBE, BUSY).', 342.9, 185.42)

io.v2('R', 'R13', 330.2, 220.98, 'LED_DISK', 'LED_A', value='1k')
io.v2('LED', 'D1', 330.2, 236.22, 'LED_A', 'PWR:GND', value='DISK')
io.decoupling(['C20', 'C21'], 254.0, 241.3)

# ---------------------------------------------------------------------------
# Sheet 5: SD card (mass storage)
# ---------------------------------------------------------------------------
sd = Sheet('sd.kicad_sch', 'Stockage : carte microSD (SPI)', '5')
sd.place('MCP1700-3302E', 'U14', 76.2, 50.8, {'3': 'PWR:VCC', '2': 'PWR:+3V3', '1': 'PWR:GND'})
sd.v2('C', 'C30', 55.88, 63.5, 'PWR:VCC', 'PWR:GND', value='1uF')
sd.v2('C', 'C31', 96.52, 63.5, 'PWR:+3V3', 'PWR:GND', value='10uF')
sd.text('U14 : 3,3 V pour la carte (Iq 1,6 uA, 250 mA).', 50.8, 27.94)

c = {'2': 'SD_SCK5', '1': 'PWR:GND', '5': 'SD_MOSI5', '4': 'PWR:GND', '9': '~{SD_CS5}', '10': 'PWR:GND',
     '12': 'PWR:GND', '13': 'PWR:+3V3', '3': 'SD_SCK', '6': 'SD_MOSI', '8': '~{SD_CS}', '11': '~',
     '14': 'PWR:+3V3', '7': 'PWR:GND'}
sd.place('74LVC125', 'U12', 101.6, 119.38, c)
sd.text('U12 74LVC125 alimente en 3,3 V, entrees tolerantes 5 V :\nabaisse SCK, MOSI, /CS vers la carte.', 76.2, 93.98)
sd.place('74AHCT1G125', 'U13', 101.6, 175.26, {'2': 'SD_MISO', '1': 'PWR:GND', '4': 'SD_MISO5',
                                               '5': 'PWR:VCC', '3': 'PWR:GND'})
sd.text('U13 74AHCT1G125 (seuils TTL) : remonte MISO 3,3 V -> 5 V pour PB0.', 76.2, 157.48)

sd.place('Micro_SD_Card_Det', 'J6', 254.0, 116.84,
         {'5': 'SD_SCK', '3': 'SD_MOSI', '2': '~{SD_CS}', '7': 'SD_MISO', '8': 'SD_DAT1', '1': 'SD_DAT2',
          '9': 'SD_DET', '4': 'PWR:+3V3', '6': 'PWR:GND', '10': 'PWR:GND'})
for k, net in enumerate(('~{SD_CS}', 'SD_MISO', 'SD_DAT1', 'SD_DAT2')):
    sd.v2('R', f'R{30 + k}', 180.34 + k * 10.16, 76.2, 'PWR:+3V3', net, value='47k')
sd.decoupling(['C32'], 279.4, 76.2, net='PWR:+3V3')
sd.decoupling(['C33'], 289.56, 76.2, net='PWR:+3V3', value='10uF')
sd.decoupling(['C34', 'C35'], 101.6, 215.9)
sd.text('Carte microSD en mode SPI, pilotee bit a bit par le LH5810 (PC1-PC3, PB0).\n'
        'DET : contact de detection vers la masse (selon le support) -> PB1 (tirage RN2).\n'
        'Images disque : A: B: D: (IBM 3740, 77x26x128) et C: (8 Mo) a des LBA fixes, voir README.', 172.72, 165.1)

# ---------------------------------------------------------------------------
# Sheet 6: power
# ---------------------------------------------------------------------------
alim = Sheet('alim.kicad_sch', 'Alimentation sur piles', '6')
alim.v2('Battery_3xAA', 'BT1', 38.1, 76.2, 'BAT_P', 'PWR:GND', value='3xAA 3,0-4,8V')
alim.h2('SW_Power', 'SW1', 63.5, 63.5, 'BAT_P', 'BAT_SW', value='MARCHE')
alim.place('DMG2305UX', 'Q1', 93.98, 63.5, {'3': 'BAT_SW', '2': 'PWR:VBAT', '1': 'PWR:GND'})
alim.text('Piles 3 x AA (alcalines 4,8-3,0 V ou NiMH 4,2-3,0 V).\nQ1 : protection contre l\'inversion des piles (P-MOSFET).', 25.4, 27.94)
alim.power('VBAT', 119.38, 55.88, 'T')
alim.power('PWR_FLAG', 119.38, 55.88, 'T')
alim.power('PWR_FLAG', 182.88, 76.2, 'T')
alim.label('VINA', 182.88, 76.2, 'B')

c = {'5': 'PWR:VBAT', '8': 'VINA', '6': 'PWR:VBAT', '7': 'PWR:GND', '1': 'PWR:VCC', '10': 'FB',
     '4': 'SW_L1', '2': 'SW_L2', '9': 'PWR:GND', '3': 'PWR:GND', '11': 'PWR:GND'}
alim.place('TPS63000', 'U15', 205.74, 106.68, c)
alim.v2('R', 'R41', 167.64, 83.82, 'PWR:VBAT', 'VINA', value='100R')
alim.v2('C', 'C42', 167.64, 104.14, 'VINA', 'PWR:GND', value='100nF')
alim.v2('C', 'C40', 152.4, 104.14, 'PWR:VBAT', 'PWR:GND', value='10uF')
alim.v2('L', 'L1', 236.22, 63.5, 'SW_L1', 'SW_L2', value='2.2uH')
alim.v2('R', 'R42', 254.0, 101.6, 'PWR:VCC', 'FB', value='845k 1%')
alim.v2('R', 'R43', 254.0, 121.92, 'FB', 'PWR:GND', value='100k 1%')
alim.v2('C', 'C41', 271.78, 104.14, 'PWR:VCC', 'PWR:GND', value='2x10uF')
alim.v2('C', 'C43', 284.48, 104.14, 'PWR:VCC', 'PWR:GND', value='100uF')
alim.text('U15 TPS63000 buck-boost : VCC = 0,5 V x (1 + 845k/100k) = 4,73 V\n'
          'quelle que soit la tension des piles (3,0 a 4,8 V).\n'
          'PS/SYNC a GND : mode economie d\'energie a faible charge.\n'
          'VCC 4,73 V : dans la plage 4,0-5,0 V du LH5801/LH5810 et >= 4,5 V pour l\'AT28C64B.',
          152.4, 27.94)
alim.power('PWR_FLAG', 330.2, 88.9, 'T')
alim.power('GND', 330.2, 88.9, 'T')
alim.text('Consommation estimee (voir README) : ~15-25 mA en marche,\n'
          'pointes ~60 mA pendant les acces carte SD.\nAutonomie ~70 h avec 3 piles AA alcalines.', 152.4, 160.02)

SHEETS = [cpu, mem, io, sd, alim]
for i, s in enumerate(SHEETS):
    SHEET_POS[s.fname] = (30.48 + (i % 3) * 76.2, 50.8 + (i // 3) * 40.64)

root = Sheet(PROJECT + '.kicad_sch', 'CP/M-5801 : machine LH5801 sur piles', '1')
root.text('CP/M-5801 sur materiel reel\n\n'
          'LH5801 1,2288 MHz, LH5810, 128 Ko SRAM (64 Ko ME0 pour CP/M + 64 Ko ME1),\n'
          'ROM de boot 2 Ko retiree apres le demarrage, console serie TTL 9600 Bd,\n'
          'imprimante parallele, lecteur/perforateur serie, disques sur carte microSD,\n'
          'alimentation 3 x AA par convertisseur buck-boost 4,73 V.\n\n'
          'Description, carte memoire, broches a verifier : machine/doc/',
          30.48, 152.4, size=2)
os.makedirs(OUT, exist_ok=True)
for s in SHEETS:
    s.write()
root.write(root=True, sheets=SHEETS)

# Project file: minimal, KiCad fills in the rest on first save.
with open(os.path.join(OUT, PROJECT + '.kicad_pro'), 'w') as fh:
    fh.write('{\n  "meta": {\n    "filename": "%s.kicad_pro",\n    "version": 1\n  },\n'
             '  "schematic": {\n    "legacy_lib_dir": "",\n    "legacy_lib_list": []\n  },\n'
             '  "sheets": [\n%s\n  ]\n}\n' % (
                 PROJECT,
                 ',\n'.join('    ["%s", "%s"]' % (u, t) for u, t in
                            [(ROOT_UUID, 'Root')] + [(s.sym_uuid, s.title) for s in SHEETS])))

# Symbol library, for users who add parts by hand.
with open(os.path.join(OUT, PROJECT + '.kicad_sym'), 'w') as fh:
    body = '\n'.join(v['text'].replace(f'(symbol "{PROJECT}:', '(symbol "', 1) for k, v in sorted(SYMBOLS.items()))
    fh.write(f'(kicad_symbol_lib (version 20220914) (generator gen_schematic)\n{body}\n)\n')
with open(os.path.join(OUT, 'sym-lib-table'), 'w') as fh:
    fh.write(f'(sym_lib_table\n  (lib (name "{PROJECT}")(type "KiCad")(uri "${{KIPRJMOD}}/{PROJECT}.kicad_sym")(options "")(descr "CP/M-5801"))\n)\n')
print('written to', os.path.normpath(OUT))
