; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; CP/M-5801 boot ROM for the board (machine/), mapped at F800H-FFFFH at reset.
;
; Starts the LH5810, prints a banner on the console, starts the microSD card in SPI mode, reads NBLK
; blocks from block 0 to LOADADR, removes the ROM and jumps to ENTRY. See machine/doc/software.md.
; The card is taken as SDHC (block addresses). The soft SPI clock has no delay; it is slower than 400 kHz.

        .title  CP/M-5801 boot ROM (board)
        .include "hw.inc"
        .include "bootcfg.inc"

; RAM in page zero (the ROM does not rely on it before the stack is set)
csb     =       0x0010          ; port C base: PC_IDLE or PC_SEL
cmdbuf  =       0x0011          ; 6 bytes: the command frame
lba     =       0x0018          ; 4 bytes, high byte first: the block to read
nblk    =       0x001C

        .area   ROM (ABS)
        .org    0xF800

rom:    LDI     S,#0x00FF       ; a stack in page zero
        LDI     A,#PC_IDLE
        STA     (csb)
        STA     #(OPC)          ; deselect the card, /STROBE high, /RTS low
        LDI     A,#0xFF
        STA     #(DDA)          ; port A: printer data, outputs
        LDI     A,#G_9600
        STA     #(G_REG)
        STA     #(DIV_RESET)    ; any write resets the divider

        LDI     XH,#>bnr
        LDI     XL,#<bnr
        SJP     puts

; --- start the card: 80 clocks with /CS high, CMD0, CMD8, ACMD41 until ready, CMD58
        LDI     YL,#10
sd1:    LDI     UL,#0xFF
        SJP     spix
        DEC     YL
        BZR     sd1

        LDI     XH,#>fr0
        LDI     XL,#<fr0
        SJP     frame
        SJP     sdcmd
        CPI     A,#0x01
        BZR     nocard
        SJP     sdend

        LDI     XH,#>fr8
        LDI     XL,#<fr8
        SJP     frame
        SJP     sdcmd
        LDI     YL,#4           ; the 4 bytes of R7
sd2:    LDI     UL,#0xFF
        SJP     spix
        DEC     YL
        BZR     sd2
        SJP     sdend

sd3:    LDI     XH,#>fr55
        LDI     XL,#<fr55
        SJP     frame
        SJP     sdcmd
        SJP     sdend
        LDI     XH,#>fr41
        LDI     XL,#<fr41
        SJP     frame
        SJP     sdcmd
        PSH     A
        SJP     sdend
        POP     A
        CPI     A,#0x00
        BZR     sd3             ; 01: still in the idle state

        LDI     XH,#>fr58
        LDI     XL,#<fr58
        SJP     frame
        SJP     sdcmd
        LDI     YL,#4           ; OCR, not used
sd4:    LDI     UL,#0xFF
        SJP     spix
        DEC     YL
        BZR     sd4
        SJP     sdend

; --- read the blocks
        LDI     A,#0
        STA     (lba)
        STA     (lba+1)
        STA     (lba+2)
        STA     (lba+3)
        LDI     A,#NBLK
        STA     (nblk)
        LDI     YH,#>LOADADR
        LDI     YL,#<LOADADR
ld1:    SJP     rdblk
        LDA     (lba+3)         ; the next block (NBLK < 256)
        INC     A
        STA     (lba+3)
        LDA     (nblk)
        DEC     A
        STA     (nblk)
        BZR     ld1

        LDI     A,#0
        STA     #(ROM_OFF)      ; remove the ROM
        JMP     ENTRY

nocard: LDI     XH,#>nocmsg
        LDI     XL,#<nocmsg
        SJP     puts
nc1:    HLT
        BCH     nc1

; --- puts: print the string at X (ME0), ending with 0
puts:   LIN     X
        BZS     pu1
        STA     UL
        SJP     conout
        BCH     puts
pu1:    RTN

; --- conout: send UL on the serial output and wait for the end of the transmit.
; A write to L clears TD, so the wait is right also on the first character.
conout: LDA     UL
        STA     #(L_REG)
co1:    LDA     #(IF_REG)
        ANI     A,#IF_TD
        BZS     co1
        RTN

