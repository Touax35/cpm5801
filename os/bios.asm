; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; CP/M-5801 BIOS: the CP/M 2.2 BIOS for the LH5801 machine.
;
; Calling convention (the 8080 registers mapped on the LH5801):
;
;   8080   LH5801   use
;   C      UL       8-bit argument (character, drive, write type)
;   BC     U        16-bit argument (track, sector, DMA address)
;   DE     Y        second 16-bit argument (SECTRAN table)
;   A      A        8-bit result
;   HL     X        16-bit result (SELDSK, SECTRAN)
;
; The entries may change A, X, Y, U and the flags, like the 8080 BIOS.
; They return with RTN; call them with SJP.
;
; Disks: 4 drives: A:, B: and D: are 8" single density images (77 tracks,
; 26 sectors of 128 bytes, skew 6), with 3 system tracks (see cpm.inc).
; C: is an 8 MB hard disk (512 tracks of 128 sectors). cpmtools: the
; "cpm5801" and "cpm5801-hd" entries of os/diskdefs.

        .title  CP/M-5801 BIOS
        .include "io.inc"
        .include "cpm.inc"
        .ifdef  NANO
        .include "nano_ram.inc"
        .endif

NDISKS  =       4

; A word of a CP/M data structure: low byte first (see cpm.inc).
        .macro  lew     x
        .db     <(x), >(x)
        .endm

        .area   BIOS (ABS)
        .org    BIOS

;-------------------------------------------------------------------------
; Jump table. The same 17 entries, in the same order, as CP/M 2.2.

        JMP     boot            ; 00 cold boot
wbootj: JMP     wboot           ; 03 warm boot
        JMP     const           ; 06 console status
        JMP     conin           ; 09 console input
        JMP     conout          ; 0C console output
        JMP     list            ; 0F printer output
        JMP     punch           ; 12 punch output
        JMP     reader          ; 15 reader input
        JMP     home            ; 18 track 0
        JMP     seldsk          ; 1B select disk
        JMP     settrk          ; 1E set track
        JMP     setsec          ; 21 set sector
        JMP     setdma          ; 24 set DMA address
        JMP     read            ; 27 read a sector
        JMP     write           ; 2A write a sector
        JMP     listst          ; 2D printer status
        JMP     sectran         ; 30 sector translation

;-------------------------------------------------------------------------
; Cold boot. The boot ROM has loaded the three system tracks to CCP and
; jumps here, with the ROM still mapped at F800H-FFFFH.

boot:
        .ifdef  NANO
        SPV                     ; PV = 1: F800H-FFFFH is RAM
        LDI     S,#stktop-1
        SJP     kbinit
        LDI     A,#0
        STA     (bvalid)
        .else
        STA     #(ROM_OFF)      ; from now on F800H-FFFFH is RAM
        LDI     S,#stktop-1
        .endif
        SJP     setvec
        LDI     A,#0
        STA     (IOBYTE)
        STA     (CDISK)
        LDI     XH,#>signon
        LDI     XL,#<signon
        SJP     prmsg
        BCH     gocpm

;-------------------------------------------------------------------------
; Warm boot: reload the CCP and the BDOS from tracks 0 and 1 of A:.

        .ifdef  NANO
wboot:  LDI     S,#stktop-1
        LDI     A,#0            ; A:, track 0, sector 1, DMA = CCP
        STA     (bvalid)
        STA     (disk)
        STA     (track)
        STA     (track+1)
        STA     (sector)
        LDI     A,#1
        STA     (sector+1)
        LDI     A,#>CCP
        STA     (dma)
        LDI     A,#<CCP
        STA     (dma+1)
        LDI     A,#WBSECT
        STA     (wbcnt)
wbsec:  SJP     read
        CPI     A,#0
        BZR     wberr
        LDA     (dma+1)
        REC
        ADI     A,#128
        STA     (dma+1)
        LDA     (dma)
        ADI     A,#0            ; plus the carry
        STA     (dma)
        LDA     (wbcnt)
        DEC     A
        STA     (wbcnt)
        BZS     gocpm
        LDA     (sector+1)
        INC     A
        STA     (sector+1)
        CPI     A,#SPT+1
        BZR     wbsec
        LDI     A,#1
        STA     (sector+1)
        LDA     (track+1)
        INC     A
        STA     (track+1)
        BCH     wbsec

