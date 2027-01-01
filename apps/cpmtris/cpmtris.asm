; CPMTRIS: a tetris clone for CP/M-5801.
;
; Cpmtris v1.0, Copyright (C) 1996 Russell Marks, for Z80 CP/M machines.
; Translated to the LH5801 in 2027 by Lionel Tchernatinsky
; (lionel@tchernatins.ky), from the Z80 source cpmtris.z.
;
; This program is free software; you can redistribute it and/or modify
; it under the terms of the GNU General Public License as published by
; the Free Software Foundation; either version 2 of the License, or (at
; your option) any later version. See COPYING.
;
; Changes from the original: only the ADM-3A screen with 24 lines, so no
; terminal types and no small display. The shapes are bit maps. The
; arrow keys work. There is a line at the right of the play area. The
; speed is for an LH5801.
;
; "CPMTRIS" plays at the speed of an LH5801 at 3.4 MHz (the nano board).
; "CPMTRIS N" is for another clock: N is 10 * MHz, 1 to 255.
;
; Keys: K left, L right, S turn, D drop, or the arrows. Q or ESC stops.

        .title  cpmtris
        .include "cpm.inc"
        .include "util.inc"

YBOT    =       20                      ; the rows of the play area
XSTAT   =       30                      ; column of the texts
TIMOUT  =       20                      ; frames before a block goes down
MHZ10   =       34                      ; the default clock, 10 * MHz
DELAY   =       150                     ; turns of LOP for 1/10 MHz

        .area   CODE (ABS)
        .org    0x0100
        JMP     start

        .include "scr.inc"

start:  LDI     S,#stktop-1
        SJP     scinit
        SJP     getspd
game:   SJP     clears
        at      XSTAT 0
        print   mtitle
        at      XSTAT 17
        print   mkeys1
        at      XSTAT 18
        print   mkeys2
        at      XSTAT 19
        print   mkeys3
        at      XSTAT 7
        print   mlines
        SJP     initsc
        at      XSTAT 5
        print   mprskey
        SJP     waitk
        CPI     A,#K_BREAK
        BZR     game1
        JMP     bye
game1:  at      XSTAT 5
        print   mblank

; A new block
newblk: SJP     shlin
        LDI     A,#7
        SJP     random
        STA     (shp)
        LDI     A,#4
        SJP     random
        STA     (frm)
        LDI     A,#0
        STA     (by)
        LDI     A,#4
        STA     (bx)
        LDI     A,#TIMOUT
        STA     (timc)
        SJP     same
        SJP     hitshp
        BZS     newb1
        JMP     endgam                  ; no place: the game is over
newb1:  SJP     show

; The frame loop
frame:  LDA     (seed+1)                ; stir the random numbers
        EAI     #0x55
        STA     (seed+1)
        SJP     same                    ; the new place = the old one
        SJP     inkey
        CPI     A,#0
        BZS     noinp
        CPI     A,#'K
        BZS     goleft
        CPI     A,#K_LEFT
        BZS     goleft
        CPI     A,#'L
        BZS     goright
        CPI     A,#K_RIGHT
        BZS     goright
        CPI     A,#'S
        BZS     turn
        CPI     A,#K_UP
        BZS     turn
        CPI     A,#'D
        BZS     drop
        CPI     A,#K_DOWN
        BZS     drop
        CPI     A,#'Q
        BZS     stop
        CPI     A,#K_ESC
        BZS     stop
        CPI     A,#K_BREAK
        BZR     noinp
stop:   JMP     abortg

goleft: LDA     (nx)
        DEC     A
        STA     (nx)
        BCH     try
goright: LDA    (nx)
        INC     A
        STA     (nx)
        BCH     try
turn:   LDA     (nf)
        INC     A
        ANI     A,#3
        STA     (nf)
try:    SJP     hitshp                  ; go there if nothing is there
        BZR     pause
        SJP     hide
        SJP     take
        SJP     show
        BCH     pause

drop:   SJP     hide
drop1:  LDA     (ny)
        INC     A
        STA     (ny)
        SJP     hitshp
        BZR     drop2
        SJP     take
        BCH     drop1
drop2:  SJP     show
        BCH     landed

noinp:  LDA     (timc)
        DEC     A
        STA     (timc)
        CPI     A,#0
        BZR     pause
        LDI     A,#TIMOUT
        STA     (timc)
        LDA     (ny)
        INC     A
        STA     (ny)
        SJP     hitshp
        BZR     landed
        SJP     hide
        SJP     take
        SJP     show

pause:  LDA     (speed)                 ; the time of a frame
        STA     UH
pause1: LDI     UL,#DELAY
pause2: LOP     .+2-pause2
        DEC     UH
        BZR     pause1
        JMP     frame

landed: SJP     place
        SJP     dolines
        JMP     newblk

endgam: SJP     show                    ; the last block, to be fair
abortg: at      XSTAT 5
        print   mgamovr
        at      XSTAT 14
        print   magain
again:  SJP     waitk
        CPI     A,#'Y
        BZR     again1
        JMP     game
