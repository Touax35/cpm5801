; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; The disks of the nano board as files of a FAT32 card: A.IMG to D.IMG in
; the root folder. Only the boot ROM (machine/sw/boot_nano.asm) has this
; code. The BIOS calls it in the ROM (os/nano_disk.inc). Needs sdport.inc
; and nano_ram.inc.
;
;   MOUNT   find the FAT32 volume and the image files. C set: no volume.
;   DSKIO   UL = 0: read block FBLK of the file FDRV into BUF.
;           UL = 1: write BUF to the block of the last read.
;           A = 0 if done, 1 on error.
;
; An image file must have the exact size of its disk. Then FOK+drive is 0.
; The code writes only to sectors inside the image files. It never changes
; the FAT or the folder, so the other files on the card are safe.
;
; A file does not have to be in one piece. Each file has a record of 16
; bytes in FTAB with the run of clusters that was used last. A block
; outside the run follows the FAT from the end of the run, or from the
; start of the file. The first 32 KB of a file, with the CP/M directory,
; have a record of their own: the BDOS goes from the directory to the data
; and back, and the way through the FAT to the end of C: is long.
;
; 32-bit values have the high byte first. All the variables are in the
; page VP, in ME1. MOUNT sets this page to FFH first.

FSTART  =       0               ; 4  first cluster of the file
FRUN    =       4               ; 4  first cluster of the run
FLAST   =       8               ; 4  last cluster of the run
FFIRST  =       12              ; 2  place of the run in the file, in clusters
FEND    =       14              ; 2  place of the end of the run
FROOT   =       4               ; record 4 is the root folder
FHIGH   =       5*16            ; the records for blocks from 64

        ; X or Y = a variable of the page VP
        .macro  XV      v
        LDI     XH,#>VP
        LDI     XL,#<(v)
        .endm
        .macro  YV      v
        LDI     YH,#>VP
        LDI     YL,#<(v)
        .endm

DSKIO:  LDA     UL
        BZR     dio1
        SJP     MAP
        BCS     dio2
        LDI     XH,#>BUF
        JMP     SDRD
dio1:   JMP     SDWR
dio2:   LDI     A,#1
        RTN

;-------------------------------------------------------------------------
; SDARG = the card sector of block FBLK of the file FDRV. C set on error.

MAP:    LDA     #(FBLK)                 ; IDX = FBLK / sectors per cluster
        STA     XH
        LDA     #(FBLK+1)
        STA     XL
        LDA     #(SHIFT)
        STA     UL
        BCH     map2
map1:   LDA     XH
        SHR
        STA     XH
        LDA     XL
        ROR
        STA     XL
map2:   LOP     .+2-map1
        LDA     XH
        STA     #(IDX)
        LDA     XL
        STA     #(IDX+1)
        LDI     A,#FFIRST
        SJP     idxsub
        BCS     map3
        ; before the run: go back to the start of the file. The copy of 8
        ; bytes puts FSTART in FRUN, then in FLAST.
        LDI     A,#FRUN
        SJP     recx
        LDI     A,#FSTART
        SJP     recy
        LDI     UL,#7
        SJP     copy
        LDI     A,#0                    ; X: FFIRST. 0, and FEND = 1
        STA     #(X)
        INC     X
        STA     #(X)
        INC     X
        STA     #(X)
        INC     X
        INC     A
        STA     #(X)
map3:   LDI     A,#FEND
        SJP     idxsub
        BCR     map9
        ; after the run: the next cluster
        LDI     A,#FLAST+3
        SJP     recy
        SJP     next
        BCS     mapx
        LDI     A,#FLAST+3              ; does it follow the last one?
        SJP     recy
        SJP     incy
        LDI     A,#FLAST
        SJP     recy
        XV      T
        LDI     UL,#3
map4:   LDA     #(X)
        CPA     #(Y)
        BZR     map5
        INC     X
        INC     Y
        LOP     .+2-map4
        BCH     map6
map5:   LDI     A,#FRUN                 ; no: a new run
        SJP     recx
        SJP     copyt                   ; FRUN
        SJP     copyt                   ; FLAST
        LDI     A,#FEND
        SJP     recy
        LDI     UL,#1
        SJP     copy                    ; FFIRST = FEND
map6:   LDI     A,#FEND+1
        SJP     recy
        SJP     incy
        BCH     map3
        ; in the run: sector = VDATA + (FRUN + IDX - FFIRST) * sectors per
        ; cluster + the place in the cluster
map9:   LDI     A,#FFIRST
        SJP     idxsub
        LDI     A,#0
        STA     #(SDARG)
        STA     #(SDARG+1)
        LDA     UH
        STA     #(SDARG+2)
        LDA     UL
        STA     #(SDARG+3)
        LDI     A,#FRUN+3
        SJP     recy
        SJP     addarg
        LDA     #(SHIFT)
        STA     UH