wberr:  LDI     XH,#>wbmsg
        LDI     XL,#<wbmsg
        SJP     prmsg
        HLT
        BCH     wboot

        .else
wboot:  LDI     S,#stktop-1
        LDI     A,#0
        STA     #(DSK_DRIVE)
        STA     #(DSK_TRACK)
        STA     #(DSK_SECTOR)
        LDI     XH,#>CCP        ; X: load address
        LDI     XL,#<CCP
        LDI     YL,#0           ; YL: track
        LDI     YH,#WBSECT      ; YH: sectors left
wbtrk:  LDA     YL
        STA     #(DSK_TRACK+1)
        LDI     UL,#1           ; UL: sector
wbsec:  LDA     UL
        STA     #(DSK_SECTOR+1)
        LDA     XH
        STA     #(DSK_DMA)
        LDA     XL
        STA     #(DSK_DMA+1)
        LDI     A,#DSK_READ
        STA     #(DSK_CMD)
        LDA     #(DSK_STATUS)
        BZR     wberr
        LDI     A,#128
        ADR     X
        DEC     YH
        BZS     gocpm
        INC     UL
        LDA     UL
        CPI     A,#SPT+1
        BZR     wbsec
        INC     YL
        BCH     wbtrk

wberr:  LDI     XH,#>wbmsg
        LDI     XL,#<wbmsg
        SJP     prmsg
        HLT
        BCH     wboot
        .endif

;-------------------------------------------------------------------------
; Common end of both boots: page zero, default DMA, then the CCP with
; the current drive in UL.

gocpm:  LDI     A,#0xBA         ; 0000H: JMP wbootj
        STA     (WBOOTV)
        LDI     A,#>wbootj
        STA     (WBOOTV+1)
        LDI     A,#<wbootj
        STA     (WBOOTV+2)
        LDI     A,#0xBA         ; 0005H: JMP BDOSE
        STA     (BDOSV)
        LDI     A,#>BDOSE
        STA     (BDOSV+1)
        LDI     A,#<BDOSE
        STA     (BDOSV+2)
        LDI     UH,#>TBUFF
        LDI     UL,#<TBUFF
        SJP     setdma
        ; A drive that does not exist (after "Bdos Err On X: Select"
        ; and a warm boot) goes back to A:, user 0. The CCP stores the
        ; bad drive number whole (X: is 17H), so its high nibble is no
        ; user number.
        LDA     (CDISK)
        ANI     A,#0x0F
        .ifdef  NANO
        STA     UL              ; no image file: the same
        SJP     seldsk
        LDA     XH
        BZR     gocpm1
        .else
        CPI     A,#NDISKS
        BCR     gocpm1
        .endif
        LDI     A,#0
        STA     (CDISK)
gocpm1: LDA     (CDISK)
        STA     UL
        JMP     CCP

;-------------------------------------------------------------------------
; Interrupt vectors and the VMJ/VEJ table, FF00H-FFFFH. CP/M uses none
; of them: every entry goes to vecerr, and reset to the cold boot.

setvec: LDI     XH,#>VECTORS
        LDI     XL,#<VECTORS
        LDI     UL,#127         ; 128 words
setv1:  LDI     A,#>vecerr
        SIN     X
        LDI     A,#<vecerr
        SIN     X
        LOP     .+2-setv1
        LDI     A,#>boot        ; reset vector
        STA     (0xFFFE)
        LDI     A,#<boot
        STA     (0xFFFF)
        RTN

vecerr: LDI     S,#stktop-1
        LDI     XH,#>vecmsg
        LDI     XL,#<vecmsg
        SJP     prmsg
        JMP     wboot

;-------------------------------------------------------------------------
; Character devices.

        .ifdef  NANO
        .include "nano_rom.inc"
        .include "nano_kbd.inc"
        .else
; CONST: A = FFH if a key is ready, else 00H.
const:  LDA     #(CON_STAT)
        ANI     A,#CON_RX_READY
        BZS     const1
        LDI     A,#0xFF
const1: RTN