again1: CPI     A,#K_BREAK
        BZS     bye
        CPI     A,#'N
        BZR     again
bye:    SJP     clears
        JMP     WBOOTV

; getspd: the speed from the command line.
getspd: LDI     A,#MHZ10
        STA     (speed)
        ld_x    FCB+1
        LDI     UL,#0
gs1:    LIN     X
        CPI     A,#'0
        BCR     gs2
        CPI     A,#'9+1
        BCS     gs2
        ANI     A,#0x0F
        STA     UH
        LDA     UL                      ; UL = UL * 10 + the digit
        SHL
        STA     UL
        SHL
        SHL
        REC
        ADC     UL
        REC
        ADC     UH
        STA     UL
        BCH     gs1
gs2:    LDA     UL
        CPI     A,#0
        BZS     gs3
        STA     (speed)
gs3:    RTN

; shlin: print the number of lines.
shlin:  at      XSTAT+6 7
        ld_y    lindun
        LDI     UL,#2
        JMP     outbcd

; same: the new place = the place. take: the place = the new place.
same:   LDA     (bx)
        STA     (nx)
        LDA     (by)
        STA     (ny)
        LDA     (frm)
        STA     (nf)
        RTN
take:   LDA     (nx)
        STA     (bx)
        LDA     (ny)
        STA     (by)
        LDA     (nf)
        STA     (frm)
        RTN

; show, hide: draw the block at bx, by, frm, or remove it.
hide:   LDI     A,#0
        BCH     show1
show:   LDI     A,#1
show1:  STA     (fill)
        LDA     (bx)
        STA     (cx)
        STA     (cx0)
        LDA     (by)
        STA     (cy)
        LDA     (frm)
        SJP     cells
        ld_y    list
        LDI     A,#4
show2:  PSH     A
        LIN     Y
        SHL                             ; 2 columns for a cell
        STA     UH
        LIN     Y
        STA     UL
        SJP     gotoxy
        LDA     (fill)
        SJP     outcel
        POP     A
        DEC     A
        BZR     show2
        at      22 0                    ; the cursor out of the way
        RTN

; outcel: print a full cell (A not 0) or an empty one.
outcel: CPI     A,#0
        BZS     outce1
        LDI     A,#'[
        SJP     outc
        LDI     A,#']
        JMP     outc
outce1: LDI     A,#0x20
        SJP     outc
        LDI     A,#0x20
        JMP     outc

; place: put the block in the map. The map holds only the blocks that
; landed.
place:  SJP     same
        SJP     newcel
        ld_y    list
        LDI     A,#4
pl1:    PSH     A
        LIN     Y
        STA     UH
        LIN     Y
        STA     UL
        SJP     scradr
        LDI     A,#1
        STA     (X)
        POP     A
        DEC     A
        BZR     pl1
        RTN

; hitshp: Z clear if the block cannot be at nx, ny, nf.
hitshp: SJP     newcel
        LDI     A,#0
        STA     (hit)
        ld_y    list
        LDI     A,#4
hs1:    PSH     A
        LIN     Y
        STA     UH
        LIN     Y
        STA     UL
        LDA     UH
        CPI     A,#10                   ; left of 0 is 255, so > 9 too
        BCS     hs2
        SJP     scradr
        LDA     (X)
        CPI     A,#0
        BZS     hs3
hs2:    LDI     A,#1
        STA     (hit)
hs3:    POP     A
        DEC     A
        BZR     hs1
        LDA     (hit)
        CPI     A,#0
        RTN

; newcel: list = the cells of the block at nx, ny, nf.
newcel: LDA     (nx)
        STA     (cx)
        STA     (cx0)
        LDA     (ny)
        STA     (cy)
        LDA     (nf)                    ; to cells

; cells: list = the 4 cells (x, y) of block shp, frame A, at cx, cy.
; cx0 = cx. Uses all registers.
cells:  STA     UL                      ; X = shapes + 8 * shp + 2 * frame
        LDA     (shp)
        SHL
        SHL
        REC
        ADC     UL
        SHL
        ld_x    shapes
        ADR     X
        LIN     X
        STA     UH                      ; the rows 0 and 1
        ld_y    list
        LDI     UL,#16
cl1:    LDA     UH
        SHL
        STA     UH
        BCR     cl2
        LDA     (cx)
        SIN     Y
        LDA     (cy)
        SIN     Y
cl2:    LDA     (cx)
        INC     A
        STA     (cx)
        DEC     UL
        LDA     UL
        ANI     A,#3
        BZR     cl1
        LDA     (cx0)                   ; the next row
        STA     (cx)
        LDA     (cy)
        INC     A
        STA     (cy)
        LDA     UL
        CPI     A,#8
        BZR     cl3
        LDA     (X)
        STA     UH                      ; the rows 2 and 3
cl3:    LDA     UL
        CPI     A,#0
        BZR     cl1
        RTN

; scradr: X = the map at column UH, row UL. Keeps U and Y.
scradr: LDA     UL
        SHL
        STA     XL
        SHL
        SHL
        REC
        ADC     XL
        REC
        ADC     UH
        ld_x    scrn
        ADR     X
        RTN

