; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; 2048: join the tiles and get to the 2048 tile.
;
; A new program for the LH5801. The game is "2048" by Gabriele Cirulli
; (2014). Each move slides all the tiles to one side. Two tiles with the
; same number join, and a new tile (2, sometimes 4) appears.
;
; Keys: the arrows, or W A S D, or the WordStar keys ^E ^S ^D ^X.
; Q, ESC or ^C ends the game.

        .title  2048
        .include "cpm.inc"
        .include "util.inc"

LEFT    =       23                      ; the board on the screen
TOP     =       2
MSGROW  =       20

        .area   CODE (ABS)
        .org    0x0100
        JMP     start

; The board holds powers of two: 0 is an empty cell, 1 is 2, 2 is 4...
; shown holds what the screen shows. Both must stay in this page.
        .org    0x0110
board:  .ds     16
shown:  .ds     16

        .include "scr.inc"

start:  LDI     S,#stktop-1
        SJP     scinit
newgam: SJP     frame
        at      LEFT MSGROW
        print   mstart
        SJP     waitk
        ld_x    board                   ; empty board, 0 points
        LDI     UL,#31
        LDI     A,#0
ng1:    SIN     X
        LOP     .+2-ng1
        ld_x    shown                   ; the screen shows nothing yet
        LDI     UL,#15
        LDI     A,#0xFF
ng2:    SIN     X
        LOP     .+2-ng2
        LDI     A,#0
        STA     (score)
        STA     (score+1)
        STA     (score+2)
        STA     (score+3)
        STA     (won)
        SJP     addtil
        SJP     addtil
        SJP     draw
        at      LEFT MSGROW
        print   mkeys

mloop:  SJP     waitk
        LDI     UL,#0                   ; UL = the direction * 3
        CPI     A,#K_LEFT
        BZS     move
        CPI     A,#'A
        BZS     move
        LDI     UL,#3
        CPI     A,#K_RIGHT
        BZS     move
        CPI     A,#'D
        BZS     move
        LDI     UL,#6
        CPI     A,#K_UP
        BZS     move
        CPI     A,#'W
        BZS     move
        LDI     UL,#9
        CPI     A,#K_DOWN
        BZS     move
        CPI     A,#'S
        BZS     move
        CPI     A,#'Q
        BZS     quit
        CPI     A,#K_ESC
        BZS     quit
        CPI     A,#K_BREAK
        BZR     mloop
        JMP     finish

quit:   at      LEFT MSGROW
        print   mquit
        SJP     waitk
        CPI     A,#'Y
        BZS     finish
        at      LEFT MSGROW
        print   mkeys
        BCH     mloop

finish: at      0 MSGROW+1
        JMP     WBOOTV

move:   SJP     slide
        LDA     (moved)
        CPI     A,#0
        BZS     mloop                   ; nothing moved: not a turn
        SJP     draw
        SJP     addtil
        SJP     draw
        LDA     (won)
        CPI     A,#1
        BZR     move1
        LDI     A,#2                    ; say it once
        STA     (won)
        at      LEFT MSGROW
        print   mwon
move1:  SJP     isover
        CPI     A,#0
        BZR     over
        JMP     mloop
over:   at      LEFT MSGROW
        print   mover
over1:  SJP     waitk
        CPI     A,#'N
        BZS     finish
        CPI     A,#'Y
        BZR     over1
        JMP     newgam

; slide: move the tiles. UL = 3 * direction, an index in dirs.
slide:  ld_x    dirs
        LDA     UL
        ADR     X
        LIN     X
        STA     (first)
        LIN     X
        STA     (next)
        LDA     (X)
        STA     (step)
        LDI     A,#0
        STA     (moved)
        LDI     A,#4
        STA     (lines)
sl1:    LDI     XH,#>board
        LDI     YH,#>board
        LDA     (first)
        REC
        ADI     A,#<board
        STA     XL                      ; X reads the cells of the line
        STA     YL                      ; Y writes them
        SJP     line
        LDA     (first)
        REC
        ADC     (next)
        STA     (first)
        LDA     (lines)
        DEC     A
        STA     (lines)
        BZR     sl1
        RTN

