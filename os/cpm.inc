; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky
;
; Memory layout of CP/M-5801 (64 KB system).
;
;   0000H-00FFH  page zero
;   0100H-D7FFH  TPA
;   D800H-DFFFH  CCP           \  tracks 0 and 1 (52 sectors): reloaded
;   E000H-F1FFH  BDOS          /  at each warm boot
;   F200H-FEFFH  BIOS             track 2 (26 sectors): loaded at cold boot
;   FF00H-FFFFH  VMJ/VEJ table and interrupt vectors
;
; The three system tracks hold D800H-FEFFH exactly (78 x 128 bytes), so
; the disks reserve 3 tracks (DPB OFF = 3), one more than the IBM 3740
; format of 8080 CP/M.
;
; Byte order. Code addresses are high byte first, as the LH5801 reads
; them (JMP at 0000H and 0005H, the vectors). The CP/M data structures
; (DPH, DPB, FCB, directory) keep the 8080 order, low byte first, so that
; the disks stay compatible with cpmtools and other CP/M systems.

CCP             =       0xD800
BDOS            =       0xE000
BDOSE           =       BDOS+6          ; BDOS entry (0005H jumps here)
BIOS            =       0xF200
VECTORS         =       0xFF00

SYSTRK          =       3               ; tracks of the system
SPT             =       26              ; sectors per track
WBSECT          =       (BIOS-CCP)/128  ; sectors reloaded at warm boot

; Page zero
WBOOTV          =       0x0000          ; JMP BIOS+3
IOBYTE          =       0x0003
CDISK           =       0x0004          ; user (high nibble), drive (low)
BDOSV           =       0x0005          ; JMP BDOSE
TBUFF           =       0x0080          ; default DMA buffer