; CONIN: wait for a key, A = the key, 7 bits.
; The data register waits for a key, and ends the emulator at the end
; of a piped script, so there is no status loop here.
conin:  LDA     #(CON_DATA)
        ANI     A,#0x7F
        RTN
        .endif

; CONOUT: print UL.
conout: LDA     #(CON_STAT)
        ANI     A,#CON_TX_READY
        BZS     conout
        LDA     UL
        STA     #(CON_DATA)
        .ifdef  NANO
        JMP     VIDOUT                  ; and on the IWS video card
        .include "nano_vid.inc"
        .else
        RTN
        .endif

; LIST: print UL on the printer.
list:   LDA     UL
        STA     #(LST_DATA)
        RTN

; LISTST: A = FFH, the printer is always ready.
listst: LDI     A,#0xFF
        RTN

; PUNCH: UL to the punch.
punch:  LDA     UL
        STA     #(AUX_DATA)
        RTN

; READER: A = the next reader byte (1AH at the end).
reader: LDA     #(AUX_DATA)
        ANI     A,#0x7F
        RTN

; PRMSG: print the string at X, ended by 00H. Uses A, X, UL.
prmsg:  LIN     X
        BZS     prmsg1
        STA     UL
        SJP     conout
        BCH     prmsg
prmsg1: RTN

;-------------------------------------------------------------------------
; Disks.

; SELDSK: select drive UL. X = its DPH, or 0000H if there is no such
; drive. On the nano board a drive needs its image file on the card.
seldsk: LDI     XH,#0
        LDI     XL,#0
        LDA     UL
        CPI     A,#NDISKS
        BCS     seld1           ; UL >= NDISKS (C set: no borrow)
        .ifdef  NANO
        LDI     YH,#>FOK
        ADI     A,#<FOK         ; (C is clear)
        STA     YL
        LDA     #(Y)
        BZR     seld1
        LDA     UL
        .endif
        STA     (disk)
        SHL                     ; A * 16: the size of a DPH
        SHL
        SHL
        SHL
        ANI     A,#0xF0
        LDI     XH,#>dph0
        LDI     XL,#<dph0
        ADR     X
seld1:  RTN

; HOME: track 0.
home:   LDI     UH,#0
        LDI     UL,#0
; SETTRK: track U.
settrk: LDA     UH
        STA     (track)
        LDA     UL
        STA     (track+1)
        RTN

; SETSEC: sector U, from 1 (as SECTRAN returns it).
setsec: LDA     UH
        STA     (sector)
        LDA     UL
        STA     (sector+1)
        RTN

; SETDMA: DMA address U.
setdma: LDA     UH
        STA     (dma)
        LDA     UL
        STA     (dma+1)
        RTN

; SECTRAN: X = the physical sector of the logical sector U (from 0),
; through the table at Y. With no table (Y = 0000H), X = U + 1.
sectran:
        LDA     YH
        BZR     sectr0
        LDA     YL
        BZS     sectr1
sectr0: LDA     UL
        ADR     Y
        LDA     (Y)
        STA     XL
        LDI     XH,#0
        RTN
sectr1: LDX     U
        INC     X
        RTN

        .ifdef  NANO
        .include "nano_disk.inc"
        .else
; READ, WRITE: one sector with the drive, track, sector and DMA address
; set. A = 0 if done, 1 on error. WRITE ignores the write type in UL:
; the sectors are 128 bytes, there is nothing to deblock.
read:   LDI     A,#DSK_READ
        BCH     rw
write:  LDI     A,#DSK_WRITE
rw:     PSH     A
        LDA     (disk)
        STA     #(DSK_DRIVE)
        LDA     (track)
        STA     #(DSK_TRACK)
        LDA     (track+1)
        STA     #(DSK_TRACK+1)
        LDA     (sector)
        STA     #(DSK_SECTOR)
        LDA     (sector+1)
        STA     #(DSK_SECTOR+1)
        LDA     (dma)
        STA     #(DSK_DMA)
        LDA     (dma+1)
        STA     #(DSK_DMA+1)
        POP     A
        STA     #(DSK_CMD)
        LDA     #(DSK_STATUS)
        BZS     rw1
        LDI     A,#1
rw1:    RTN
        .endif

;-------------------------------------------------------------------------
; Disk tables.