; The first cell of the first line, the way to the next line, the way to
; the next cell.
dirs:   .db     0,4,1                   ; left
        .db     3,4,0xFF                ; right
        .db     0,1,4                   ; up
        .db     12,1,0xFC               ; down

; line: slide one line of 4 cells. UH = the tile that waits for its
; neighbor, 0 if none. Y never passes X.
line:   LDI     A,#4
        STA     (left)
        LDI     UL,#4
        LDI     UH,#0
ln1:    LDA     (X)
        CPI     A,#0
        BZS     ln4
        CPA     UH
        BZR     ln2
        INC     A                       ; two the same: join them
        SJP     emit
        SJP     points
        LDI     UH,#0
        BCH     ln4
ln2:    PSH     A
        LDA     UH
        CPI     A,#0
        BZS     ln3
        SJP     emit
ln3:    POP     A
        STA     UH
ln4:    LDA     XL
        REC
        ADC     (step)
        STA     XL
        DEC     UL
        BZR     ln1
        LDA     UH
        CPI     A,#0
        BZS     ln5
        SJP     emit
ln5:    LDA     (left)                  ; empty cells for the rest
        CPI     A,#0
        BZS     ln6
        LDI     A,#0
        SJP     emit
        BCH     ln5
ln6:    RTN

; emit: write A in the line. Keeps A, X and U.
emit:   CPA     (Y)
        BZS     em1
        STA     (Y)
        ORI     (moved),#1
em1:    PSH     A
        LDA     YL
        REC
        ADC     (step)
        STA     YL
        LDA     (left)
        DEC     A
        STA     (left)
        POP     A
        RTN

; points: add the value of tile A to the score. Keeps X, Y and U.
points: PSH     X
        PSH     Y
        CPI     A,#11
        BZR     pt1
        LDA     (won)
        CPI     A,#0
        BZR     pt0
        LDI     A,#1
        STA     (won)
pt0:    LDI     A,#11
pt1:    STA     YL                      ; Y = values + 3 * tile
        SHL
        REC
        ADC     YL
        ld_y    values
        ADR     Y
        INC     Y
        INC     Y                       ; the last BCD byte
        ld_x    score+3
        REC
        LDE     Y
        DCA     (X)
        SDE     X
        LDE     Y
        DCA     (X)
        SDE     X
        LDE     Y
        DCA     (X)
        SDE     X
        LDI     A,#0
        DCA     (X)
        STA     (X)
        POP     Y
        POP     X
        RTN

; addtil: put a 2, or a 4 one time in ten, in an empty cell.
addtil: ld_x    board
        LDI     UL,#16
        LDI     UH,#0
at1:    LIN     X
        CPI     A,#0
        BZR     at2
        INC     UH
at2:    DEC     UL
        BZR     at1
        LDA     UH
        CPI     A,#0
        BZS     at5
        SJP     random
        STA     UH                      ; take the empty cell number UH
        ld_x    board-1
at3:    INC     X
        LDA     (X)
        CPI     A,#0
        BZR     at3
        LDA     UH
        CPI     A,#0
        BZS     at4
        DEC     UH
        BCH     at3
at4:    LDI     A,#10
        SJP     random
        CPI     A,#0
        LDI     A,#1
        BZR     at6
        LDI     A,#2
at6:    STA     (X)
at5:    RTN

; isover: A = 1 if no move is possible, else 0.
isover: ld_x    board
        LDI     UL,#0
ov1:    LDA     (X)
        CPI     A,#0
        BZS     ov9                     ; an empty cell
        STA     UH
        LDA     UL
        ANI     A,#3
        CPI     A,#3
        BZS     ov2
        LDA     XL
        REC
        ADI     A,#1                    ; the neighbor on the right
        SJP     ovsame
        BZS     ov9
ov2:    LDA     UL
        CPI     A,#12
        BCS     ov3
        LDA     XL
        REC
        ADI     A,#4                    ; the neighbor below
        SJP     ovsame
        BZS     ov9
ov3:    INC     X
        INC     UL
        LDA     UL
        CPI     A,#16
        BZR     ov1
        LDI     A,#1
        RTN
ov9:    LDI     A,#0
        RTN
ovsame: STA     YL                      ; Z set: cell A holds UH
        LDI     YH,#>board
        LDA     (Y)
        CPA     UH
        RTN

