; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; CRACK: crack the safe, a code-breaking game. "CRACK" or "CRACK seed"
;
; The safe opens with a combination of 4 different digits. You have 10
; tries; after each one the lock tells you how many digits are right and
; in the right place (+), and how many are right but in the wrong place
; (-). Q gives up, ^C goes back to CP/M.
;
; The combination comes from a 16-bit xorshift generator. Its seed is
; the decimal number of the command tail, if there is one (the same
; seed gives the same safes, as the test does). Otherwise the program
; counts while it waits for the first key, and stirs the generator while
; it waits for each key.

        .title  crack
        .include "cpm.inc"
        .include "util.inc"

TRIES   =       10              ; tries per safe
DIGITS  =       4               ; digits of the combination
BEL     =       0x07
BS      =       0x08
DEL     =       0x7F
CTRLC   =       0x03

        .area   CODE (ABS)
        .org    0x0100

        LDX     S               ; entry stack pointer from the CCP
        LDA     XH
        STA     (oldsp)
        LDA     XL
        STA     (oldsp+1)
        LDI     S,#stktop-1     ; local stack (restored at the end)

        LDI     A,#0
        STA     (seedh)
        STA     (seedl)
        STA     (hasseed)
        STA     (games)
        STA     (wins)

        ; the seed: the digits of the command tail
        LDA     (BUFF)
        BZS     seed3
        STA     UL
        ld_x    BUFF+1
seed1:  LDA     (X)
        INC     X
        CPI     A,#'0
        BCR     seed2
        CPI     A,#'9+1
        BCS     seed2
        ANI     A,#0x0F
        STA     (digit)
        SJP     mul10           ; seed = seed * 10 + digit
        LDI     A,#1
        STA     (hasseed)
seed2:  DEC     UL
        BZR     seed1

seed3:  ld_y    title
        SJP     pstr
        LDA     (hasseed)
        BZR     seed5
        ; no seed: count until a key comes
        ld_y    anykey
        SJP     pstr
seed4:  LDA     (seedl)
        REC
        ADI     A,#1
        STA     (seedl)
        LDA     (seedh)
        ADI     A,#0
        STA     (seedh)
        LDI     YL,#0xFF
        bdos    C_RAWIO
        CPI     A,#0
        BZS     seed4
        SJP     crlf
seed5:  LDA     (seedl)         ; xorshift needs a seed other than 0
        ORA     (seedh)
        BZR     game
        LDI     A,#1
        STA     (seedl)

; One safe.
game:   SJP     crlf
        LDA     (games)
        INC     A
        STA     (games)
        SJP     newcode
        LDI     A,#1
        STA     (try)

ask:    ld_y    trymsg          ; "Try nn ? "
        SJP     pstr
        LDA     (try)
        CPI     A,#10
        BCS     ask1
        SJP     blank
ask1:   LDA     (try)
        LDI     XH,#0
        STA     XL
        SJP     pdecn
        ld_y    prompt
        SJP     pstr
        SJP     getline
        LDA     (guess)
        CPI     A,#'Q
        BZR     ask2
        ld_y    giveup
        JMP     reveal

ask2:   SJP     score
        ld_y    spaces
        SJP     pstr
        LDA     (plus)
        ORA     (minus)
        BZR     ask3
        ld_y    nothing
        SJP     pstr
        BCH     ask6
ask3:   LDA     (plus)
        BZS     ask5
        STA     UH
ask4:   LDI     A,#'+
        SJP     putc
        DEC     UH
        BZR     ask4
ask5:   LDA     (minus)
        BZS     ask6
        STA     UH
ask5a:  LDI     A,#'-
        SJP     putc
        DEC     UH
        BZR     ask5a
ask6:   SJP     crlf
        LDA     (plus)
        CPI     A,#DIGITS
        BZS     win
        LDA     (try)
        INC     A
        STA     (try)
        CPI     A,#TRIES+1
        BZS     lose
        JMP     ask

lose:   ld_y    alarm
reveal: SJP     pstr            ; the message, then the combination
        ld_x    code
        LDI     UH,#DIGITS
rev1:   LDA     (X)
        SJP     putc
        INC     X
        DEC     UH
        BZR     rev1
        LDI     A,#'.
        SJP     putc
        SJP     crlf
        BCH     again

win:    LDA     (wins)
        INC     A
        STA     (wins)
        LDA     (try)
        CPI     A,#1
        BZR     win1
        ld_y    first           ; on the first try
        SJP     pstr
        BCH     again
