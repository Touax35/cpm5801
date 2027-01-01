; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Disks of the nano board BIOS: the four drives are fixed areas of the
; microSD card (machine/doc/io.md). A CP/M sector of 128 bytes is a
; quarter of a block. One block stays in BUF. A write goes to the card
; at once (write through).

SDWRITE =       1

; READ, WRITE: one sector with the drive, track, sector and DMA address
; set. A = 0 if done, 1 on error. WRITE ignores the write type in UL.
read:   SJP     block                   ; X: block
        SJP     fill
        CPI     A,#0
        BZR     rw9
        SJP     bufadr                  ; X: the sector in BUF
        SJP     dmay
        LDI     UL,#127
rd1:    LDA     #(X)
        SIN     Y
        INC     X
        LOP     .+2-rd1
        LDI     A,#0
rw9:    RTN

write:  SJP     block
        SJP     fill
        CPI     A,#0
        BZR     rw9
        SJP     bufadr
        SJP     dmay
        LDI     UL,#127
wr1:    LIN     Y
        STA     #(X)
        INC     X
        LOP     .+2-wr1
        SJP     SDWR
        CPI     A,#0
        BZS     rw9
        STA     UL
        LDI     A,#0
        STA     (bvalid)
        LDA     UL
        RTN

; Y = the DMA address.
dmay:   LDA     (dma)
        STA     YH
        LDA     (dma+1)
        STA     YL
        RTN

; The block of the sector in SDARG; (soff) = the sector in the block.
; Linear sector: track * SPT + sector - 1, at most 65535.
block:  LDA     (disk)
        CPI     A,#2
        BZR     blfd
        LDA     (track+1)               ; hard disk: 128 sectors a track
        SHR                             ; C = bit 0 of the track
        STA     XH
        LDA     (track)                 ; (no CPI: keep C)
        BZS     bl1
        LDA     XH
        ORI     A,#0x80
        STA     XH
bl1:    LDI     A,#0
        ROR                             ; C to bit 7
        STA     XL
        LDA     (sector+1)
        DEC     A
        REC
        ADC     XL                      ; bits do not overlap
        STA     XL
        BCH     bl4
blfd:   LDI     XH,#0                   ; floppy: add 26 for each track
        LDI     XL,#0
        LDA     (track+1)
        STA     UL
bl2:    CPI     UL,#0
        BZS     bl3
        LDI     A,#SPT
        ADR     X
        DEC     UL
        BCH     bl2
bl3:    LDA     (sector+1)
        DEC     A
        ADR     X
bl4:    LDA     XL
        ANI     A,#0x03
        STA     (soff)
        LDA     XH                      ; X / 4
        SHR
        STA     XH
        LDA     XL
        ROR
        STA     XL
        LDA     XH
        SHR
        STA     XH
        LDA     XL
        ROR
        STA     XL
        LDA     (disk)                  ; plus the start of the drive
        STA     UL
        LDI     A,#0x00                 ; A: block 0
        CPI     UL,#1
        BCR     bl5
        LDI     A,#0x04                 ; B: 1024
        CPI     UL,#2
        BCR     bl5
        LDI     A,#0x10                 ; C: 4096
        CPI     UL,#3
        BCR     bl5
        LDI     A,#0x08                 ; D: 2048
bl5:    REC
        ADC     XH
        STA     #(SDARG+2)
        LDA     XL
        STA     #(SDARG+3)
        LDI     A,#0
        STA     #(SDARG)
        STA     #(SDARG+1)
        RTN

; Read the block SDARG into BUF, if it is not there. A = 0 if done.
fill:   LDA     (bvalid)
        BZS     fill1
        LDA     (bblock)
        STA     UL
        LDA     #(SDARG+2)
        CPA     UL
        BZR     fill1
        LDA     (bblock+1)
        STA     UL
        LDA     #(SDARG+3)
        CPA     UL
        BZR     fill1
        LDI     A,#0
        RTN
fill1:  LDI     A,#0
        STA     (bvalid)
        SJP     SDRD
        CPI     A,#0
        BZR     fill2
        LDA     #(SDARG+2)
        STA     (bblock)
        LDA     #(SDARG+3)
        STA     (bblock+1)
        LDI     A,#1
        STA     (bvalid)
        LDI     A,#0
fill2:  RTN

; X = BUF + (soff) * 128.
bufadr: LDI     XH,#>BUF
        LDI     XL,#0
        LDA     (soff)
        SHR                             ; C = the half of the page
        REC                             ; (keep A)
        STA     UL
        LDA     (soff)
        ANI     A,#0x01
        BZS     ba1
        LDI     XL,#0x80
ba1:    LDA     UL
        ADC     XH
        STA     XH
        RTN

        .include "sdport.inc"
