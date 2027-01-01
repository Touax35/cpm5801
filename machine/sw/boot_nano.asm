; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; CP/M-5801 boot ROM of the nano board (nano1500/rtl/cpm), at F800H-FFFFH
; while PV = 0, as it is after reset.
;
; Starts the microSD card, finds the disk images A.IMG to D.IMG on its
; FAT32 volume, reads the system tracks of A: (blocks 0 to 19 of A.IMG) to
; CCP..FFFFH and jumps to the BIOS, which hides this ROM with SPV. Writes to
; F800H-FFFFH go to the RAM under the ROM.
;
; The BIOS comes back to this ROM for each disk block (DISKIO).

        .title  CP/M-5801 boot ROM (nano)
        .include "io.inc"
        .include "cpm.inc"
        .include "nano_ram.inc"

NBLK    =       20              ; 78 sectors of 128 bytes = 19.5 blocks
CMD0TRY =       100

        .area   ROM (ABS)
        .org    0xF800

        JMP     DSKIO           ; F800H: DISKIO, for the BIOS

rom:    LDI     S,#0x00FF       ; a stack in page zero
        SJP     VIDINIT         ; the IWS video card, if it is there
        LDI     XH,#>bnr
        LDI     XL,#<bnr
        SJP     puts

        SJP     SDINIT
        BCS     nocard

        SJP     MOUNT
        BCS     novol
        LDI     XH,#>namsg
        LDI     XL,#<namsg
        LDA     #(FOK)
        BZR     stop

        LDI     A,#0
        STA     #(FDRV)
        STA     #(FBLK)
        STA     #(FBLK+1)
load:   LDI     UL,#0
        SJP     DSKIO
        CPI     A,#0
        BZR     rderr
        LDA     #(FBLK+1)       ; Y: load address, 2 pages a block
        SHL
        ADI     A,#>CCP         ; (no carry)
        STA     YH
        LDI     YL,#<CCP
        LDI     XH,#>BUF        ; copy BUF (ME1) to (Y)
        LDI     XL,#<BUF
copy1:  LDA     #(X)
        SIN     Y
        INC     X
        CPI     XH,#>(BUF+512)
        BZR     copy1
        LDA     #(FBLK+1)
        INC     A
        STA     #(FBLK+1)
        CPI     A,#NBLK
        BZR     load
        JMP     BIOS            ; cold boot

novol:  LDI     XH,#>nvmsg
        LDI     XL,#<nvmsg
        BCH     stop
nocard: LDI     XH,#>nocmsg
        LDI     XL,#<nocmsg
        BCH     stop
rderr:  LDI     XH,#>rdmsg
        LDI     XL,#<rdmsg
stop:   SJP     puts
stop1:  HLT
        BCH     stop1

; Print the string at X, ended by 00H.
puts:   LIN     X
        BZS     puts3
        STA     UL
puts1:  LDA     #(CON_STAT)
        ANI     A,#CON_TX_READY
        BZS     puts1
        LDA     UL
        STA     #(CON_DATA)
        SJP     VIDOUT
        BCH     puts
puts3:  RTN

; Start the card (SDHC only). C set on failure.
SDINIT: LDI     XH,#>VP         ; the disk variables: FFH
        LDI     XL,#0
        LDI     A,#0xFF
in0:    STA     #(X)
        INC     X
        CPI     XL,#0
        BZR     in0
        LDI     A,#0
        STA     #(IODDA)
        STA     #(IOMSK)
        STA     #(IOPC)         ; not selected, low speed
        STA     #(SDARG)
        STA     #(SDARG+1)
        STA     #(SDARG+2)
        STA     #(SDARG+3)
        LDI     A,#0xFF
        STA     #(IODDB)
        LDI     UL,#11          ; at least 74 clocks
in1:    SJP     RECV
        LOP     .+2-in1
        LDI     XL,#CMD0TRY
in2:    PSH     X
        LDI     UH,#0x40+0
        SJP     SDCMD
        POP     X
        CPI     A,#0x01
        BZS     in3
        DEC     XL
        BZR     in2
        BCH     infail
in3:    LDI     A,#0x01         ; CMD8: 2.7 to 3.6 V, pattern AAH
        STA     #(SDARG+2)
        LDI     A,#0xAA
        STA     #(SDARG+3)
        LDI     UH,#0x40+8
        SJP     SDCMD
        CPI     A,#0x01
        BZR     infail          ; version 1 card: not SDHC
        SJP     RECV
        SJP     RECV
        SJP     RECV
        CPI     A,#0x01
        BZR     infail
        SJP     RECV
        CPI     A,#0xAA
        BZR     infail
        LDI     XH,#0           ; X: tries of ACMD41
        LDI     XL,#0
in4:    LDI     A,#0
        STA     #(SDARG)
        STA     #(SDARG+2)
        STA     #(SDARG+3)
        PSH     X
        LDI     UH,#0x40+55
        SJP     SDCMD
        LDI     A,#0x40         ; HCS
        STA     #(SDARG)
        LDI     UH,#0x40+41
        SJP     SDCMD
        POP     X
        CPI     A,#0
        BZS     in5
        DEC     XL
        BZR     in4
        DEC     XH
        BZR     in4
        BCH     infail
in5:    LDI     A,#0
        STA     #(SDARG)
        LDI     UH,#0x40+58     ; OCR bit 30: block addresses
        SJP     SDCMD
        CPI     A,#0
        BZR     infail
        SJP     RECV
        BII     A,#0x40
        BZS     infail
        SJP     RECV
        SJP     RECV
        SJP     RECV
        ORI     #(IOPC),#0x02   ; high speed
        SJP     DESEL
        REC
        RTN
infail: SJP     DESEL
        SEC
        RTN

        .include "sdport.inc"
        .include "fatdisk.inc"
VIDBOOT =       1               ; the small screen driver
        .include "nano_vid.inc"

bnr:    .db     13,10
        .ascii  "CP/M-5801 nano"
        .db     13,10,0
nocmsg: .ascii  "BOOT: no SDHC card"
        .db     13,10,0
nvmsg:  .ascii  "BOOT: no FAT32 volume"
        .db     13,10,0
namsg:  .ascii  "BOOT: no A.IMG"
        .db     13,10,0
rdmsg:  .ascii  "BOOT: read error"
        .db     13,10,0

        .org    0xFFFE
        .dw     rom             ; reset vector, high byte first
