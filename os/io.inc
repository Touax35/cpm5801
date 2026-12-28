; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; The I/O registers of CP/M-5801, in ME1 (use the # forms: STA #(CON_DATA)).
; Same values as host/cpm_io.h. Keep both files in step.

CON_STAT        =       0xF000  ; bit 0 key ready, bit 1 can send
CON_DATA        =       0xF001  ; read a key (waits) / print a character
LST_DATA        =       0xF002  ; printer
AUX_DATA        =       0xF003  ; reader (reader.txt) / punch (punch.txt)

DSK_DRIVE       =       0xF010  ; 0 = A: ... 15 = P:
DSK_TRACK       =       0xF011  ; 2 bytes, high byte first
DSK_SECTOR      =       0xF013  ; 2 bytes, physical sector from 1
DSK_DMA         =       0xF015  ; 2 bytes, buffer address in ME0
DSK_CMD         =       0xF017  ; 1 read, 2 write
DSK_STATUS      =       0xF018  ; 0 OK

; disk geometries (the controller takes them from the image size)
FD_TRACKS       =       77      ; 8" floppy, IBM 3740
FD_SECTORS      =       26
HD_TRACKS       =       512     ; 8 MB hard disk
HD_SECTORS      =       128

ROM_OFF         =       0xF01F  ; any write removes the boot ROM
EMU_EXIT        =       0xF0FF  ; any write stops the emulator

CON_RX_READY    =       0x01
CON_TX_READY    =       0x02
DSK_READ        =       1
DSK_WRITE       =       2