; --- spix: exchange one byte on the SPI bus, mode 0. In UL: byte to send. Out: A and UL: byte received.
; The bits go out from bit 7 of UL while the bits received come in at bit 0. Uses UH.
spix:   LDI     UH,#8
sx1:    LDA     UL
        SHL                     ; C = the bit to send
        STA     UL
        BCS     sx2
        LDA     (csb)
        BCH     sx3
sx2:    LDA     (csb)
        ORI     A,#PC_MOSI
sx3:    STA     #(OPC)          ; data, SCK low
        ORI     A,#PC_SCK
        STA     #(OPC)          ; SCK high: the card takes the bit
        LDA     #(OPB)
        ANI     A,#PB_MISO
        BZS     sx4
        INC     UL              ; bit 0 was 0 after the shift
sx4:    LDA     (csb)
        STA     #(OPC)          ; SCK low
        DEC     UH
        BZR     sx1
        LDA     UL
        RTN

; --- frame: copy the 6 bytes at X (ME0) to cmdbuf
frame:  LDI     YH,#0
        LDI     YL,#cmdbuf
fr1:    LIN     X
        SIN     Y
        CPI     YL,#cmdbuf+6
        BZR     fr1
        RTN

; --- sdcmd: select the card, send cmdbuf and wait for the R1 response (A). The card stays selected.
; Keeps Y. Uses X, UH, UL.
sdcmd:  PSH     Y
        LDI     A,#PC_SEL
        STA     (csb)
        STA     #(OPC)
        LDI     XH,#0
        LDI     XL,#cmdbuf
sc1:    LIN     X
        STA     UL
        SJP     spix
        CPI     XL,#cmdbuf+6
        BZR     sc1
        LDI     YL,#16          ; up to 16 bytes until the response
sc2:    LDI     UL,#0xFF
        SJP     spix
        CPI     A,#0xFF
        BZR     sc3
        DEC     YL
        BZR     sc2
sc3:    POP     Y
        RTN

; --- sdend: deselect the card and send 8 clocks. Keeps A.
sdend:  PSH     A
        LDI     A,#PC_IDLE
        STA     (csb)
        STA     #(OPC)
        LDI     UL,#0xFF
        SJP     spix
        POP     A
        RTN

; --- rdblk: read the block lba (CMD17) to (Y), 512 bytes. Y moves on by 512.
rdblk:  LDI     XH,#>fr17
        LDI     XL,#<fr17
        PSH     Y
        SJP     frame
        LDA     (lba)
        STA     (cmdbuf+1)
        LDA     (lba+1)
        STA     (cmdbuf+2)
        LDA     (lba+2)
        STA     (cmdbuf+3)
        LDA     (lba+3)
        STA     (cmdbuf+4)
        POP     Y
        SJP     sdcmd
        CPI     A,#0x00
        BZR     rberr
rb1:    LDI     UL,#0xFF        ; wait for the data token FEH
        SJP     spix
        CPI     A,#0xFE
        BZR     rb1
        LDI     XH,#2           ; 2 x 256 bytes
        LDI     XL,#0
rb2:    LDI     UL,#0xFF
        SJP     spix
        SIN     Y
        DEC     XL
        BZR     rb2
        DEC     XH
        BZR     rb2
        LDI     UL,#0xFF        ; the CRC, 2 bytes
        SJP     spix
        LDI     UL,#0xFF
        SJP     spix
        SJP     sdend
        RTN

rberr:  LDI     XH,#>rbmsg
        LDI     XL,#<rbmsg
        SJP     puts
rb3:    HLT
        BCH     rb3

; command frames: command, argument (high byte first), CRC (only CMD0 and CMD8 need it)
fr0:    .db     0x40,0,0,0,0,0x95
fr8:    .db     0x48,0,0,0x01,0xAA,0x87
fr55:   .db     0x77,0,0,0,0,0x65
fr41:   .db     0x69,0x40,0,0,0,0x77    ; ACMD41, HCS
fr58:   .db     0x7A,0,0,0,0,0xFD
fr17:   .db     0x51,0,0,0,0,0x01

bnr:    .db     13,10
        .ascii  "CP/M-5801"
        .db     13,10,0
nocmsg: .ascii  "BOOT: no SD card"
        .db     13,10,0
rbmsg:  .ascii  "BOOT: read error"
        .db     13,10,0

        .org    0xFFFE
        .dw     rom             ; reset vector, high byte first