map10:  LDA     UH
        BZS     map11
        DEC     UH
        YV      SDARG+3
        SJP     addarg                  ; SDARG = 2 * SDARG
        BCH     map10
map11:  LDA     #(SPC)
        DEC     A
        AND     #(FBLK+1)
        ORA     #(SDARG+3)
        STA     #(SDARG+3)
        YV      VDATA+3
; SDARG = SDARG + (Y). Y: the low byte.
addarg: XV      SDARG+3
; (X) = (X) + (Y). X, Y: the low bytes.
add32:  REC
        LDI     UL,#3
add1:   LDA     #(X)
        ADC     #(Y)
        STA     #(X)
        DEC     X
        DEC     Y
        LOP     .+2-add1
mapx:   RTN

; Y, X = the byte A of the record of the file FDRV.
recy:   SJP     rec
        STA     YL
        LDI     YH,#>VP
        RTN
recx:   SJP     rec
        STA     XL
        LDI     XH,#>VP
        RTN
rec:    STA     UL
        LDA     #(FDRV)
        SHL
        SHL
        SHL
        SHL
        REC
        ADC     UL
        ADI     A,#<FTAB
        STA     UL
        LDA     #(FBLK)
        BZR     rec1
        LDA     #(FBLK+1)
        ANI     A,#0xC0
        BZS     rec2
rec1:   LDI     A,#FHIGH
rec2:   REC
        ADC     UL
        RTN

; U = IDX - the word A of the record. C clear: IDX is below it.
idxsub: INC     A
        SJP     recy
        LDA     #(IDX+1)
        SEC
        SBC     #(Y)
        STA     UL
        DEC     Y
        LDA     #(IDX)
        SBC     #(Y)
        STA     UH
        RTN

; Add 1 to the value at Y, its low byte.
incy:   ADI     #(Y),#1
        BCR     incy1
        DEC     Y
        BCH     incy
incy1:  RTN

; Copy UL + 1 bytes from Y to X, both in ME1. copyt: the 4 bytes of T.
copyt:  YV      T
        LDI     UL,#3
copy:   LDA     #(Y)
        STA     #(X)
        INC     Y
        INC     X
        LOP     .+2-copy
        RTN

; T = the cluster after the cluster at Y, its low byte. C set on error, or
; at the end of the file. The FAT sector is cluster / 128. SDARG = the high
; 3 bytes of 2 * cluster, and HOFF, the next byte, is half of the place in
; the sector.
next:   XV      HOFF
        LDI     UL,#3
        REC
next1:  LDA     #(Y)
        ROL
        STA     #(X)
        DEC     X
        DEC     Y
        LOP     .+2-next1
        LDI     A,#0
        STA     #(X)
        YV      VFAT+3
        SJP     addarg
        YV      SDARG+3                 ; is this sector in FBUF?
        XV      FLBA+3
        LDI     UH,#0
        LDI     UL,#3
next2:  LDA     #(Y)
        CPA     #(X)
        BZS     next3
        STA     #(X)
        INC     UH
next3:  DEC     X
        DEC     Y
        LOP     .+2-next2
        LDA     UH
        BZS     next4
        LDI     XH,#>FBUF
        SJP     SDRD
        CPI     A,#0
        BZS     next4
        STA     #(FLBA)                 ; a card never has this sector
        SEC
        RTN
next4:  LDA     #(HOFF)
        SHL
        STA     XL
        LDI     A,#>FBUF
        ADI     A,#0                    ; plus the carry
        STA     XH
        YV      T+3
        SJP     getle
        ANI     #(T),#0x0F              ; 28 bits
        LDA     #(T)                    ; the end is 0FFFFFF8H or more
        CPI     A,#0x0F
        BZS     next9
        ORA     #(T+1)                  ; 0 and 1 are not clusters
        ORA     #(T+2)
        BZR     next5
        LDA     #(T+3)
        CPI     A,#2
        BCR     next9
next5:  REC
        RTN
next9:  SEC
        RTN

; The 4 bytes at X, low byte first, to Y, the low byte of a value.
getle:  LDI     UL,#3
getle1: LDA     #(X)
        STA     #(Y)
        INC     X
        DEC     Y
        LOP     .+2-getle1
        RTN

;-------------------------------------------------------------------------

; Compare UL + 1 bytes at Y (ROM) and X (ME1). Z set: equal.
cmps:   LIN     Y
        CPA     #(X)
        BZR     cmps1
        INC     X
        LOP     .+2-cmps
        LDI     A,#0
cmps1:  RTN

; Read the sector SDARG to FBUF. Z set: it is a FAT32 boot sector.
volume: LDI     XH,#>FBUF
        SJP     SDRD
        LDI     XH,#>FBUF
        LDI     XL,#0x52
        LDI     YH,#>sfat
        LDI     YL,#<sfat
        LDI     UL,#4
        BCH     cmps