; frame: clear the screen, draw the title and the empty board.
frame:  SJP     clears
        at      LEFT 0
        print   mtitle
        LDI     UL,#TOP
fr1:    LDI     UH,#LEFT
        SJP     gotoxy
        ld_y    fside
        LDA     UL
        REC
        ADI     A,#256-TOP
        ANI     A,#3
        BZR     fr2
        ld_y    fline
fr2:    SJP     outs
        INC     UL
        LDA     UL
        CPI     A,#TOP+17
        BZR     fr1
        RTN

; draw: print the score, and the cells that changed.
draw:   at      LEFT+25 0
        ld_y    score
        LDI     UL,#4
        SJP     outbcd
        LDI     UL,#0                   ; UL = the cell
dr1:    LDI     XH,#>board
        LDA     UL
        REC
        ADI     A,#<board
        STA     XL
        LDA     (X)
        PSH     A
        LDA     XL
        REC
        ADI     A,#16
        STA     XL
        POP     A
        CPA     (X)
        BZS     dr4
        STA     (X)
        SHL                             ; X = labels + 8 * tile
        SHL
        SHL
        ld_x    labels
        ADR     X
        CPI     A,#0
        LDI     A,#0
        BZS     dr2
        LDI     A,#0x80                 ; a tile is in reverse
dr2:    STA     (rev)
        PSH     U
        LDA     UL                      ; UH = the column
        ANI     A,#3
        SHL
        SHL
        SHL
        ADI     A,#LEFT+1
        STA     UH
        LDA     UL                      ; UL = the row
        ANI     A,#0x0C
        REC
        ADI     A,#TOP+1
        STA     UL
        ld_y    blanks
        SJP     gotoxy
        SJP     outr
        INC     UL
        SJP     gotoxy
        LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        SJP     outr
        INC     UL
        ld_y    blanks
        SJP     gotoxy
        SJP     outr
        POP     U
dr4:    INC     UL
        LDA     UL
        CPI     A,#16
        BZS     dr5
        JMP     dr1
dr5:    at      LEFT+33 0
        RTN

fline:  .asciz  "+-------+-------+-------+-------+"
fside:  .asciz  "|       |       |       |       |"
mtitle: .asciz  "2048               Score:"
mstart: .asciz  "      Press a key to start       "
mkeys:  .asciz  "Arrows or W A S D: move  Q: quit "
mquit:  .asciz  "      Stop the game? (y/n)       "
mwon:   .asciz  "You made 2048! Go on, or Q: quit "
mover:  .asciz  "  GAME OVER!  Play again? (y/n)  "
blanks: .asciz  "       "
labels: .asciz  "   .   "
        .asciz  "   2   "
        .asciz  "   4   "
        .asciz  "   8   "
        .asciz  "  16   "
        .asciz  "  32   "
        .asciz  "  64   "
        .asciz  "  128  "
        .asciz  "  256  "
        .asciz  "  512  "
        .asciz  " 1024  "
        .asciz  " 2048  "
        .asciz  " 4096  "
        .asciz  " 8192  "
        .asciz  " 16384 "
        .asciz  " 32768 "
        .asciz  " 65536 "
        .asciz  "131072 "
values: .db     0x00,0x00,0x00          ; the tiles in BCD
        .db     0x00,0x00,0x02
        .db     0x00,0x00,0x04
        .db     0x00,0x00,0x08
        .db     0x00,0x00,0x16
        .db     0x00,0x00,0x32
        .db     0x00,0x00,0x64
        .db     0x00,0x01,0x28
        .db     0x00,0x02,0x56
        .db     0x00,0x05,0x12
        .db     0x00,0x10,0x24
        .db     0x00,0x20,0x48
        .db     0x00,0x40,0x96
        .db     0x00,0x81,0x92
        .db     0x01,0x63,0x84
        .db     0x03,0x27,0x68
        .db     0x06,0x55,0x36
        .db     0x13,0x10,0x72

score:  .ds     4                       ; BCD, high byte first
won:    .ds     1                       ; 1: 2048 was just made, 2: said
first:  .ds     1
next:   .ds     1
step:   .ds     1
lines:  .ds     1
left:   .ds     1                       ; cells to write in the line
moved:  .ds     1
        .ds     64
stktop:
