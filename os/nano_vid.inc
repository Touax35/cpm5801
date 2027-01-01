; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Screen of the nano board (nano1500/rtl/cpm) on the IWS Video Interface, in
; ME1. Used by the boot ROM (machine/sw/boot_nano.asm), by the board BIOS
; and by test/nanovid.asm.
;
;   VIDINIT  look for the card, start it and clear the screen. The boot
;            ROM calls it. The BIOS goes on with the same screen.
;   VIDOUT   print UL. Keeps X, Y and U. Does nothing without the card.
;
; 80 x 25 characters, with the codes of the terminal of the other build
; (nano1500/rtl/video/cpm/terminal.vhd):
;
;   08H BS  left     0AH LF  down, scroll    0CH ^L  right
;   09H TAB          0BH ^K  up              0DH CR  column 0
;   1AH ^Z  clear    1EH ^^  home            ESC = r c  cursor (each + 20H)
;
; and four more. ^X (18H) erases to the end of the line and ^W (17H) to the
; end of the screen, as on the Kaypro computers of 1984, which have a 6845
; with a 2 KB ring too. ESC b n and ESC c n set the character and the
; background color. n is a digit or @ to O: its low 4 bits are the IRGB
; color. Color 0 on 0 is the default, white on black. A character with bit
; 7 set is in reverse video. Other control codes are ignored.
;
; The video RAM is a ring of 2048 cells. The CRT controller starts at
; VSTART, so a scroll adds 80 to it and clears one line. Addresses run
; over 16 bits: the card uses 11 of them, the CRT controller 14.
;
; With VIDBOOT, for the boot ROM, VIDOUT knows only the characters, CR and
; LF, and does not scroll.

VUSER   =       0x5000          ; user characters, 4 KB
VCOLOR  =       0x6000          ; color RAM, then graphics at 6800H
VTEXT   =       0x7000          ; video RAM
CRTA    =       0x7800          ; CRT controller: register number
CRTD    =       0x7801          ; its data
VMODE   =       0xD400          ; mode register

VCOLS   =       80
VROWS   =       25
VMAGIC  =       0xA5

; Variables, in the RAM of the disk interface (ME1).
VIDON   =       0x9C20          ; VMAGIC: the card is there
VATTR   =       0x9C21          ; color byte: background, character
VROW    =       0x9C22          ; cursor
VCOL    =       0x9C23
VSTART  =       0x9C24          ; cell at the top left, high byte first
VLINE   =       0x9C26          ; first cell of the cursor row
VSTATE  =       0x9C28          ; 0, or the place in an ESC sequence

VIDINIT: LDI    A,#0
        STA     #(VIDON)
        LDI     A,#0x55                 ; is there a RAM?
        STA     #(VTEXT)
        LDI     A,#0xAA
        STA     #(VTEXT+1)
        LDA     #(VTEXT)
        CPI     A,#0x55
        BZR     vini9
        LDA     #(VTEXT+1)
        CPI     A,#0xAA
        BZR     vini9
        LDI     A,#1                    ; columns
        STA     #(CRTA)
        LDI     A,#VCOLS
        STA     #(CRTD)
        LDI     A,#6                    ; rows
        STA     #(CRTA)
        LDI     A,#VROWS
        STA     #(CRTD)
        LDI     A,#9                    ; 11 scan lines
        STA     #(CRTA)
        LDI     A,#10
        STA     #(CRTD)
        LDI     A,#10                   ; cursor: lines 8 and 9, slow blink
        STA     #(CRTA)
        LDI     A,#0x68
        STA     #(CRTD)
        LDI     A,#11
        STA     #(CRTA)
        LDI     A,#9
        STA     #(CRTD)
        LDI     A,#0
        STA     #(VMODE)                ; 80 columns, character set 1
        STA     #(VATTR)
        STA     #(VSTATE)
        LDI     UL,#0
        LDI     XH,#>VUSER
        LDI     XL,#0
        SJP     vfill
        SJP     vfill
        LDI     A,#VMAGIC
        STA     #(VIDON)
        SJP     vclear
        SJP     vcur
vini9:  RTN

VIDOUT: LDA     #(VIDON)
        CPI     A,#VMAGIC
        BZS     vout1
        RTN
vout1:  PSH     X
        PSH     U
        .ifndef VIDBOOT
        LDA     #(VSTATE)
        BZS     vout2
        JMP     vesc