win1:   ld_y    click
        SJP     pstr
        LDA     (try)
        LDI     XH,#0
        STA     XL
        SJP     pdecn
        ld_y    tries
        SJP     pstr

again:  ld_y    another         ; "Another safe (Y/N)? "
        SJP     pstr
again1: SJP     getkey
        CPI     A,#CTRLC
        BZS     quit
        ANI     A,#0xDF         ; upper case
        CPI     A,#'Y
        BZS     again2
        CPI     A,#'N
        BZS     again3
        LDI     A,#BEL
        SJP     putc
        BCH     again1
again2: SJP     putc
        SJP     crlf
        JMP     game
again3: SJP     putc
        SJP     crlf

        ; the tally: "Safes cracked: w of g."
        SJP     crlf
        ld_y    tally
        SJP     pstr
        LDA     (wins)
        LDI     XH,#0
        STA     XL
        SJP     pdecn
        ld_y    of
        SJP     pstr
        LDA     (games)
        LDI     XH,#0
        STA     XL
        SJP     pdecn
        LDI     A,#'.
        SJP     putc

quit:   SJP     crlf
        LDA     (oldsp)         ; back to the CCP
        STA     XH
        LDA     (oldsp+1)
        STA     XL
        STX     S
        RTN

; GETLINE: read a try into guess: 4 different digits, or Q alone. Only
; such keys are echoed (others ring the bell); BS or DEL erases, CR
; ends a full try, ^C leaves.
getline:
        LDI     A,#0
        STA     (count)
gl1:    SJP     getkey
        CPI     A,#CTRLC
        BZS     glquit
        CPI     A,#CR
        BZS     glcr
        CPI     A,#BS
        BZS     glbs
        CPI     A,#DEL
        BZS     glbs
        CPI     A,#'a
        BCR     gl2
        ANI     A,#0xDF         ; upper case
gl2:    STA     (key)
        CPI     A,#'Q
        BZR     gl3
        LDA     (count)         ; Q: only as the first key
        BZR     glbell
        BCH     glput
gl3:    LDA     (key)
        CPI     A,#'0
        BCR     glbell
        CPI     A,#'9+1
        BCS     glbell
        LDA     (count)         ; a digit: if there is room
        BZS     glput
        CPI     A,#DIGITS
        BZS     glbell
        LDA     (guess)
        CPI     A,#'Q
        BZS     glbell
        ld_x    guess           ; and if it is not there yet
        LDA     (count)
        STA     UH
gl4:    LDA     (key)
        CPA     (X)
        BZS     glbell
        INC     X
        DEC     UH
        BZR     gl4
glput:  ld_x    guess           ; guess[count] = key, echo it
        LDA     (count)
        ADR     X
        LDA     (key)
        STA     (X)
        SJP     putc
        LDA     (count)
        INC     A
        STA     (count)
        BCH     gl1
glbs:   LDA     (count)
        BZS     glbell
        DEC     A
        STA     (count)
        LDI     A,#BS
        SJP     putc
        SJP     blank
        LDI     A,#BS
        SJP     putc
        BCH     gl1
glcr:   LDA     (count)
        CPI     A,#DIGITS
        BZS     gldone
        CPI     A,#1
        BZR     glbell
        LDA     (guess)
        CPI     A,#'Q
        BZS     gldone
glbell: LDI     A,#BEL
        SJP     putc
        BCH     gl1
gldone: RTN
glquit: SJP     crlf
        JMP     quit

; GETKEY: wait for a key, without echo; return it in A. Without a seed
; from the command tail, each poll stirs the generator. Keeps X, Y, U.
getkey: PSH     X
        PSH     Y
        PSH     U
gk1:    LDA     (hasseed)
        BZR     gk2
        SJP     rand
gk2:    LDI     YL,#0xFF
        bdos    C_RAWIO
        CPI     A,#0
        BZS     gk1
        POP     U
        POP     Y
        POP     X
        RTN

; SCORE: plus = digits of guess at their place in code, minus = digits
; of guess elsewhere in code.
score:  LDI     A,#0
        STA     (plus)
        STA     (minus)
        STA     (i)
        ld_x    guess
sc1:    ld_y    code
        LDI     A,#0
        STA     (j)
sc2:    LDA     (X)
        CPA     (Y)
        BZR     sc4
        LDA     (i)
        CPA     (j)
        BZR     sc3
        LDA     (plus)
        INC     A
        STA     (plus)
        BCH     sc4
sc3:    LDA     (minus)
        INC     A
        STA     (minus)
