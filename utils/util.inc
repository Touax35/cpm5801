; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Common definitions for the CP/M-5801 utilities (.COM programs at
; 0100H). Include after cpm.inc.

FCB     =       0x005C          ; default file control block
FCB2    =       0x006C          ; second file name from the command
BUFF    =       0x0080          ; default buffer, command tail

; BDOS functions
C_READ  =       1
C_WRITE =       2
L_WRITE =       5
C_RAWIO =       6
C_WRITESTR =    9
C_READSTR =     10
C_STAT  =       11
S_BDOSVER =     12
DRV_ALLRESET =  13
DRV_SET =       14
F_OPEN  =       15
F_CLOSE =       16
F_SFIRST =      17
F_SNEXT =       18
F_DELETE =      19
F_READ  =       20
F_WRITE =       21
F_MAKE  =       22
F_RENAME =      23
DRV_LOGINVEC =  24
DRV_GET =       25
F_DMAOFF =      26
DRV_ALLOCVEC =  27
DRV_SETRO =     28
DRV_ROVEC =     29
F_ATTRIB =      30
DRV_DPB =       31
F_USERNUM =     32
F_READRAND =    33
F_WRITERAND =   34
F_SIZE  =       35
F_RANDREC =     36
DRV_RESET =     37
F_WRITEZF =     40

CR      =       0x0D
LF      =       0x0A
EOF     =       0x1A

; (ASxxxx macro names ignore case: no macro may be called LDX or LDY.)
; BDOS call: UL = function, Y = information. The BDOS keeps no register.
        .macro  bdos fn
        LDI     UL,#fn
        SJP     BDOSV
        .endm

        .macro  ld_y addr                ; Y = addr
        LDI     YH,#>(addr)
        LDI     YL,#<(addr)
        .endm

        .macro  ld_x addr                ; X = addr
        LDI     XH,#>(addr)
        LDI     XL,#<(addr)
        .endm