vout2:
        .endif
        LDA     UL
        ANI     A,#0x7F
        CPI     A,#0x7F
        BZS     voutx
        CPI     A,#0x20
        BCR     vctl
        ; a character: its color, then its code
        SJP     vcell
        .ifndef VIDBOOT
        LDA     UL
        ANI     A,#0x80
        BZS     vch1
        LDA     #(VATTR)                ; bit 7: reverse
        BZR     vch0
        LDI     A,#0x07
vch0:   AEX
        BCH     vch2
vch1:
        .endif
        LDA     #(VATTR)
vch2:   STA     #(X)
        LDA     XH
        ORI     A,#0x10                 ; from the color RAM to the video RAM
        STA     XH
        LDA     UL
        ANI     A,#0x7F
        STA     #(X)
        LDA     #(VCOL)
        INC     A
        STA     #(VCOL)
        CPI     A,#VCOLS
        BZR     vout8
        LDI     A,#0
        STA     #(VCOL)
        SJP     vdown
vout8:  SJP     vcur
voutx:  POP     U
        POP     X
        RTN

; Control codes, in A.
vctl:   CPI     A,#0x0D
        BZR     vct1
        LDI     A,#0
vsetc:  STA     #(VCOL)
        BCH     vout8
vct1:   CPI     A,#0x0A
        .ifdef  VIDBOOT
        BZR     voutx
        SJP     vdown
        BCH     vout8
        .else
        BZR     vct2
        SJP     vdown
        BCH     vout8
vct2:   CPI     A,#0x08
        BZR     vct3
        LDA     #(VCOL)
        BZS     voutx
        DEC     A
        BCH     vsetc
vct3:   CPI     A,#0x09
        BZR     vct4
        LDA     #(VCOL)
        ORI     A,#0x07
        CPI     A,#VCOLS-1
        BZS     vsetc
        INC     A
        BCH     vsetc
vct4:   CPI     A,#0x0B
        BZR     vct5
        LDA     #(VROW)
        BZS     voutx
        DEC     A
        BCH     vsetr
vct5:   CPI     A,#0x0C
        BZR     vct6
        LDA     #(VCOL)
        CPI     A,#VCOLS-1
        BZS     voutx
        INC     A
        BCH     vsetc
vct6:   CPI     A,#0x1A
        BZR     vct7
        SJP     vclear
        BCH     vout8
vct7:   CPI     A,#0x1E
        BZR     vct8
        LDI     A,#0
        STA     #(VCOL)
        BCH     vsetr
vct8:   CPI     A,#0x18
        BZS     veol
        CPI     A,#0x17
        BZS     veos
        CPI     A,#0x1B
        BZR     voutx
        LDI     A,#1
vsets:  STA     #(VSTATE)
        BCH     voutx

; Erase to the end of the line, or of the screen. The next row of the screen
; follows in the ring. UH: rows left.
veol:   LDI     UH,#0
        BCH     ver1
veos:   LDA     #(VROW)
        STA     UH
        LDI     A,#VROWS-1
        SEC
        SBC     UH
        STA     UH
ver1:   LDA     #(VCOL)
        STA     UL
        LDI     A,#VCOLS-1
        SEC
        SBC     UL
        STA     UL
        SJP     vcell
ver2:   SJP     vclr
        CPI     UH,#0
        BZS     voutx
        DEC     UH
        LDI     UL,#VCOLS-1
        BCH     ver2

; Row A: VLINE = VSTART + 80 * row.
vsetr:  STA     #(VROW)
        STA     UL
        LDA     #(VSTART)
        STA     XH
        LDA     #(VSTART+1)
        STA     XL
vsr1:   CPI     UL,#0
        BZS     vsr2
        LDI     A,#VCOLS
        ADR     X
        DEC     UL
        BCH     vsr1
vsr2:   LDA     XH
        STA     #(VLINE)
        LDA     XL
        STA     #(VLINE+1)
        JMP     vout8

; The next byte of an ESC sequence. A: VSTATE. 1 after ESC, 2 row, 3 column,
; 4 character color, 5 background color.
vesc:   CPI     A,#1
        BZR     ves2
        LDA     UL
        ANI     A,#0x7F
        STA     UL
        LDI     A,#2
        CPI     UL,#'=
        BZS     vesj
        LDI     A,#4
        CPI     UL,#'b
        BZS     vesj
        LDI     A,#5
        CPI     UL,#'c
        BZS     vesj
        LDI     A,#0
vesj:   JMP     vsets
ves2:   CPI     A,#2
        BZR     ves3
        LDI     A,#3
        STA     #(VSTATE)
        LDA     UL
        ANI     A,#0x7F
        SEC
        SBI     A,#0x20
        CPI     A,#VROWS                ; also false for a byte below 20H
        BCS     vesx
        JMP     vsetr
