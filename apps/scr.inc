; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Screen, keyboard and random numbers for the full-screen programs in
; assembly. Include before the code that uses its macros, after util.inc,
; where the program does not run into it. Call scinit first.
;
; The screen takes the codes of the ADM-3A: 1AH clears it, ESC = row
; column moves the cursor (each + 20H), bit 7 shows a character in
; reverse. The routines call the BIOS directly. Unless said otherwise
; they keep X, Y and U.

; Key codes of the arrows, from inkey (the WordStar control keys)
K_UP    =       0x05
K_DOWN  =       0x18
K_LEFT  =       0x13
K_RIGHT =       0x04
K_ESC   =       0x1B
K_BREAK =       0x03

; scinit: take the addresses of the BIOS routines from page zero.
scinit: LDA     (WBOOTV+1)              ; the warm boot entry, high byte
        STA     (vcst+1)
        STA     (vcin+1)
        STA     (vcout+1)
        LDA     (WBOOTV+2)              ; CONST, CONIN and CONOUT follow it
        REC
        ADI     A,#3
        STA     (vcst+2)
        ADI     A,#3
        STA     (vcin+2)
        ADI     A,#3
        STA     (vcout+2)
        RTN
vcst:   JMP     0
vcin:   JMP     0
vcout:  JMP     0

; outc: print A.
outc:   PSH     X
        PSH     Y
        PSH     U
        STA     UL
        SJP     vcout
        POP     U
        POP     Y
        POP     X
        RTN

; outs: print the string at Y, ended by 0. Y ends after the 0.
outs:   LIN     Y
        CPI     A,#0
        BZS     outs1
        SJP     outc
        BCH     outs
outs1:  RTN

; outr: the same, in reverse if (rev) is 80H and not if it is 0.
outr:   LIN     Y
        CPI     A,#0
        BZS     outs1
        ORA     (rev)
        SJP     outc
        BCH     outr
rev:    .db     0

; clears: clear the screen.
clears: LDI     A,#0x1A
        BCH     outc

; gotoxy: move the cursor to column UH, row UL (0, 0 is the top left).
gotoxy: LDI     A,#0x1B
        SJP     outc
        LDI     A,#'=
        SJP     outc
        LDA     UL
        REC
        ADI     A,#0x20
        SJP     outc
        LDA     UH
        REC
        ADI     A,#0x20
        BCH     outc

        .macro  at col row              ; changes U
        LDI     UH,#col
        LDI     UL,#row
        SJP     gotoxy
        .endm

        .macro  print msg               ; changes Y
        LDI     YH,#>(msg)
        LDI     YL,#<(msg)
        SJP     outs
        .endm

; outbcd: print the UL BCD bytes at Y, with spaces for the zeros before
; the number. Changes Y and U.
outbcd: LDI     UH,#0x20                ; what to print for a 0
outb1:  LDA     (Y)
        SHR
        SHR
        SHR
        SHR
        SJP     outdig
        LDA     UL
        CPI     A,#1                    ; the last digit is always printed
        BZR     outb2
        LDI     UH,#'0
outb2:  LIN     Y
        ANI     A,#0x0F
        SJP     outdig
        DEC     UL
        BZR     outb1
        RTN
outdig: CPI     A,#0
        BZR     outd1
        LDA     UH
        BCH     outd2
outd1:  LDI     UH,#'0
        ORI     A,#'0
outd2:  JMP     outc

; inkey: A = a key, or 0 if there is none. Letters are upper case. The
; arrows of an ANSI terminal (ESC [ A) and of the PC-1500 keyboard (VT,
; LF, BS, TAB) give the codes K_UP to K_RIGHT.
inkey:  PSH     X
        PSH     Y
        PSH     U
        SJP     vcst
        CPI     A,#0
        BZS     ink9
        SJP     vcin
        ANI     A,#0x7F
        CPI     A,#K_ESC
        BZS     inkesc
        CPI     A,#'a
        BCR     ink1
        CPI     A,#'z+1
        BCS     ink1
        ANI     A,#0x5F
ink1:   CPI     A,#0x08
        BCR     ink9
        CPI     A,#0x0C
        BCS     ink9
        LDI     XH,#>(arrows-8)
        LDI     XL,#<(arrows-8)
        ADR     X
        LDA     (X)
ink9:   POP     U
        POP     Y
        POP     X
        RTN
arrows: .db     K_LEFT,K_RIGHT,K_DOWN,K_UP
arrow2: .db     K_UP,K_DOWN,K_RIGHT,K_LEFT

inkesc: LDI     XH,#8                   ; an arrow, or the ESC key alone?
        LDI     XL,#0
inke1:  PSH     X
        SJP     vcst
        POP     X
        CPI     A,#0
        BZR     inke2
        DEC     X
        LDA     XH
        CPI     A,#0
        BZR     inke1
        LDI     A,#K_ESC
        BCH     ink9
inke2:  SJP     vcin                    ; [ or O
        SJP     vcin
        ANI     A,#0x7F
        SEC
        SBI     A,#'A
        CPI     A,#4
        BCS     inke3
        LDI     XH,#>arrow2
        LDI     XL,#<arrow2
        ADR     X
        LDA     (X)
        BCH     ink9
inke3:  LDI     A,#0
        BCH     ink9

; waitk: wait for a key, A = the key. The wait stirs the random numbers.
waitk:  LDA     (seed+1)
        REC
        ADI     A,#1
        STA     (seed+1)
        LDA     (seed)
        ADI     A,#0
        STA     (seed)
        SJP     inkey
        CPI     A,#0
        BZS     waitk
        RTN

; random: A = a random number from 0 to A-1.
; seed = seed * 5 + 3619H goes through all the 16-bit numbers.
random: PSH     X
        PSH     U
        PSH     A
        LDA     (seed)
        STA     UH
        LDA     (seed+1)
        STA     UL
        SHL
        STA     XL
        LDA     UH
        ROL
        STA     XH                      ; * 2
        LDA     XL
        SHL
        STA     XL
        LDA     XH
        ROL
        STA     XH                      ; * 4
        LDA     XL
        REC
        ADC     UL
        STA     XL
        LDA     XH
        ADC     UH
        STA     XH                      ; * 5
        LDA     XL
        REC
        ADI     A,#0x19
        STA     (seed+1)
        LDA     XH
        ADI     A,#0x36
        STA     (seed)
        STA     XL                      ; the high byte is the better one
        POP     A
        STA     UL
        LDA     XL
rand1:  CPA     UL
        BCR     rand2
        SEC
        SBC     UL
        BCH     rand1
rand2:  POP     U
        POP     X
        RTN
seed:   .db     0x5A,0x58