sc4:    INC     Y
        LDA     (j)
        INC     A
        STA     (j)
        CPI     A,#DIGITS
        BZR     sc2
        INC     X
        LDA     (i)
        INC     A
        STA     (i)
        CPI     A,#DIGITS
        BZR     sc1
        RTN

; NEWCODE: a new combination of 4 different digits (ASCII) in code.
newcode:
        LDI     A,#0
        STA     (count)
nc1:    SJP     rand
        ANI     A,#0x0F
        CPI     A,#10
        BCS     nc1
        ORI     A,#'0
        STA     (digit)
        ld_y    code            ; not one of the digits so far
        LDA     (count)
        BZS     nc3
        STA     UH
nc2:    LDA     (digit)
        CPA     (Y)
        BZS     nc1
        INC     Y
        DEC     UH
        BZR     nc2
nc3:    LDA     (digit)
        STA     (Y)             ; Y = code + count
        LDA     (count)
        INC     A
        STA     (count)
        CPI     A,#DIGITS
        BZR     nc1
        RTN

; RAND: the next state of the xorshift generator (7, 9, 8) in
; seedh:seedl; returns seedl EOR seedh in A. Keeps X, Y, U.
rand:   LDA     (seedh)         ; x ^= x << 7
        SHR                     ; C = bit 0 of the high byte
        LDA     (seedl)
        ROR                     ; A = hi.0, lo.7-1; C = lo.0
        EOR     (seedh)
        STA     (seedh)
        LDI     A,#0
        ROR                     ; A = lo.0 in bit 7
        EOR     (seedl)
        STA     (seedl)
        LDA     (seedh)         ; x ^= x >> 9
        SHR
        EOR     (seedl)
        STA     (seedl)
        EOR     (seedh)         ; x ^= x << 8
        STA     (seedh)
        EOR     (seedl)
        RTN

; MUL10: seed = seed * 10 + digit.
mul10:  SJP     dbl             ; 2x
        LDA     (seedl)
        STA     (tmpl)
        LDA     (seedh)
        STA     (tmph)
        SJP     dbl
        SJP     dbl             ; 8x
        LDA     (seedl)
        REC
        ADC     (tmpl)
        STA     (seedl)
        LDA     (seedh)
        ADC     (tmph)
        STA     (seedh)
        LDA     (seedl)
        REC
        ADC     (digit)
        STA     (seedl)
        LDA     (seedh)
        ADI     A,#0
        STA     (seedh)
        RTN
dbl:    LDA     (seedl)
        SHL
        STA     (seedl)
        LDA     (seedh)
        ROL
        STA     (seedh)
        RTN

        .include "lib.inc"

title:  .db     CR,LF
        .ascii  "CRACK THE SAFE"
        .db     CR,LF,CR,LF
        .ascii  "The safe opens with 4 different digits. You have 10 tries."
        .db     CR,LF
        .ascii  "After each try, the lock clicks:"
        .db     CR,LF
        .ascii  "  +  for a right digit in the right place,"
        .db     CR,LF
        .ascii  "  -  for a right digit in the wrong place."
        .db     CR,LF
        .ascii  "Q gives up, ^C leaves."
        .db     CR,LF,'$
anykey: .db     CR,LF
        .ascii  "Press any key to start.$"
trymsg: .ascii  "Try $"
prompt: .ascii  " ? $"
spaces: .ascii  "    $"
nothing: .ascii "(nothing)$"
giveup: .db     CR,LF
        .ascii  "You walk away. The combination was $"
alarm:  .ascii  "ALARM! The combination was $"
first:  .ascii  "*CLICK* Open on the first try. Lucky!"
        .db     CR,LF,'$
click:  .ascii  "*CLICK* The door swings open, in $"
tries:  .ascii  " tries."
        .db     CR,LF,'$
another: .db    CR,LF
        .ascii  "Another safe (Y/N)? $"
tally:  .ascii  "Safes cracked: $"
of:     .ascii  " of $"

; variables
oldsp:  .ds     2
seedh:  .ds     1
seedl:  .ds     1
hasseed: .ds    1
tmph:   .ds     1
tmpl:   .ds     1
digit:  .ds     1
games:  .ds     1
wins:   .ds     1
try:    .ds     1
count:  .ds     1
key:    .ds     1
plus:   .ds     1
minus:  .ds     1
i:      .ds     1
j:      .ds     1
code:   .ds     DIGITS
guess:  .ds     DIGITS

        .ds     64              ; stack
stktop:
