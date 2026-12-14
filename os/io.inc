; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky
;
; The I/O registers of CP/M-5801, in ME1 (use the # forms: STA #(CON_DATA)).
; Same values as host/cpm_io.h. Keep both files in step.

CON_STAT        EQU 0F000H      ; bit 0 key ready, bit 1 can send
CON_DATA        EQU 0F001H      ; read a key (waits) / print a character
LST_DATA        EQU 0F002H      ; printer
AUX_DATA        EQU 0F003H      ; reader / punch

DSK_DRIVE       EQU 0F010H      ; 0 = A: ... 15 = P:
DSK_TRACK       EQU 0F011H      ; 2 bytes, high byte first
DSK_SECTOR      EQU 0F013H      ; 2 bytes, physical sector from 1
DSK_DMA         EQU 0F015H      ; 2 bytes, buffer address in ME0
DSK_CMD         EQU 0F017H      ; 1 read, 2 write
DSK_STATUS      EQU 0F018H      ; 0 OK

ROM_OFF         EQU 0F01FH      ; any write removes the boot ROM
EMU_EXIT        EQU 0F0FFH      ; any write stops the emulator

CON_RX_READY    EQU 01H
CON_TX_READY    EQU 02H
DSK_READ        EQU 1
DSK_WRITE       EQU 2
