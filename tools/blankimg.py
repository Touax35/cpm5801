#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""blankimg.py SIZE FILE: make a blank CP/M disk image of SIZE bytes.

Every byte is E5H (an empty directory), except the last one, which is 1AH.
The last byte is in a data block that nothing uses until the disk is full.
The cpmtools 2.23 of Homebrew on macOS refuses an image with no 0AH or 1AH
byte ("cannot open FILE (No such file or directory)"): one 1AH is enough."""
import sys

if len(sys.argv) != 3:
    sys.exit(__doc__)
data = bytearray(b"\xe5" * int(sys.argv[1]))
data[-1] = 0x1A
with open(sys.argv[2], "wb") as f:
    f.write(data)
