#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
#
# A small electrical rules check on the netlist that KiCad exports
# (kicad-cli 7 has no "sch erc"; KiCad 8 and later have one).
#
#   kicad-cli sch export netlist --format kicadxml -o /tmp/net.xml machine/kicad/cpm5801.kicad_sch
#   python3 machine/tools/check_netlist.py /tmp/net.xml [NET ...]
#
# Errors: a net with one pin, an input with no driver, two outputs on one
# net, a power input with no power output or PWR_FLAG. With NET arguments,
# also prints the pins of these nets.

import sys
import xml.etree.ElementTree as ET

root = ET.parse(sys.argv[1]).getroot()
values = {c.get('ref'): c.find('value').text for c in root.iter('comp')}
nets = {n.get('name').lstrip('/'): [(x.get('ref'), x.get('pin'), x.get('pinfunction') or '', x.get('pintype'))
                                    for x in n.findall('node')] for n in root.find('nets')}
# Nets that carry a PWR_FLAG in alim.kicad_sch: the netlist leaves the
# flags out, so they are listed here.
FLAGGED = {'GND', 'VBAT', 'VINA'}
DRIVERS = ('output', 'bidirectional', 'tri_state', 'power_out', 'passive')
errors = 0
for name, nodes in sorted(nets.items()):
    types = [t for _, _, _, t in nodes]
    if name.startswith('unconnected-'):
        continue
    if len(nodes) < 2:
        print(f'one pin only: {name} {nodes}')
        errors += 1
    if any(t == 'input' for t in types) and not any(t in DRIVERS for t in types):
        print(f'input not driven: {name} {nodes}')
        errors += 1
    if sum(t == 'output' for t in types) > 1:
        print(f'two outputs: {name} {[n for n in nodes if n[3] == "output"]}')
        errors += 1
    if any(t == 'power_in' for t in types) and not any(t == 'power_out' for t in types) \
            and name not in FLAGGED:
        print(f'power input not driven: {name}')
        errors += 1
print(f'{len(values)} components, {len(nets)} nets, {errors} errors')
for name in sys.argv[2:]:
    print(name + ':', ', '.join(f'{r}.{p}{"(" + fn + ")" if fn else ""}' for r, p, fn, _ in nets.get(name, [])))
sys.exit(1 if errors else 0)
