; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; CP/M-5801 boot ROM, mapped at F800H-FFFFH at reset.
;
; Loads the 3 system tracks of A: (78 sectors, in physical order, no
; skew) to CCP..FEFFH, then jumps to the cold boot entry of the BIOS,
; which removes the ROM. The writes to F800H-FEFFH go to the RAM under
; the ROM.

        .title  CP/M-5801 boot ROM
        .include "io.inc"
        .include "cpm.inc"

        .area   ROM (ABS)
        .org    0xF800

rom:    LDI     S,#0x00FF       ; a stack in page zero during the boot
        LDI     A,#0
        STA     #(DSK_DRIVE)
        STA     #(DSK_TRACK)
        STA     #(DSK_SECTOR)
        LDI     XH,#>CCP        ; X: load address
        LDI     XL,#<CCP
        LDI     YL,#0           ; YL: track
trk:    LDA     YL
        STA     #(DSK_TRACK+1)
        LDI     UL,#1           ; UL: sector
sec:    LDA     UL
        STA     #(DSK_SECTOR+1)
        LDA     XH
        STA     #(DSK_DMA)
        LDA     XL
        STA     #(DSK_DMA+1)
        LDI     A,#DSK_READ
        STA     #(DSK_CMD)
        LDA     #(DSK_STATUS)
        BZR     err
        LDI     A,#128
        ADR     X
        INC     UL
        LDA     UL
        CPI     A,#SPT+1
        BZR     sec
        INC     YL
        LDA     YL
        CPI     A,#SYSTRK
        BZR     trk
        JMP     BIOS            ; cold boot

err:    LDI     XH,#>errmsg
        LDI     XL,#<errmsg
err1:   LIN     X
        BZS     err3
        STA     UL
err2:   LDA     #(CON_STAT)
        ANI     A,#CON_TX_READY
        BZS     err2
        LDA     UL
        STA     #(CON_DATA)
        BCH     err1
err3:   HLT
        BCH     err3

errmsg: .db     13,10
        .ascii  "BOOT: cannot read the system tracks of A:"
        .db     13,10,0

        .org    0xFFFE
        .dw     rom             ; reset vector, high byte first