; Skew 6, the sector translation of the 8" single density format.
trans:  .db     1, 7,13,19,25, 5,11,17,23, 3, 9,15,21
        .db     2, 8,14,20,26, 6,12,18,24, 4,10,16,22

; Disk parameter block of the floppies A:, B: and D:.
; (77-SYSTRK)*SPT*128 does not fit in 16 bits: count 8-sector blocks.
DSM     =       ((77-SYSTRK)*SPT)/8 - 1         ; 239: last 1 KB block
DRM     =       63                              ; last directory entry
CKS     =       (DRM+1)/4                       ; checked directory sectors
ALS     =       DSM/8+1                         ; bytes of an allocation vector

dpb:    lew     SPT             ; SPT  sectors per track
        .db     3               ; BSH  block shift (1 KB blocks)
        .db     7               ; BLM  block mask
        .db     0               ; EXM  extent mask
        lew     DSM             ; DSM
        lew     DRM             ; DRM
        .db     0xC0            ; AL0  2 directory blocks
        .db     0x00            ; AL1
        lew     CKS             ; CKS
        lew     SYSTRK          ; OFF  reserved tracks

; The hard disk C: 8 MB, HD_TRACKS tracks of HD_SECTORS sectors, no
; skew, no system tracks. 4 KB blocks, 1024 directory entries, a fixed
; disk (CKS = 0). The BDOS of CP/M 2.2 takes up to 8 MB.
HDSM    =       HD_TRACKS*(HD_SECTORS/32) - 1   ; 2047: last 4 KB block
HDRM    =       1023
HALS    =       HDSM/8+1                        ; 256

hdpb:   lew     HD_SECTORS      ; SPT
        .db     5               ; BSH  block shift (4 KB blocks)
        .db     31              ; BLM  block mask
        .db     1               ; EXM  extent mask: 2 x 16 KB per entry
        lew     HDSM            ; DSM
        lew     HDRM            ; DRM
        .db     0xFF            ; AL0  8 directory blocks (32 KB)
        .db     0x00            ; AL1
        lew     0               ; CKS  fixed disk: no check
        lew     0               ; OFF

; Disk parameter headers, 16 bytes each, in drive order (SELDSK).
        .macro  dph     xlt, dp, csv, alv
        lew     xlt             ; XLT
        lew     0               ; scratch for the BDOS
        lew     0
        lew     0
        lew     dirbuf          ; DIRBUF
        lew     dp              ; DPB
        lew     csv             ; CSV
        lew     alv             ; ALV
        .endm

dph0:   dph     trans, dpb, csv0, alv0  ; A: floppy
        dph     trans, dpb, csv1, alv1  ; B: floppy
        dph     0, hdpb, csv2, alv2     ; C: hard disk
        dph     trans, dpb, csv3, alv3  ; D: floppy

;-------------------------------------------------------------------------
; Messages.

signon: .db     13,10
        .ascii  "CP/M-5801 64K, BIOS 0.1"
        .db     13,10,0
wbmsg:  .db     13,10
        .ascii  "BIOS: warm boot read error"
        .db     13,10,0
vecmsg: .db     13,10
        .ascii  "BIOS: unexpected interrupt or vector"
        .db     13,10,0

;-------------------------------------------------------------------------
; Variables and buffers (not part of the system tracks' contents: they
; are set before use).

disk:   .ds     1               ; selected drive
track:  .ds     2               ; high byte first
sector: .ds     2
dma:    .ds     2
dirbuf: .ds     128             ; directory buffer of the BDOS
csv0:   .ds     CKS
csv1:   .ds     CKS
csv2:                           ; C: has no check vector
csv3:   .ds     CKS
alv0:   .ds     ALS
alv1:   .ds     ALS
alv2:   .ds     HALS            ; C:
alv3:   .ds     ALS
        .ifdef  NANO
kshift: .ds     1               ; keyboard: the prefix keys, the last key
kdef:   .ds     1
ksml:   .ds     1
kprev:  .ds     1
kpend:  .ds     1               ; the key that CONST has read
bvalid: .ds     1               ; the block in BUF
bblock: .ds     2               ; its number, in the image file
soff:   .ds     1
wbcnt:  .ds     1
        .endif
stack:  .ds     64
stktop:                         ; must stay below VECTORS (FF00H)