; initsc: empty the map, and draw the edges of the play area.
initsc: ld_x    scrn
        LDI     UL,#YBOT*10-1
        LDI     A,#0
        STA     (lindun)
        STA     (lindun+1)
is1:    SIN     X
        LOP     .+2-is1
        LDI     UL,#40-1                ; the floor: a block can turn
        LDI     A,#1                    ; down into it
is2:    SIN     X
        LOP     .+2-is2
        LDI     UL,#YBOT-1
is3:    LDI     UH,#20
        SJP     gotoxy
        LDI     A,#'|
        SJP     outc
        DEC     UL
        LDA     UL
        CPI     A,#0xFF
        BZR     is3
        at      0 YBOT
        print   mbotlin
        RTN

; dolines: remove the full lines.
dolines: LDI    A,#YBOT-1
        STA     (row)
dl1:    LDA     (row)
        STA     UL
        LDI     UH,#0
        SJP     scradr
        LDI     UL,#9
        LDI     UH,#0                   ; UH = the full cells
dl2:    LIN     X
        CPI     A,#0
        BZS     dl3
        INC     UH
dl3:    LOP     .+2-dl2
        LDA     UH
        CPI     A,#0
        BZS     dl5                     ; an empty line: no more above
        CPI     A,#10
        BZR     dl4
        SJP     scroll                  ; and look at this line again
        BCH     dl1
dl4:    LDA     (row)
        CPI     A,#0
        BZS     dl5
        DEC     A
        STA     (row)
        BCH     dl1
dl5:    RTN

; scroll: move the lines above (row) down on it.
scroll: LDA     (row)
        STA     (srow)
sc1:    LDA     (srow)
        STA     UL
        LDI     UH,#0
        SJP     scradr                  ; X = the line to write
        LDA     XH
        STA     YH
        LDA     XL
        STA     YL
        SEC                             ; Y = the line above
        SBI     A,#10
        STA     YL
        BCS     sc2
        DEC     YH
sc2:    SJP     gotoxy
        LDI     UL,#9
        LDI     UH,#0                   ; UH = 1 if the line has a block
sc3:    LDA     (srow)
        CPI     A,#0
        BZS     sc4                     ; above the top: empty
        LDA     (Y)
sc4:    STA     (X)
        CPI     A,#0
        BZS     sc5
        LDI     UH,#1
sc5:    SJP     outcel
        INC     X
        INC     Y
        LOP     .+2-sc3
        LDA     UH
        CPI     A,#0
        BZS     sc6                     ; all the rest is empty
        LDA     (srow)
        DEC     A
        STA     (srow)
        BCH     sc1
sc6:    ld_x    lindun+1                ; one more line, in BCD
        SEC
        LDI     A,#0
        DCA     (X)
        SDE     X
        LDI     A,#0
        DCA     (X)
        STA     (X)
        RTN

; The shapes. For each shape, 4 frames of 4 rows of 4 bits.
shapes:
        .db     0xCC,0x00, 0xCC,0x00, 0xCC,0x00, 0xCC,0x00
        .db     0x8C,0x40, 0x6C,0x00, 0x8C,0x40, 0x6C,0x00
        .db     0x4C,0x80, 0xC6,0x00, 0x4C,0x80, 0xC6,0x00
        .db     0x0F,0x00, 0x44,0x44, 0x0F,0x00, 0x44,0x44
        .db     0x0E,0x40, 0x46,0x40, 0x4E,0x00, 0x4C,0x40
        .db     0x64,0x40, 0x8E,0x00, 0x44,0xC0, 0x0E,0x20
        .db     0xC4,0x40, 0x0E,0x80, 0x44,0x60, 0x2E,0x00

mtitle: .asciz  "Cpmtris by RJM 96"
mkeys1: .asciz  "K - left,  L - right"
mkeys2: .asciz  "S - turn,  D - drop"
mkeys3: .asciz  "or the arrows.  Q - quit"
mgamovr: .asciz "*** GAME OVER! ***"
mblank: .asciz  "                    "
mlines: .asciz  "Lines:"
mprskey: .asciz "Press a key to start"
magain: .asciz  "Again? (y/n)"
mbotlin: .asciz "--==--==--==--==--==+"

speed:  .ds     1
shp:    .ds     1                       ; the shape
frm:    .ds     1                       ; the frame (how it is turned)
bx:     .ds     1
by:     .ds     1
nx:     .ds     1                       ; the place to try
ny:     .ds     1
nf:     .ds     1
timc:   .ds     1                       ; frames to the next move down
cx:     .ds     1
cx0:    .ds     1
cy:     .ds     1
fill:   .ds     1
hit:    .ds     1
row:    .ds     1
srow:   .ds     1
lindun: .ds     2                       ; BCD, high byte first
list:   .ds     8                       ; the 4 cells of a block: x, y
scrn:   .ds     10*24                   ; the map of the play area
        .ds     64
stktop:
