; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Disks of the nano board BIOS: the drives are the files A.IMG to D.IMG on
; the FAT32 volume of the microSD card. The boot ROM has the code that finds
; a block of a file (os/fatdisk.inc). A CP/M sector of 128 bytes is a
; quarter of a block. One block stays in BUF. A write goes to the card at
; once (write through).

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
        LDI     UL,#1
        SJP     dskrom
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

; FBLK = the block of the sector; (soff) = the sector in the block.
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
        LDA     XH
        STA     #(FBLK)
        LDA     XL
        STA     #(FBLK+1)
        RTN

; Read the block FBLK of the drive into BUF, if it is not there. A = 0 if
; done. FDRV is the drive of the block in BUF.
fill:   LDA     (bvalid)
        BZS     fill1
        LDA     (disk)
        CPA     #(FDRV)
        BZR     fill1
        LDA     (bblock)
        CPA     #(FBLK)
        BZR     fill1
        LDA     (bblock+1)
        CPA     #(FBLK+1)
        BZR     fill1
        LDI     A,#0
        RTN
fill1:  LDI     A,#0
        STA     (bvalid)
        LDA     (disk)
        STA     #(FDRV)
        LDI     UL,#0
        SJP     dskrom
        CPI     A,#0
        BZR     fill2
        LDA     #(FBLK)
        STA     (bblock)
        LDA     #(FBLK+1)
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
