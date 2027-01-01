; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; microSD routines of the nano board (nano1500/rtl/cpm): the disk hardware of
; microsd1500, an LH5810 at 9000H and an SPI byte port, in ME1. Used by
; the boot ROM (machine/sw/boot_nano.asm) and by the board BIOS. The card
; is SDHC: block addresses. From microsd1500/rom/sdcard.asm and
; sdwrite.asm. The card must be started first (boot ROM).
;
;   XFER    exchange one byte: A sent, A received. RECV sends FFH.
;   SDCMD   command UH (with 40H) and the argument SDARG; R1 in A.
;   SDRD    read block SDARG into BUF. A = 0 if done. Checks the CRC.
;   SDWR    (with SDWRITE) write BUF to block SDARG. A = 0 if done.
; They use A, X, U and the flags.

; LH5810 of the disk interface. PA: byte received. PB: byte to send.
; PC0 selects the card, PC1 is high speed, each change of PC2 moves one
; byte, PC3 clears the CRC. MSK bit 4: ready. MSK bit 7: CRC good.
IOPC    =       0x9008
IOMSK   =       0x900A
IODDA   =       0x900C
IODDB   =       0x900D
IOPA    =       0x900E
IOPB    =       0x900F

BUF     =       0x9800          ; 512 bytes of the interface RAM (ME1)
SDARG   =       0x9C00          ; 4 bytes, high byte first

; Exchange one byte. Keeps X, Y and U.
RECV:   LDI     A,#0xFF
XFER:   STA     #(IOPB)
        LDA     #(IOPC)
        EAI     #0x04
        STA     #(IOPC)
xfer1:  BII     #(IOMSK),#0x10
        BZS     xfer1
        LDA     #(IOPA)
        RTN

; Release the card, with 8 clocks.
DESEL:  ANI     #(IOPC),#0xFE
        SJP     RECV
        RTN

SDCMD:  SJP     DESEL
        ORI     #(IOPC),#0x01
        SJP     RECV
        LDA     UH
        SJP     XFER
        LDA     #(SDARG)
        SJP     XFER
        LDA     #(SDARG+1)
        SJP     XFER
        LDA     #(SDARG+2)
        SJP     XFER
        LDA     #(SDARG+3)
        SJP     XFER
        LDI     A,#0x95                 ; the CRC matters for CMD0 and CMD8
        CPI     UH,#0x40+0
        BZS     sdcmd1
        LDI     A,#0x87
        CPI     UH,#0x40+8
        BZS     sdcmd1
        LDI     A,#0x01
sdcmd1: SJP     XFER
        LDI     UL,#9
sdcmd2: SJP     RECV
        BII     A,#0x80
        BZS     sdcmd3
        LOP     .+2-sdcmd2
sdcmd3: RTN

SDRD:   LDI     UH,#0x40+17
        SJP     SDCMD
        CPI     A,#0
        BZR     sdfail
        ORI     #(IOPC),#0x08           ; clear the CRC until the data starts
        LDI     XH,#0                   ; X: tries for the data token
        LDI     XL,#0
sdrd1:  SJP     RECV
        CPI     A,#0xFE
        BZS     sdrd2
        CPI     A,#0xFF
        BZR     sdfail                  ; an error token
        DEC     XL
        BZR     sdrd1
        DEC     XH
        BZR     sdrd1
        BCH     sdfail
sdrd2:  ANI     #(IOPC),#0xF7
        LDI     XH,#>BUF
        LDI     XL,#<BUF
sdrd3:  SJP     RECV
        STA     #(X)
        INC     X
        CPI     XH,#>(BUF+512)
        BZR     sdrd3
        SJP     RECV                    ; the CRC
        SJP     RECV
        BII     #(IOMSK),#0x80
        BZS     sdfail
sdok:   SJP     DESEL
        LDI     A,#0
        RTN
sdfail: SJP     DESEL
        LDI     A,#1
        RTN

        .ifdef  SDWRITE
SDWR:   LDI     UH,#0x40+24
        SJP     SDCMD
        CPI     A,#0
        BZR     sdfail
        SJP     RECV
        LDI     A,#0xFE                 ; data token
        SJP     XFER
        LDI     XH,#>BUF
        LDI     XL,#<BUF
sdwr1:  LDA     #(X)
        SJP     XFER
        INC     X
        CPI     XH,#>(BUF+512)
        BZR     sdwr1
        SJP     RECV                    ; CRC, not checked by the card
        SJP     RECV
        SJP     RECV                    ; data response
        ANI     A,#0x1F
        CPI     A,#0x05
        BZR     sdfail
        LDI     UL,#4                   ; wait while the card is busy
        LDI     XH,#0
        LDI     XL,#0
sdwr2:  SJP     RECV
        CPI     A,#0xFF
        BZS     sdwr3
        DEC     XL
        BZR     sdwr2
        DEC     XH
        BZR     sdwr2
        DEC     UL
        BZR     sdwr2
        BCH     sdfail
sdwr3:  LDI     UH,#0x40+13             ; status: two zero bytes
        SJP     SDCMD
        CPI     A,#0
        BZR     sdfail
        SJP     RECV
        CPI     A,#0
        BZR     sdfail
        JMP     sdok
        .endif
