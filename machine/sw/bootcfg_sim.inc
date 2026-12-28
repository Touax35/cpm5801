; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; The simulation boots the test payload (payload_sim.asm), which fits in one block: the RTL of the CPU is
; slow, and a block takes millions of clock periods.
LOADADR =       0xD800
ENTRY   =       0xD800
NBLK    =       1