; SDARG must be 0.
MOUNT:  SJP     volume                  ; a card without partitions?
        BZS     mnt3
        LDI     XH,#>(FBUF+0x1C2)       ; the types of the 4 partitions
        LDI     XL,#<(FBUF+0x1C2)
mnt1:   LDA     #(X)
        CPI     A,#0x0B
        BZS     mnt2
        CPI     A,#0x0C
        BZS     mnt2
        LDI     A,#16
        ADR     X
        CPI     XL,#0x02
        BZR     mnt1
mntx:   SEC
        RTN
mnt2:   LDI     A,#4
        ADR     X
        YV      SDARG+3
        SJP     getle
        SJP     volume
        BZR     mntx
mnt3:   LDI     A,#0                    ; VFAT = volume + reserved sectors
        STA     #(VFAT)
        STA     #(VFAT+1)
        LDA     #(FBUF+0x0F)
        STA     #(VFAT+2)
        LDA     #(FBUF+0x0E)
        STA     #(VFAT+3)
        YV      VFAT+3
        SJP     addarg
        YV      SDARG
        XV      VFAT
        LDI     UL,#3
        SJP     copy
        LDI     XH,#>FBUF               ; SDARG = VFAT + the FATs
        LDI     XL,#0x24
        YV      T+3
        SJP     getle
        LDA     #(FBUF+0x10)
        STA     UH
mnt4:   YV      T+3
        SJP     addarg
        DEC     UH
        BZR     mnt4
        LDA     #(FBUF+0x0D)            ; minus 2 clusters, as the first
        STA     #(SPC)                  ; cluster is number 2. VDATA is FFH:
        SHL                             ; only its low byte is missing
        EAI     #0xFF
        INC     A
        STA     #(VDATA+3)
        YV      SDARG+3
        XV      VDATA+3
        SJP     add32
        LDI     UL,#0xFF
        LDA     #(SPC)
mnt5:   INC     UL
        SHR
        BZR     mnt5
        LDA     UL
        STA     #(SHIFT)
        LDI     XH,#>FBUF
        LDI     XL,#0x2C
        YV      FTAB+FROOT*16+FSTART+3
        SJP     getle
        LDI     XL,#0x2C                ; and its record for blocks from 64
        YV      FTAB+FHIGH+FROOT*16+FSTART+3
        SJP     getle

        ; The root folder is read as a file, to the end of its clusters.
        LDI     A,#FROOT
        STA     #(FDRV)
        LDI     A,#0
        STA     #(FBLK)
        STA     #(FBLK+1)
fnd1:   LDI     UL,#0
        SJP     DSKIO
        CPI     A,#0
        BZR     fnd9
        LDI     XH,#>BUF
fnd2:   LDI     XL,#0                   ; X: an entry
fnd3:   PSH     X
        LDA     #(X)
        BZS     fnd8                    ; the end of the folder
        SEC
        SBI     A,#'A
        CPI     A,#4
        BCS     fnd6
        STA     #(FNUM)
        INC     X
        LDI     YH,#>sname
        LDI     YL,#<sname
        LDI     UL,#9
        SJP     cmps
        BZR     fnd6
        LDA     #(X)                    ; no folder, no label
        ANI     A,#0x18
        BZR     fnd6
        LDI     A,#28-11
        ADR     X
        LDI     YH,#>sizfd
        LDI     YL,#<sizfd
        LDA     #(FNUM)
        CPI     A,#2
        BZR     fnd4
        LDI     YL,#<sizhd
fnd4:   LDI     UL,#3
        SJP     cmps
        BZR     fnd6
        LDA     #(FNUM)                 ; Y: the low byte of FSTART
        SHL
        SHL
        SHL
        SHL
        ADI     A,#<(FTAB+FSTART+3)
        STA     YL
        LDI     YH,#>VP
        POP     X
        PSH     X
        LDI     A,#26                   ; the low half of the cluster
        ADR     X
        LDI     UL,#1
        SJP     getle1
        LDA     XL                      ; the high half, at 20
        SEC
        SBI     A,#28-20
        STA     XL
        LDI     UL,#1
        SJP     getle1
        LDI     A,#<FOK
        REC
        ADC     #(FNUM)
        STA     YL
        LDI     A,#0
        STA     #(Y)
fnd6:   POP     X
        LDI     A,#32
        ADR     X
        CPI     XL,#0
        BZR     fnd3
        CPI     XH,#>(BUF+512)
        BZR     fnd2
        YV      FBLK+1
        SJP     incy
        BCH     fnd1
fnd8:   POP     X
fnd9:   XV      FTAB+FHIGH              ; both records of the 4 files
        YV      FTAB
        LDI     UL,#63
        SJP     copy
        REC
        RTN

sfat:   .ascii  "FAT32"
sname:  .ascii  "       IMG"
sizfd:  .db     0x00,0xE9,0x03,0x00     ; 256256 bytes, low byte first
sizhd:  .db     0x00,0x00,0x80,0x00     ; 8 MB