ves3:   PSH     A
        LDI     A,#0
        STA     #(VSTATE)
        POP     A
        CPI     A,#3
        BZR     ves4
        LDA     UL
        ANI     A,#0x7F
        SEC
        SBI     A,#0x20
        CPI     A,#VCOLS
        BCS     vesx
        JMP     vsetc
ves4:   CPI     A,#4
        BZR     ves5
        LDA     UL                      ; character color: low nibble
        ANI     A,#0x0F
        STA     UL
        LDA     #(VATTR)
        ANI     A,#0xF0
        BCH     ves6
ves5:   LDA     UL                      ; background: high nibble
        ANI     A,#0x0F
        AEX
        STA     UL
        LDA     #(VATTR)
        ANI     A,#0x0F
ves6:   STA     XL
        LDA     UL
        REC
        ADC     XL                      ; the bits do not overlap
        STA     #(VATTR)
vesx:   JMP     voutx
        .endif

; X = the color RAM address of the cursor.
vcell:  LDA     #(VLINE)
        STA     XH
        LDA     #(VLINE+1)
        STA     XL
        LDA     #(VCOL)
        ADR     X
vring:  LDA     XH                      ; X: a cell in the ring
        ANI     A,#0x07
        ORI     A,#>VCOLOR
        STA     XH
        RTN

; The cursor of the CRT controller.
vcur:   LDA     #(VLINE)
        STA     XH
        LDA     #(VLINE+1)
        STA     XL
        LDA     #(VCOL)
        ADR     X
        LDI     A,#14
        BCH     vcrt2

; X = VSTART to the CRT controller.
vsta:   LDA     #(VSTART)
        STA     XH
        LDA     #(VSTART+1)
        STA     XL
        LDI     A,#12
; X to the registers A and A+1.
vcrt2:  STA     #(CRTA)
        PSH     A
        LDA     XH
        STA     #(CRTD)
        POP     A
        INC     A
        STA     #(CRTA)
        LDA     XL
        STA     #(CRTD)
        RTN

; Cursor down one line, with a scroll at the last line. Uses X and U.
vdown:  LDA     #(VLINE)
        STA     XH
        LDA     #(VLINE+1)
        STA     XL
        LDI     A,#VCOLS
        ADR     X
        LDA     XH
        STA     #(VLINE)
        LDA     XL
        STA     #(VLINE+1)
        LDA     #(VROW)
        .ifndef VIDBOOT
        CPI     A,#VROWS-1
        BZS     vscr
        .endif
        INC     A
        STA     #(VROW)
        RTN
        .ifndef VIDBOOT
vscr:   LDA     #(VSTART)
        STA     XH
        LDA     #(VSTART+1)
        STA     XL
        LDI     A,#VCOLS
        ADR     X
        LDA     XH
        STA     #(VSTART)
        LDA     XL
        STA     #(VSTART+1)
        SJP     vsta
        LDA     #(VLINE)                ; clear the new line
        STA     XH
        LDA     #(VLINE+1)
        STA     XL
        LDI     UL,#VCOLS-1
; Clear UL + 1 cells of the ring from X.
vclr:   SJP     vring
        LDA     #(VATTR)
        STA     #(X)
        LDA     XH
        ORI     A,#0x08                 ; graphics RAM
        STA     XH
        LDI     A,#0
        STA     #(X)
        LDA     XH
        EAI     #0x18                   ; video RAM
        STA     XH
        LDI     A,#0x20
        STA     #(X)
        INC     X
        LOP     .+2-vclr
        RTN
        .endif

; Clear the screen, cursor home. Uses X and UL. The caller calls vcur.
vclear: LDI     A,#0
        STA     #(VROW)
        STA     #(VCOL)
        STA     #(VSTART)
        STA     #(VSTART+1)
        STA     #(VLINE)
        STA     #(VLINE+1)
        LDI     XH,#>VCOLOR
        LDI     XL,#0
        LDA     #(VATTR)
        STA     UL
        SJP     vfill
        LDI     UL,#0                   ; graphics RAM
        SJP     vfill
        LDI     UL,#0x20                ; video RAM
        SJP     vfill
        JMP     vsta

; Fill ME1 from X to the next 2 KB limit with UL.
vfill:  LDA     UL
vfil1:  STA     #(X)
        INC     X
        CPI     XL,#0
        BZR     vfil1
        LDA     XH
        ANI     A,#0x07
        BZR     vfill
        RTN
