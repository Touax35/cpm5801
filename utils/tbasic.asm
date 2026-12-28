; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky) (the LH5801 and CP/M port)
;
; TBASIC: Palo Alto Tiny BASIC for CP/M-5801. "TBASIC" or "TBASIC name"
;
; A translation to the LH5801 of Tiny BASIC for the Intel 8080, version
; 2.0, by Li-Chen Wang (Dr. Dobb's Journal, May 1976), modified and
; translated to Intel mnemonics by Roger Rauskolb (Interface Age,
; December 1976), with the fix of CHGSGN by Udo Munk (2019), from
; z80pack/altairsim/roms/tinybasic-2.0.asm. The original carries:
;
;                       @COPYLEFT
;                  ALL WRONGS RESERVED
;
; The interpreter is the same, routine by routine, with the labels of
; the 8080 source, so the two can be read side by side. What changes:
;
; - The I/O goes through the BDOS (function 6) instead of an ACIA. An
;   input line waits for its keys with the CONIN entry of the BIOS.
; - The memory is the TPA: the program text from the end of TBASIC to
;   the variables, the variables, and the stack under the BDOS.
; - Key words, functions and variables may be in lower case.
; - BS deletes a character as well as DEL, and ^U deletes the line as
;   well as '}'. A deleted character is rubbed out (BS, space, BS)
;   instead of echoed as a backslash.
; - The variables A to Z are 0 at the start.
; - New direct commands: BYE goes back to CP/M, SAVE name writes the
;   program to name.BAS (a text file, as LIST shows it) and LOAD name
;   reads one (NEW, then each line as if typed). "TBASIC name" loads
;   name.BAS at the start.
;
; Registers: the 8080 HL is X, DE is Y (the text pointer), BC is U (B is
; UH, C is UL), A is A. The 8080 RST routines are subroutines (TSTC is
; the macro tstc). Data words (line numbers, variables, the internal
; words) keep the 8080 order, low byte first; the stack holds words as
; the LH5801 pushes them, high byte first.
;
; Carry: after a compare or a subtraction the LH5801 sets C when there
; is NO borrow, the opposite of the 8080. COMP sets C when X >= Y.

        .title  tbasic
        .include "cpm.inc"
        .include "util.inc"

        .area   CODE (ABS)
        .org    0x0100

; ------------------------------------------------------------------
; Macros

        .macro  jz      l               ; jump if Z is set
        BZR     .+5
        JMP     l
        .endm
        .macro  jnz     l
        BZS     .+5
        JMP     l
        .endm
        .macro  jcr     l               ; jump if C is clear
        BCS     .+5
        JMP     l
        .endm
        .macro  jcs     l               ; jump if C is set
        BCR     .+5
        JMP     l
        .endm

        .macro  ldxm v                  ; X = (v), changes A
        LDA     (v)
        STA     XL
        LDA     (v+1)
        STA     XH
        .endm
        .macro  stxm v                  ; (v) = X, changes A
        LDA     XL
        STA     (v)
        LDA     XH
        STA     (v+1)
        .endm
        .macro  ldym v                  ; Y = (v), changes A
        LDA     (v)
        STA     YL
        LDA     (v+1)
        STA     YH
        .endm
        .macro  stym v                  ; (v) = Y, changes A
        LDA     YL
        STA     (v)
        LDA     YH
        STA     (v+1)
        .endm

        .macro  cpym    v, ?ne          ; compare Y with (v): Z if equal
        LDA     YH
        CPA     (v+1)
        BZR     ne
        LDA     YL
        CPA     (v)
ne:
        .endm

        .macro  xchg                    ; swap X and Y
        PSH     X
        LDX     Y
        POP     Y
        .endm

        .macro  xthl                    ; swap X and the top of the stack
        LDA     XL
        STA     (xt_l)
        LDA     XH
        STA     (xt_h)
        POP     X
        LDA     (xt_l)                  ; push low byte, then high byte,
        PSH     A                       ; as PSH X does
        LDA     (xt_h)
        PSH     A
        .endm

        .macro  tstx    ?nz             ; Z set if X = 0, changes A
        LDA     XL
        BZR     nz
        LDA     XH
nz:
        .endm

        ; TSTC: skip blanks; if the next character is ch, pass it,
        ; else go to lbl (the text pointer on the character).
        .macro  tstc    ch, lbl, ?m
        SJP     ignblk
        CPI     A,#ch
        BZS     m
        JMP     lbl
m:      INC     Y
        .endm

        ; Table item: the address, high byte first (as .dw puts it)
        ; with bit 7 set.
        .macro  dwa     addr
        .dw     addr+0x8000
        .endm

SPACE   =       0x20
DQUOTE  =       0x22
SQUOTE  =       0x27
STKSIZ  =       0x200           ; stack room under the BDOS
BUFLEN  =       80              ; input buffer

; ------------------------------------------------------------------
; *** START ***

start:  LDI     A,#0xFF
        JMP     init

; *** TSTV ***  Test for a variable. C set: not a variable. C clear:
; X is its address.
tstv:   SJP     ignblk
        SJP     upper
        CPI     A,#0x40         ; below '@'?
        BCS     tv0
        SEC                     ; C: not a variable
        RTN
tv0:    BZR     tv1             ; not "@"
        INC     Y               ; it is the "@" array
        SJP     parn            ; @ should be followed
        LDA     XL              ; by (expr) as its index
        SHL                     ; X = 2 * index
        STA     XL
        LDA     XH
        ROL
        STA     XH
        jcs     qhow            ; is index too big?
        PSH     Y               ; will it overwrite
        xchg                    ; text?
        SJP     size            ; find size of free
        SJP     comp            ; and check that
        jcr     asorry          ; if so, say "SORRY"
        ldxm    varbgn          ; if not get address
        SJP     subde           ; of @(expr) and put it
                                ; in X
        POP     Y
        REC                     ; C flag is cleared
        RTN
tv1:    CPI     A,#'Z+1         ; not @, is it A to Z?
        BCR     tv2
        SEC                     ; if not return C flag
        RTN
tv2:    INC     Y               ; if A through Z
        ANI     A,#0x1F         ; compute address of
        SHL                     ; that variable
        STA     (tv_t)
        ldxm    varbgn          ; and return it in X
        LDA     (tv_t)
        ADR     X
        REC                     ; with C flag cleared
        RTN

; UPPER: A in upper case if it is a lower case letter.
upper:  CPI     A,#'a
        BCR     up1
        CPI     A,#'z+1
        BCS     up1
        ANI     A,#0xDF
up1:    RTN

; *** COMP ***  Compare X with Y: C set if X >= Y, Z set if X = Y.
; A is lost.
comp:   LDA     XH
        CPA     YH
        BZR     1$
        LDA     XL
        CPA     YL
1$:     RTN

; *** IGNBLK ***  Skip the blanks of the text (Y), return the first
; other character in A.
ignblk: LDA     (Y)
        CPI     A,#SPACE
        BZR     1$
        INC     Y
        BCH     ignblk
1$:     RTN

; *** FINISH ***  (jumped to) Check the end of the command, else WHAT?
finish: SJP     fin
        JMP     qwhat

; *** CRLF *** and *** OUTC ***  OUTC prints A if OCSW is on, and a LF
; after a CR. It keeps every register.
crlf:   LDI     A,#CR
outc:   STA     (oc_c)
        LDA     (ocsw)
        BZS     oc3             ; it is off
        PSH     X
        PSH     Y
        PSH     U
        LDA     (oc_c)
        SJP     putch
        LDA     (oc_c)
        CPI     A,#CR           ; was it CR?
        BZR     oc2
        LDI     A,#LF           ; yes, we send LF too
        SJP     putch
oc2:    POP     U
        POP     Y
        POP     X
oc3:    LDA     (oc_c)
        RTN

; *** EXPR ***
expr:   SJP     expr2           ; evaluate an expression
        PSH     X
        JMP     expr1           ; rest of it at expr1

; *** TSTNUM ***  Test if the text is a number. If not, return 0 in UH
; and X. If it is, convert it to binary in X and set UH to the number
; of digits.
tstnum: LDI     XH,#0
        LDI     XL,#0
        LDI     UH,#0
        SJP     ignblk
tn1:    CPI     A,#'0           ; if not, return
        BCS     1$
        RTN
1$:     CPI     A,#'9+1
        BCR     2$
        RTN
2$:     LDA     XH              ; if X > 0FFFH, there is no
        ANI     A,#0xF0         ; room for next digit
        jnz     qhow
        INC     UH              ; UH counts # of digits
        LDA     XL              ; X = 10 * X + (new digit)
        STA     (tn_l)
        LDA     XH
        STA     (tn_h)
        SJP     dblx            ; 2X
        SJP     dblx            ; 4X
        LDA     XL              ; 5X
        REC
        ADC     (tn_l)
        STA     XL
        LDA     XH
        ADC     (tn_h)
        STA     XH
        SJP     dblx            ; 10X
        LDA     (Y)             ; and (digit) is from
        INC     Y               ; stripping the ASCII
        ANI     A,#0x0F         ; code
        ADR     X
        LDA     XH              ; S says overflow
        BII     A,#0x80
        jnz     qhow
        LDA     (Y)             ; do this digit after
        BCH     tn1             ; digit

; DBLX: X = 2 * X
dblx:   LDA     XL
        SHL
        STA     XL
        LDA     XH
        ROL
        STA     XH
        RTN

qhow:   PSH     Y               ; *** ERROR "HOW?" ***
ahow:   ld_y    how
        JMP     error

how:    .ascii  "HOW?"
        .db     CR
ok:     .ascii  "OK"
        .db     CR
what:   .ascii  "WHAT?"
        .db     CR
sorry:  .ascii  "SORRY"
        .db     CR

; ------------------------------------------------------------------
; *** MAIN ***
;
; The main loop collects the Tiny BASIC program and stores it in the
; memory. See the 8080 source for the whole story.

rstart: ldxm    stktop          ; reset the stack
        STX     S
        LDI     A,#0
        STA     (outdev)        ; output to the console
        STA     (loading)       ; no LOAD under way
        SJP     crlf            ; and jump to here
        ld_y    ok              ; Y -> string
        LDI     A,#0
        SJP     prtstg          ; print string until CR
        LDI     A,#<zero        ; literal 0
        STA     (currnt)
        LDI     A,#>zero
        STA     (currnt+1)      ; current -> line # = 0
st2:    LDI     A,#0
        STA     (lopvar)
        STA     (lopvar+1)
        STA     (stkgos)
        STA     (stkgos+1)
st3:    LDI     A,#'>           ; prompt '>' and
        SJP     getln           ; read a line
st3a:   PSH     Y               ; Y -> end of line
        ldym    bufp            ; Y -> beginning of line
        SJP     tstnum          ; test if it is a number
        SJP     ignblk
        POP     U               ; U -> end of line
        tstx                    ; X = value of the # or
        BZR     st3b            ; 0 if no # was found
        LDA     (loading)       ; (LOAD: skip a line with
        jnz     ldnext          ; no number)
        JMP     direct
st3b:   DEC     Y               ; back up Y and save
        LDA     XH              ; value of line # there
        STA     (Y)
        DEC     Y
        LDA     XL
        STA     (Y)
        PSH     U               ; U, Y -> end, begin
        PSH     Y
        LDA     UL
        SEC
        SBC     YL
        PSH     A               ; A = # of bytes in line
        SJP     fndln           ; find this line in save
        PSH     Y               ; area, Y -> save area
        BZR     st4             ; NZ: not found, insert
        PSH     Y               ; Z: found, delete it
        SJP     fndnxt          ; find next line
                                ; Y -> next line
        POP     U               ; U -> line to be deleted
        ldxm    txtunf          ; X -> unfilled save area
        SJP     mvup            ; move up to delete
        LDA     UL              ; txtunf -> unfilled area
        STA     (txtunf)
        LDA     UH
        STA     (txtunf+1)      ; update
st4:    POP     U               ; get ready to insert
        ldxm    txtunf          ; but first check if
        POP     A               ; the length of new line
        PSH     X               ; is 3 (line # and CR)
        CPI     A,#3            ; then do not insert
        BZR     st5
        LDA     (loading)       ; (LOAD: go on reading)
        jnz     ldnext
        JMP     rstart          ; must clear the stack
st5:    ADR     X               ; compute new txtunf
        ldym    varbgn          ; check to see if there
        SJP     comp            ; is enough space
        BCR     st6
        JMP     qsorry          ; sorry, no room for it
st6:    stxm    txtunf          ; ok, update txtunf
        POP     Y               ; Y -> old unfilled area
        SJP     mvdown
        POP     Y               ; Y -> begin, X -> end
        POP     X
        SJP     mvup            ; move new line to save
        LDA     (loading)       ; area
        jnz     ldnext
        JMP     st3

; ------------------------------------------------------------------
; *** NEW *** STOP *** RUN (& FRIENDS) *** & GOTO ***

new:    SJP     endchk          ; *** NEW(CR) ***
        ld_x    txtbgn
        stxm    txtunf

stop:   SJP     endchk          ; *** STOP(CR) ***
        JMP     rstart

run:    SJP     endchk          ; *** RUN(CR) ***
        ld_y    txtbgn          ; first saved line

runnxl: LDI     XH,#0           ; *** RUNNXL ***
        LDI     XL,#0
        SJP     fndlp           ; find whatever line #
        jcs     rstart          ; C: passed txtunf, quit

runtsl: stym    currnt          ; *** RUNTSL ***
        INC     Y               ; bump pass line #
        INC     Y

runsml: SJP     chkio           ; *** RUNSML ***
        ld_x    tab2-1          ; find command in tab2
        JMP     exec            ; and execute it

goto:   SJP     expr            ; *** GOTO EXPR ***
        PSH     Y               ; save for error routine
        SJP     endchk          ; must find a CR
        SJP     fndln           ; find the target line
        jnz     ahow            ; no such line #
        POP     X               ; clear the push Y
        JMP     runtsl          ; go do it

; ------------------------------------------------------------------
; *** LIST *** & PRINT ***

list:   SJP     tstnum          ; test if there is a #
        SJP     endchk          ; if no # we get a 0
        SJP     fndln           ; find this or next line
ls1:    jcs     rstart          ; C: passed txtunf
        SJP     prtln           ; print the line
        SJP     chkio           ; stop if hit control-C
        LDI     XH,#0
        LDI     XL,#0
        SJP     fndlp           ; find next line
        BCH     ls1             ; and loop back

print:  LDI     UL,#6           ; UL = # of spaces
        tstc    0x3B, pr2       ; if null list & ";"
        SJP     crlf            ; give CR-LF and
        JMP     runsml          ; continue same line
pr2:    tstc    CR, pr0         ; if null list (CR)
        SJP     crlf            ; also give CR-LF and
        JMP     runnxl          ; go to next line
pr0:    tstc    0x23, pr1         ; else is it format?
        SJP     expr            ; yes, evaluate expr.
        LDA     XL              ; and save it in UL
        STA     UL
        BCH     pr3             ; look for more to print
pr1:    SJP     qtstg           ; or is it a string?
        BCR     pr8             ; if not, must be expr.
pr3:    tstc    0x2C, pr6       ; if ",", go find next
        SJP     fin             ; in the list.
        BCH     pr0             ; list continues
pr6:    SJP     crlf            ; list ends
        JMP     finish
pr8:    SJP     expr            ; evaluate the expr
        PSH     U
        SJP     prtnum          ; print the value
        POP     U
        BCH     pr3             ; more to print?

; ------------------------------------------------------------------
; *** GOSUB *** & RETURN ***

gosub:  SJP     pusha           ; save the current "FOR"
        SJP     expr            ; parameters
        PSH     Y               ; and text pointer
        SJP     fndln           ; find the target line
        jnz     ahow            ; not there. say "HOW?"
        ldxm    currnt          ; found it, save old
        PSH     X               ; 'currnt' old 'stkgos'
        ldxm    stkgos
        PSH     X
        LDI     A,#0            ; and load new ones
        STA     (lopvar)
        STA     (lopvar+1)
        LDX     S
        stxm    stkgos
        JMP     runtsl          ; then run that line
return: SJP     endchk          ; there must be a CR
        ldxm    stkgos          ; old stack pointer
        tstx                    ; 0 means not exist
        jz      qwhat           ; so, we say: "WHAT?"
        STX     S               ; else, restore it
        POP     X
        stxm    stkgos          ; and the old 'stkgos'
        POP     X
        stxm    currnt          ; and the old 'currnt'
        POP     Y               ; old text pointer
        SJP     popa            ; old "FOR" parameters
        JMP     finish          ; and we are back home

; ------------------------------------------------------------------
; *** FOR *** & NEXT ***

for:    SJP     pusha           ; save the old save area
        SJP     setval          ; set the control var.
        DEC     X               ; X is its address
        stxm    lopvar          ; save that
        ld_x    tab5-1          ; use 'exec' to look
        JMP     exec            ; for the word 'TO'
fr1:    SJP     expr            ; evaluate the limit
        stxm    loplmt          ; save that
        ld_x    tab6-1          ; use 'exec' to look
        JMP     exec            ; for the word 'STEP'
fr2:    SJP     expr            ; found it, get step
        BCH     fr4
fr3:    LDI     XH,#0           ; not found, set to 1
        LDI     XL,#1
fr4:    stxm    lopinc          ; save that too
fr5:    ldxm    currnt          ; save current line #
        stxm    lopln
        stym    loppt           ; and text pointer
        ; Dig into the stack to find 'lopvar'. The top of the stack
        ; is at S+1; each level is 10 bytes, the 'lopvar' word first.
        LDX     S
        INC     X
fr7:    LDA     (X)             ; get that old 'lopvar'
        INC     X
        ORA     (X)
        BZS     fr8             ; 0 says no more in it
        DEC     X
        LDA     (X)             ; high byte (pushed by PSH X)
        CPA     (lopvar+1)      ; same as this one?
        BZR     fr7a
        INC     X
        LDA     (X)             ; the other half?
        DEC     X
        CPA     (lopvar)
        BZS     fr7b
fr7a:   LDI     A,#10
        ADR     X
        BCH     fr7
fr7b:   xchg                    ; yes, found one: Y -> it
        LDX     S               ; the bytes from the top of the
        INC     X               ; stack up to it move up by 10
        STX     U
        LDI     A,#10
        LDX     Y
        ADR     X
        SJP     mvdown          ; and purge 10 bytes
        DEC     X               ; in the stack
        STX     S
fr8:    ldym    loppt           ; job done, restore Y
        JMP     finish          ; and continue

next:   SJP     tstv            ; get address of var.
        jcs     qwhat           ; no variable, "WHAT?"
        stxm    varnxt          ; yes, save it
nx0:    PSH     Y               ; save text pointer
        xchg
        ldxm    lopvar          ; get var. in 'for'
        tstx                    ; 0 says never had one
        jz      awhat           ; so we ask: "WHAT?"
        SJP     comp            ; else we check them
        BZS     nx3             ; ok, they agree
        POP     Y               ; no, let's see
        SJP     popa            ; purge current loop
        ldxm    varnxt          ; and pop one level
        BCH     nx0             ; go check again
nx3:    LDA     (X)             ; come here when agreed
        STA     YL
        INC     X
        LDA     (X)
        STA     YH              ; Y = value of var.
        ldxm    lopinc
        LDA     XL              ; add one step
        REC
        ADC     YL
        STA     XL
        LDA     XH
        ADC     YH
        STA     XH
        BVR     nx4             ; overflow: the loop ends
        POP     Y
        BCH     nx2
nx4:    xchg
        ldxm    lopvar          ; put it back
        LDA     YL
        STA     (X)
        INC     X
        LDA     YH
        STA     (X)
        ldxm    loplmt          ; X -> limit
        LDA     (lopinc+1)
        BII     A,#0x80
        BZS     nx1             ; step > 0
        xchg                    ; step < 0
nx1:    SJP     ckhlde          ; compare with limit
        POP     Y               ; restore text pointer
        BCR     nx2             ; outside limit
        ldxm    lopln           ; within limit, go
        stxm    currnt          ; back to the saved
        ldym    loppt           ; 'currnt' and text
        JMP     finish          ; pointer
nx2:    SJP     popa            ; purge this loop
        JMP     finish

; ------------------------------------------------------------------
; *** REM *** IF *** INPUT *** & LET (& DEFLT) ***

rem:    LDI     XH,#0           ; *** REM ***
        LDI     XL,#0           ; this is like 'IF 0'
        BCH     iff1

iff:    SJP     expr            ; *** IF ***
iff1:   tstx                    ; is the expr.=0?
        jnz     runsml          ; no, continue
        SJP     fndskp          ; yes, skip rest of line
        jcr     runtsl          ; and run the next line
        JMP     rstart          ; if no next, re-start

inperr: ldxm    stkinp          ; *** INPERR ***
        STX     S               ; restore old SP
        POP     X               ; and old 'currnt'
        stxm    currnt
        POP     Y               ; and old text pointer
        POP     Y               ; redo input

input:                          ; *** INPUT ***
ip1:    PSH     Y               ; save in case of error
        SJP     qtstg           ; is next item a string?
        BCR     ip2             ; no
        SJP     tstv            ; yes, but followed by a
        BCR     ip3             ; variable?   yes.
        JMP     ip4             ; no.
ip2:    PSH     Y               ; save for 'prtstg'
        SJP     tstv            ; must be variable now
        jcs     qwhat           ; "WHAT?" it is not?
        LDA     (Y)             ; get ready for 'prtstr'
        STA     UL
        LDI     A,#0
        STA     (Y)
        POP     Y
        SJP     prtstg          ; print string as prompt
        LDA     UL              ; restore text
        DEC     Y
        STA     (Y)
ip3:    PSH     Y               ; save text pointer
        xchg
        ldxm    currnt          ; also save 'currnt'
        PSH     X
        LDI     A,#<negflg      ; a negative number
        STA     (currnt)        ; as a flag
        LDI     A,#>negflg
        STA     (currnt+1)
        LDX     S               ; save SP too
        stxm    stkinp
        PSH     Y               ; old X
        LDI     A,#':           ; print this too
        SJP     getln           ; and get a line
        ldym    bufp            ; points to buffer
        SJP     expr            ; evaluate input
        POP     Y               ; ok, get old X
        xchg
        LDA     YL              ; save value in var.
        STA     (X)
        INC     X
        LDA     YH
        STA     (X)
        POP     X               ; get old 'currnt'
        stxm    currnt
        POP     Y               ; and old text pointer
ip4:    POP     X               ; purge junk in stack
        tstc    0x2C, ip5       ; is next ch. ','?
        JMP     ip1             ; yes, more items.
ip5:    JMP     finish

deflt:  LDA     (Y)             ; ***  DEFLT ***
        CPI     A,#CR           ; empty line is ok
        BZS     lt1             ; else it is 'LET'

let:    SJP     setval          ; *** LET ***
        tstc    0x2C, lt1       ; set value to var.
        BCH     let             ; item by item
lt1:    JMP     finish          ; until finish

; ------------------------------------------------------------------
; *** EXPR ***
;
; <EXPR>::=<EXPR2>
;          <EXPR2><REL.OP.><EXPR2>
; <EXPR2>::=(+ OR -)<EXPR3>(+ OR -<EXPR3>)(....)
; <EXPR3>::=<EXPR4>(* OR /><EXPR4>)(....)
; <EXPR4>::=<VARIABLE>
;           <FUNCTION>
;           (<EXPR>)

expr1:  ld_x    tab8-1          ; lookup rel.op.
        JMP     exec            ; go do it
xp11:   SJP     xp18            ; rel.op.">="
        BCS     xptrue          ; no, return X=0
        RTN
xp12:   SJP     xp18            ; rel.op."#"
        BZR     xptrue          ; false, return X=0
        RTN
xp13:   SJP     xp18            ; rel.op.">"
        BZS     xp13a           ; false
        BCS     xptrue          ; also false, X=0
xp13a:  RTN
xp14:   SJP     xp18            ; rel.op."<="
        BZS     xptrue          ; rel. true, return
        BCR     xptrue
        RTN                     ; else X=0
xp15:   SJP     xp18            ; rel.op."="
        BZS     xptrue          ; false, return X=0
        RTN
xp16:   SJP     xp18            ; rel.op."<"
        BCR     xptrue          ; false, return X=0
        RTN
xptrue: LDI     XL,#1           ; true, return X=1
        RTN
xp17:   POP     X               ; not rel.op
        RTN                     ; return X=<EXPR2>
xp18:   POP     X               ; subroutine for all
        stxm    xs_ret          ; rel.op.'s
        POP     X               ; X = 1st <EXPR2>
        LDA     (xs_ret)        ; reverse top of stack
        PSH     A               ; (low byte, then high byte,
        LDA     (xs_ret+1)      ; as PSH X does)
        PSH     A
        PSH     X
        SJP     expr2           ; get 2nd <EXPR2>
        xchg                    ; value in Y now
        xthl                    ; 1st <EXPR2> in X
        SJP     ckhlde          ; compare 1st with 2nd
        POP     Y               ; restore text pointer
        LDI     XH,#0           ; set X=0 (LDI keeps the flags)
        LDI     XL,#0
        RTN

expr2:  tstc    0x2D, xp21        ; negative sign?
        LDI     XH,#0           ; yes, fake '0-'
        LDI     XL,#0
        BCH     xp26            ; treat like subtract
xp21:   tstc    0x2B, xp22        ; positive sign? ignore
xp22:   SJP     expr3           ; 1st <EXPR3>
xp23:   tstc    0x2B, xp25        ; add?
        PSH     X               ; yes, save value
        SJP     expr3           ; get 2nd <EXPR3>
xp24:   xchg                    ; 2nd in Y
        xthl                    ; 1st in X
        LDA     XL
        REC
        ADC     YL
        STA     XL
        LDA     XH
        ADC     YH
        STA     XH
        POP     Y               ; restore text pointer
        BVR     xp23            ; no overflow
        JMP     qhow            ; else we have overflow
xp25:   tstc    0x2D, xp42        ; subtract?
xp26:   PSH     X               ; yes, save 1st <EXPR3>
        SJP     expr3           ; get 2nd <EXPR3>
        SJP     chgsgn          ; negate
        BCH     xp24            ; and add them

expr3:  SJP     expr4           ; get 1st <EXPR4>
xp31:   tstc    0x2A, xp34        ; multiply?
        PSH     X               ; yes, save 1st
        SJP     expr4           ; and get 2nd <EXPR4>
        LDI     UH,#0           ; clear UH for sign
        SJP     chksgn          ; check sign
        xthl                    ; 1st in X
        SJP     chksgn          ; check sign of 1st
        xchg
        xthl
        LDA     XH              ; is X > 255 ?
        BZS     xp32            ; no
        LDA     YH              ; yes, how about Y
        xchg                    ; put smaller in X
        jnz     ahow            ; also >, will overflow
xp32:   LDA     XL              ; this is dumb
        LDI     XH,#0           ; clear result
        LDI     XL,#0
        STA     (mul_n)         ; add and count
        LDA     (mul_n)
        BZS     xp35
xp33:   SJP     dadd
        jcs     ahow            ; overflow
        LDA     (mul_n)
        DEC     A
        STA     (mul_n)
        BZR     xp33
        BCH     xp35            ; finished
xp34:   tstc    0x2F, xp42        ; divide?
        PSH     X               ; yes, save 1st <EXPR4>
        SJP     expr4           ; and get the second one
        LDI     UH,#0           ; clear UH for sign
        SJP     chksgn          ; check sign of 2nd
        xthl                    ; get 1st in X
        SJP     chksgn          ; check sign of 1st
        xchg
        xthl
        xchg
        LDA     YL              ; divide by 0?
        BZR     xp34a
        LDA     YH
        jz      ahow            ; say "HOW?"
xp34a:  PSH     U               ; else save sign
        SJP     divide          ; use subroutine
        LDX     U               ; result in X now
        POP     U               ; get sign back
xp35:   POP     Y               ; and text pointer
        LDA     XH              ; X must be +
        BII     A,#0x80
        jnz     qhow            ; else it is overflow
        LDA     UH
        BII     A,#0x80
        BZS     xp35a
        SJP     chgsgn          ; change sign if needed
xp35a:  JMP     xp31            ; look for more terms

expr4:  ld_x    tab4-1          ; find function in tab4
        JMP     exec            ; and go do it
xp40:   SJP     tstv            ; no, not a function
        BCS     xp41            ; nor a variable
        LDA     (X)             ; variable
        STA     (xp_t)
        INC     X
        LDA     (X)             ; value in X
        STA     XH
        LDA     (xp_t)
        STA     XL
        RTN
xp41:   SJP     tstnum          ; or is it a number
        LDA     UH              ; # of digit
        BZS     parn
        RTN                     ; ok
parn:   tstc    0x28, xp43
        SJP     expr            ; "(EXPR)"
        tstc    0x29, xp43
xp42:   RTN
xp43:   JMP     qwhat           ; else say: "WHAT?"

rnd:    SJP     parn            ; *** RND(EXPR) ***
        LDA     XH              ; expr must be +
        BII     A,#0x80
        jnz     qhow
        tstx                    ; and non-zero
        jz      qhow
        PSH     Y               ; save both
        PSH     X
        ldxm    ranpnt          ; get memory as random
        ld_y    lstrom          ; number
        SJP     comp
        BCR     ra1             ; wrap around if last
        ld_x    start
ra1:    LDA     (X)
        STA     YL
        INC     X
        LDA     (X)
        STA     YH
        stxm    ranpnt
        POP     X
        xchg
        PSH     U
        SJP     divide          ; RND(N)=MOD(M,N)+1
        POP     U
        POP     Y
        INC     X
        RTN

abs:    SJP     parn            ; *** ABS(EXPR) ***
        DEC     Y
        SJP     chksgn          ; check sign
        INC     Y
        RTN

fsize:  SJP     size            ; *** SIZE *** (the function)
        LDA     XH              ; 32767 at most: the free memory
        BII     A,#0x80         ; of CP/M is larger than the
        BZS     fs1             ; numbers of TBI
        LDI     XH,#0x7F
        LDI     XL,#0xFF
fs1:    RTN

size:   PSH     Y               ; *** SIZE ***
        ldym    txtunf          ; get the number of free
        ldxm    varbgn          ; bytes between 'txtunf'
        SJP     subde           ; and 'varbgn'
        POP     Y
        RTN

; ------------------------------------------------------------------
; *** DIVIDE *** SUBDE *** CHKSGN *** CHGSGN *** & CKHLDE ***
;
; DIVIDE divides X by Y, result in U, remainder in X.
; SUBDE subtracts Y from X (C clear on a borrow). DADD adds Y to X.
; CHKSGN checks the sign of X. If +, no change. If -, change sign and
; flip the sign of UH.
; CHGSGN changes the sign of X and of UH unconditionally (not of 0).
; CKHLDE checks the sign of X and Y. If different, X and Y are
; interchanged. If same sign, not interchanged. Either case, X and Y
; are then compared to set the flags.

divide: PSH     X               ; *** DIVIDE ***
        LDA     XH              ; divide XH by Y
        STA     XL
        LDI     XH,#0
        SJP     dv1
        LDA     UL              ; save result in UH
        STA     UH
        LDA     XL              ; (reminder+XL)/Y
        STA     (dv_t)
        POP     X
        LDA     (dv_t)
        STA     XH
dv1:    LDI     UL,#0xFF        ; result in UL
dv2:    INC     UL              ; dumb routine
        SJP     subde           ; divide by subtract
        BCS     dv2             ; and count
        BCH     dadd

subde:  LDA     XL              ; *** SUBDE ***
        SEC                     ; subtract Y from
        SBC     YL              ; X
        STA     XL
        LDA     XH
        SBC     YH
        STA     XH
        RTN

dadd:   LDA     XL              ; *** DADD ***
        REC
        ADC     YL
        STA     XL
        LDA     XH
        ADC     YH
        STA     XH
        RTN

chksgn: LDA     XH              ; *** CHKSGN ***
        BII     A,#0x80         ; check sign of X
        BZR     chgsgn          ; if -, change sign
        RTN

chgsgn: tstx                    ; *** CHGSGN ***
        BZS     cg9             ; not on zero value
        LDA     XH
        STA     (cg_t)
        LDI     A,#0            ; change sign of X
        SEC
        SBC     XL
        STA     XL
        LDI     A,#0
        SBC     XH
        STA     XH
        EOR     (cg_t)
        BII     A,#0x80
        jz      qhow
        LDA     UH              ; and also flip UH
        EAI     #0x80
        STA     UH
cg9:    RTN

ckhlde: LDA     YH
        STA     (ck_t)
        LDA     XH
        EOR     (ck_t)          ; same sign?
        BII     A,#0x80
        BZS     ck1             ; yes, compare
        xchg                    ; no, xch and comp
ck1:    JMP     comp

; ------------------------------------------------------------------
; *** SETVAL *** FIN *** ENDCHK *** & ERROR (& FRIENDS) ***

setval: SJP     tstv            ; *** SETVAL ***
        jcs     qwhat           ; "WHAT?" no variable
        PSH     X               ; save address of var.
        tstc    0x3D, sv1         ; pass "=" sign
        SJP     expr            ; evaluate expr.
        STX     U               ; value is in U now
        POP     X               ; get address
        LDA     UL              ; save value
        STA     (X)
        INC     X
        LDA     UH
        STA     (X)
        RTN
sv1:    JMP     qwhat           ; no "=" sign

fin:    tstc    0x3B, fi1       ; *** FIN ***
        POP     X               ; ";", purge ret. addr.
        JMP     runsml          ; continue same line
fi1:    tstc    CR, fi2         ; not ";", is it CR?
        POP     X               ; yes, purge ret. addr.
        JMP     runnxl          ; run next line
fi2:    RTN                     ; else return to caller

endchk: SJP     ignblk          ; *** ENDCHK ***
        CPI     A,#CR           ; end with CR?
        BZR     qwhat
        RTN                     ; ok, else say: "WHAT?"

qwhat:  PSH     Y               ; *** QWHAT ***
awhat:  ld_y    what            ; *** AWHAT ***
error:  LDI     A,#0            ; *** ERROR ***
        STA     (outdev)        ; (the console, and no LOAD)
        STA     (loading)
        SJP     prtstg          ; print 'WHAT?', 'HOW?'
        POP     Y               ; or 'SORRY'
        LDA     (Y)             ; save the character
        PSH     A               ; at where old Y ->
        LDI     A,#0            ; and put a 0 there
        STA     (Y)
        ldxm    currnt          ; get current line #
        LDA     (X)             ; check the value
        INC     X
        ORA     (X)
        jz      rstart          ; if zero, just restart
        LDA     (X)             ; if negative,
        BII     A,#0x80
        jnz     inperr          ; redo input
        DEC     X
        STX     Y               ; Y -> the line
        SJP     prtln           ; else print the line
        DEC     Y               ; upto where the 0 is
        POP     A               ; restore the character
        STA     (Y)
        LDI     A,#'?           ; print a "?"
        SJP     outc
        LDI     A,#0            ; and the rest of the
        SJP     prtstg          ; line
        JMP     rstart          ; then restart

qsorry: PSH     Y               ; *** QSORRY ***
asorry: ld_y    sorry           ; *** ASORRY ***
        BCH     error

; ------------------------------------------------------------------
; *** GETLN *** FNDLN (& FRIENDS) ***
;
; GETLN reads an input line into 'buffer'. It first prompts the
; character in A, then it fills the buffer and echoes. It ignores LF's
; and nulls. DEL or BS deletes the last character (if there is one),
; '}' or ^U deletes the whole line. CR ends the line: Y points after it.
;
; FNDLN finds a line with a given line # (in X) in the text save area.
; Y is the text pointer. If the line is found, Y points to the
; beginning of that line (the low byte of the line #), and the flags
; are C clear and Z. If that line is not there and a line with a higher
; line # is found, Y points to there and the flags are C clear and NZ.
; If we reached the end of text save area and cannot find the line,
; the flags are C set and NZ (the C of the 8080 code).
; FNDLP starts with Y. FNDNXT bumps Y by 2, finds a CR and then starts
; the search. FNDSKP finds a CR from Y, and then starts the search.

getln:  SJP     outc            ; *** GETLN ***
        ldym    bufp            ; prompt and init.
gl1:    SJP     getch           ; wait for a key
        CPI     A,#0x7F         ; delete last character?
        BZS     gl3             ; yes
        CPI     A,#0x08
        BZS     gl3
        CPI     A,#0x15         ; ^U: delete the line
        BZS     gl4
        SJP     outc            ; input, echo back
        CPI     A,#LF           ; ignore LF
        BZS     gl1
        CPI     A,#0x7D         ; delete the whole line?
        BZS     gl4             ; yes
        STA     (Y)             ; else save input
        INC     Y               ; and bump pointer
        CPI     A,#CR           ; was it CR?
        BZR     gl2
        RTN                     ; yes, end of line
gl2:    cpym    bufe            ; else more free room?
        jnz     gl1             ; yes, get next input
gl3:    cpym    bufp            ; delete last character
        jz      gl1             ; but do we have any?
gl3a:   DEC     Y               ; yes, back up pointer
        LDI     A,#0x08         ; and rub it out
        SJP     outc
        LDI     A,#SPACE
        SJP     outc
        LDI     A,#0x08
        SJP     outc
        BCH     gl1             ; go get next input
gl4:    SJP     crlf            ; redo entire line
        LDI     A,#'^           ; CR, LF and up-arrow
        BCH     getln

fndln:  LDA     XH              ; *** FNDLN ***
        BII     A,#0x80         ; check sign of X
        jnz     qhow            ; it cannot be -
        ld_y    txtbgn          ; init text pointer

fndlp:                          ; *** FNDLP ***
fl1:    PSH     X               ; save line #
        ldxm    txtunf          ; check if we passed end
        DEC     X
        SJP     comp
        POP     X               ; get line # back
        BCS     fl1a
        SEC                     ; C, NZ: passed end
        RTN
fl1a:   LDA     (Y)             ; we did not, get byte 1
        SEC                     ; is this the line?
        SBC     XL              ; compare low order
        STA     (fl_t)
        INC     Y
        LDA     (Y)             ; get byte 2
        SBC     XH              ; compare high order
        BCR     fl2             ; no, not there yet
        DEC     Y               ; else we either found
        ORA     (fl_t)          ; it, or it is not there
        REC
        RTN                     ; NC,Z: found, NC,NZ: no

fndnxt:                         ; *** FNDNXT ***
        INC     Y               ; find next line
fl2:    INC     Y               ; just passed byte 1 & 2

fndskp: LDA     (Y)             ; *** FNDSKP ***
        CPI     A,#CR           ; try to find CR
        BZR     fl2             ; keep looking
        INC     Y               ; found CR, skip over
        BCH     fl1             ; check if end of text

; ------------------------------------------------------------------
; *** PRTSTG *** QTSTG *** PRTNUM *** & PRTLN ***
;
; PRTSTG prints a string pointed by Y. It stops printing and returns
; when either a CR is printed or when the next byte is the same as
; what was in A (given by the caller).
;
; QTSTG looks for a back-arrow, single quote, or double quote. If none
; of these, it returns with C clear. If back-arrow, it outputs a CR
; without a LF. If single or double quote, it prints the string in the
; quote and demands a matching unquote. After the printing it returns
; with C set (the 8080 code skips 3 bytes of the caller instead).
;
; PRTNUM prints the number in X. Leading blanks are added if needed to
; pad the number of spaces to the number in UL. However, if the number
; of digits is larger than the # in UL, all digits are printed anyway.
; Negative sign is also printed and counted in, positive sign is not.
;
; PRTLN prints a saved text line with line # and all.

prtstg: STA     (ps_stop)       ; *** PRTSTG ***
ps1:    LDA     (Y)             ; get a character
        INC     Y               ; bump pointer
        CPA     (ps_stop)       ; same as old A?
        BZS     ps2             ; yes, return
        SJP     outc            ; else print it
        CPI     A,#CR           ; was it a CR?
        BZR     ps1             ; no, next
ps2:    RTN                     ; yes, return

qtstg:  tstc    DQUOTE, qt3     ; *** QTSTG ***
        LDI     A,#DQUOTE       ; it is a "
qt1:    SJP     prtstg          ; print until another
        CPI     A,#CR           ; was last one a CR?
        BZR     qt2
        POP     X               ; return address
        JMP     runnxl          ; was CR, run next line
qt2:    SEC                     ; skip on return
        RTN
qt3:    tstc    SQUOTE, qt4     ; is it a '?
        LDI     A,#SQUOTE       ; yes, do the same
        BCH     qt1             ; as in "
qt4:    tstc    0x5F, qt5         ; is it back-arrow?
        LDI     A,#0x8D         ; yes, CR without LF
        SJP     outc            ; do it twice to give
        SJP     outc            ; TTY enough time
        BCH     qt2
qt5:    REC                     ; none of above
        RTN

prtnum: LDI     UH,#0           ; *** PRTNUM ***
        LDA     XH              ; check sign
        BII     A,#0x80
        BZS     pn1             ; no sign
        SJP     chgsgn
        LDI     UH,#'-          ; UH = sign
        DEC     UL              ; '-' takes space
pn1:    PSH     Y               ; save
        LDI     YH,#0
        LDI     YL,#10          ; decimal
        PSH     Y               ; save as a flag
        DEC     UL              ; UL = spaces
        PSH     U               ; save sign & space
pn2:    SJP     divide          ; divide X by 10
        LDA     UL              ; result 0?
        BZR     pn2a
        LDA     UH
        BZS     pn3             ; yes, we got all
pn2a:   xthl                    ; no, save remainder
        DEC     XL              ; and count space
        PSH     X               ; X is old U
        LDX     U               ; move result to X
        BCH     pn2             ; and divide by 10
pn3:    POP     U               ; we got all digits in
pn4:    DEC     UL              ; the stack
        LDA     UL              ; look at space count
        BII     A,#0x80
        BZR     pn5             ; no leading blanks
        LDI     A,#SPACE        ; leading blanks
        SJP     outc
        BCH     pn4             ; more?
pn5:    LDA     UH              ; print sign
        BZS     pn5a
        SJP     outc
pn5a:   LDA     XL              ; last remainder in YL
        STA     YL
pn6:    LDA     YL              ; check digit in YL
        CPI     A,#10           ; 10 is flag for no more
        POP     Y
        BZS     pn7             ; if so, return
        ORI     A,#'0           ; else convert to ASCII
        SJP     outc            ; and print the digit
        BCH     pn6             ; go back for more
pn7:    RTN

prtln:  LDA     (Y)             ; *** PRTLN ***
        STA     XL              ; low order line #
        INC     Y
        LDA     (Y)             ; high order
        STA     XH
        INC     Y
        LDI     UL,#4           ; print 4 digit line #
        SJP     prtnum
        LDI     A,#SPACE        ; followed by a blank
        SJP     outc
        LDI     A,#0            ; and then the next
        JMP     prtstg

; ------------------------------------------------------------------
; *** MVUP *** MVDOWN *** POPA *** & PUSHA ***
;
; MVUP moves a block up from where Y -> to where U -> until Y = X.
; MVDOWN moves a block down from where Y -> to where X -> until Y = U.
; POPA restores the 'for' loop variable save area from the stack.
; PUSHA stacks the 'for' loop variable save area into the stack.

mvup:   SJP     comp            ; *** MVUP ***
        BZS     mu9             ; Y = X, return
        LIN     Y               ; get one byte
        SIN     U               ; move it
        BCH     mvup            ; until done
mu9:    RTN

mvdown: LDA     UH              ; *** MVDOWN ***
        CPA     YH              ; test if Y = U
        BZR     md1             ; no, go move
        LDA     UL              ; maybe, other byte?
        CPA     YL
        BZS     md9             ; yes, return
md1:    DEC     Y               ; else move a byte
        DEC     X               ; but first decrease
        LDA     (Y)             ; both pointers and
        STA     (X)             ; then do it
        BCH     mvdown          ; loop back
md9:    RTN

popa:   POP     U               ; U = return addr.
        POP     X               ; restore lopvar, but
        stxm    lopvar          ; =0 means no more
        tstx
        BZS     pp1             ; yep, go return
        POP     X               ; nop, restore others
        stxm    lopinc
        POP     X
        stxm    loplmt
        POP     X
        stxm    lopln
        POP     X
        stxm    loppt
pp1:    PSH     U               ; U = return addr.
        RTN

pusha:  POP     U               ; U = return address
        LDX     S               ; is stack near the top?
        LDA     XH
        CPA     (stklmt+1)
        BZR     pa1
        LDA     XL
        CPA     (stklmt)
pa1:    jcr     qsorry          ; yes, sorry for that
        ldxm    lopvar          ; else save loop var's
        tstx                    ; but if lopvar is 0
        BZS     pu1             ; that will be all
        ldxm    loppt           ; else, more to save
        PSH     X
        ldxm    lopln
        PSH     X
        ldxm    loplmt
        PSH     X
        ldxm    lopinc
        PSH     X
        ldxm    lopvar
pu1:    PSH     X
        PSH     U               ; U = return addr.
        RTN

; ------------------------------------------------------------------
; *** OUTC *** & CHKIO ***  (the CP/M part)
;
; PUTCH sends A to the console (BDOS function 6), or to the file of
; SAVE. CHKIO checks the input. If no input, it returns with Z set. If
; there is input, Z is clear and the byte is in A. However, if the
; input is a control-O, OCSW is complemented, and Z is returned. If a
; control-C is read, CHKIO restarts TBI and does not return. CHKIO
; keeps X, Y and U.

putch:  ANI     A,#0x7F
        STA     YL
        LDA     (outdev)
        jnz     fputc
        LDI     YH,#0
        bdos    C_RAWIO
        RTN

chkio:  PSH     X               ; *** CHKIO ***
        PSH     Y
        PSH     U
ci0:    LDI     YH,#0
        LDI     YL,#0xFF        ; console input, no wait
        bdos    C_RAWIO
        ANI     A,#0x7F         ; mask bit 7 off
        BZS     ci9             ; not ready, return "Z"
        CPI     A,#0x0F         ; is it control-O?
        BZR     ci1             ; no, more checking
        LDA     (ocsw)          ; control-O flips ocsw
        EAI     #0xFF           ; on to off, off to on
        STA     (ocsw)
        BCH     ci0             ; get another input
ci1:    CPI     A,#0x03         ; is it control-C?
        jz      rstart          ; yes, restart TBI
ci9:    POP     U               ; no, return "NZ"
        POP     Y
        POP     X
        RTN

; GETCH: wait for a key (BIOS CONIN, as the BDOS has no input without
; echo that waits), and handle control-O and control-C as CHKIO does.
; It keeps X, Y and U, and returns the key in A.
getch:  PSH     X
        PSH     Y
        PSH     U
gc0:    LDA     (WBOOTV+1)      ; the BIOS jump table: WBOOT is
        STA     XH              ; at 0001H, CONIN 6 bytes further
        LDA     (WBOOTV+2)
        STA     XL
        LDI     A,#6
        ADR     X
        ld_y    gc1             ; call it
        PSH     Y
        STX     P
gc1:    ANI     A,#0x7F         ; mask bit 7 off
        BZS     gc0             ; ignore nulls
        CPI     A,#0x0F         ; is it control-O?
        BZR     gc2
        LDA     (ocsw)          ; control-O flips ocsw
        EAI     #0xFF
        STA     (ocsw)
        BCH     gc0
gc2:    CPI     A,#0x03         ; is it control-C?
        jz      rstart          ; yes, restart TBI
        JMP     ci9

msg1:   .ascii  "TINY BASIC"
        .db     CR

; *** INIT ***  The memory: the stack under the BDOS (whose page is
; at 0006H), the variables under the stack, the text from txtbgn up to
; the variables.
init:   STA     (ocsw)
        LDA     (BDOSV+1)       ; the page of the BDOS
        DEC     A
        STA     XH              ; the stack starts under it:
        LDI     XL,#0xFF        ; S = stktop
        stxm    stktop
        LDI     A,#0
        STA     (outdev)
        STA     (loading)
        LDA     XH              ; top limit for stack
        SEC
        SBI     A,#>STKSIZ
        STA     XH
        stxm    stklmt
        DEC     X               ; the input buffer under it
        stxm    bufe
        LDA     XL
        SEC
        SBI     A,#BUFLEN
        STA     XL
        LDA     XH
        SBI     A,#0
        STA     XH
        stxm    bufp
        LDA     XL              ; the variables: 'varbgn' and
        SEC                     ; 26 words above it
        SBI     A,#56
        STA     XL
        LDA     XH
        SBI     A,#0
        STA     XH
        stxm    varbgn          ; the text ends there
        LDI     A,#0            ; the variables A to Z start
        LDI     UL,#55          ; at 0 (the 8080 version leaves
iv1:    SIN     X               ; them as the memory was)
        LOP     .+2-iv1
        ldxm    stktop
        STX     S
        SJP     crlf
        ld_y    msg1
        LDI     A,#0
        SJP     prtstg
        ld_x    start
        stxm    ranpnt
        ld_x    txtbgn
        stxm    txtunf
        LDI     A,#<zero        ; a direct command (for ERROR)
        STA     (currnt)
        LDI     A,#>zero
        STA     (currnt+1)
        LDA     (FCB+1)         ; "TBASIC name": load it
        CPI     A,#SPACE
        jz      rstart
        ld_x    FCB
        SJP     setfcb
        JMP     ldfile

; ------------------------------------------------------------------
; *** TABLES *** DIRECT *** & EXEC ***
;
; A '.' in the string will terminate the test and the partial match
; will be considered as a match. E.g., 'P.', 'PR.', 'PRI.', 'PRIN.',
; or 'PRINT' will all match 'PRINT'.
;
; Each item is a string of characters with bit 7 set to 0 and a jump
; address stored hi-low with bit 7 of the high byte set to 1. End of
; table is an item with a jump address only.

tab1:                           ; direct commands
        .ascii  "LIST"
        dwa     list
        .ascii  "RUN"
        dwa     run
        .ascii  "NEW"
        dwa     new
        .ascii  "BYE"
        dwa     bye
        .ascii  "SAVE"
        dwa     save
        .ascii  "LOAD"
        dwa     load

tab2:                           ; direct/statement
        .ascii  "NEXT"
        dwa     next
        .ascii  "LET"
        dwa     let
        .ascii  "IF"
        dwa     iff
        .ascii  "GOTO"
        dwa     goto
        .ascii  "GOSUB"
        dwa     gosub
        .ascii  "RETURN"
        dwa     return
        .ascii  "REM"
        dwa     rem
        .ascii  "FOR"
        dwa     for
        .ascii  "INPUT"
        dwa     input
        .ascii  "PRINT"
        dwa     print
        .ascii  "STOP"
        dwa     stop
        dwa     deflt

tab4:                           ; functions
        .ascii  "RND"
        dwa     rnd
        .ascii  "ABS"
        dwa     abs
        .ascii  "SIZE"
        dwa     fsize
        dwa     xp40

tab5:                           ; "TO" in "FOR"
        .ascii  "TO"
        dwa     fr1
        dwa     qwhat

tab6:                           ; "STEP" in "FOR"
        .ascii  "STEP"
        dwa     fr2
        dwa     fr3

tab8:                           ; relation operators
        .ascii  ">="
        dwa     xp11
        .ascii  "#"
        dwa     xp12
        .ascii  ">"
        dwa     xp13
        .ascii  "="
        dwa     xp15
        .ascii  "<="
        dwa     xp14
        .ascii  "<"
        dwa     xp16
        dwa     xp17

direct: ld_x    tab1-1          ; *** DIRECT ***

exec:                           ; *** EXEC ***
ex0:    SJP     ignblk          ; ignore leading blanks
        PSH     Y               ; save pointer
ex1:    LDA     (Y)             ; if found '.' in string
        INC     Y               ; before any mismatch
        CPI     A,#'.           ; we declare a match
        BZS     ex3
        SJP     upper
        INC     X               ; X -> table
        CPA     (X)             ; if match, test next
        BZS     ex1
        LDI     A,#0x7F         ; else see if bit 7
        DEC     Y               ; of table is set, which
        CPA     (X)             ; is the jump addr. (hi)
        BCR     ex5             ; C clear: yes, matched
ex2:    INC     X               ; no, find jump addr.
        CPA     (X)
        BCS     ex2
        INC     X               ; bump to next tab. item
        POP     Y               ; restore string pointer
        BCH     ex0             ; test against next item
ex3:    LDI     A,#0x7F         ; partial match, find
ex4:    INC     X               ; jump addr., which is
        CPA     (X)             ; flagged by bit 7
        BCS     ex4
ex5:    POP     A               ; clean up the garbage
        POP     A               ; (the saved Y)
        LDA     (X)             ; load X with the jump
        ANI     A,#0x7F         ; address from the table
        STA     (ex_t)          ; mask off bit 7
        INC     X
        LDA     (X)
        STA     XL
        LDA     (ex_t)
        STA     XH
        STX     P               ; and we go do it

; ------------------------------------------------------------------
; *** BYE *** SAVE *** LOAD ***  (CP/M commands, not in the 8080 code)
;
; SAVE name writes the program to name.BAS as LIST prints it. LOAD name
; does NEW and reads name.BAS, each line as if it were typed: CR, LF or
; CR LF end a line, empty lines and lines without a number are skipped. The name
; may have a drive and a type: B:GAME.TXT.

bye:    SJP     endchk          ; *** BYE ***
        JMP     WBOOTV          ; back to CP/M

save:   SJP     getfn           ; *** SAVE name ***
        SJP     endchk
        ld_y    fcb
        bdos    F_DELETE
        ld_y    fcb
        bdos    F_MAKE
        CPI     A,#0xFF
        BZR     sv2
sv1e:   PSH     Y
        JMP     asorry          ; no directory space
sv2:    LDI     A,#0
        STA     (fidx)
        STA     (fcb+32)
        LDI     A,#1            ; LIST into the file
        STA     (outdev)
        ld_y    txtbgn
sv3:    PSH     Y               ; end of the text?
        ldxm    txtunf
        DEC     X
        SJP     comp
        POP     Y
        BCR     sv4
        SJP     prtln
        BCH     sv3
sv4:    LDA     (fidx)          ; fill the last record
        BZS     sv5             ; with ^Z
        LDI     A,#EOF
        SJP     fputc1
        BCH     sv4
sv5:    LDI     A,#0
        STA     (outdev)
        ld_y    fcb
        bdos    F_CLOSE
        CPI     A,#0xFF
        BZS     sv1e
        JMP     rstart

; FPUTC: put YL in the record buffer, and write the record when it is
; full. FPUTC1 takes the character in A.
fputc:  LDA     YL
fputc1: PSH     A
        ld_x    TBUFF
        LDA     (fidx)
        ADR     X
        POP     A
        STA     (X)
        LDA     (fidx)
        INC     A
        STA     (fidx)
        CPI     A,#128
        BZR     fp9
        LDI     A,#0
        STA     (fidx)
        ld_y    fcb
        bdos    F_WRITE
        CPI     A,#0
        BZS     fp9
        LDI     A,#0            ; disk full
        STA     (outdev)
        PSH     Y
        JMP     asorry
fp9:    RTN

load:   SJP     getfn           ; *** LOAD name ***
        SJP     endchk
ldfile: ld_y    fcb             ; (from INIT too)
        bdos    F_OPEN
        CPI     A,#0xFF
        BZR     ld1
        PSH     Y
        JMP     ahow            ; no such file
ld1:    LDI     A,#0
        STA     (fcb+32)
        LDI     A,#128
        STA     (fidx)          ; no record read yet
        ld_x    txtbgn          ; NEW
        stxm    txtunf
        LDI     A,#1
        STA     (loading)

; LDNEXT: read the next line into 'buffer', and enter it at ST3A.
ldnext: ldxm    stktop          ; a clean stack
        STX     S
        ldym    bufp
        LDI     A,#0
        STA     (ln_n)          ; characters in the line
ln1:    SJP     fgetc
        CPI     A,#EOF          ; end of the file
        BZR     ln1b
        LDA     (ln_n)          ; a last line without its CR?
        jz      rstart          ; no: done (loading is cleared)
        LDI     A,#CR           ; yes: end it
ln1b:   CPI     A,#LF           ; LF ends a line as CR does: the
        BZR     ln1c            ; LF of CR LF gives an empty line,
        LDI     A,#CR           ; and a file with LF only (from
ln1c:   STA     (Y)             ; Linux) loads too
        CPI     A,#CR
        BZS     ln2
        LDA     (ln_n)          ; room for more?
        CPI     A,#BUFLEN-1
        BZS     ln1             ; no: the rest is lost
        INC     A
        STA     (ln_n)
        INC     Y
        BCH     ln1
ln2:    INC     Y               ; Y after the CR
        LDA     (ln_n)          ; an empty line?
        BZS     ldnext
        JMP     st3a

; FGETC: A = the next character of the file, EOF at its end.
fgetc:  PSH     Y
        LDA     (fidx)
        CPI     A,#128
        BZR     fg1
        ld_y    fcb
        bdos    F_READ
        CPI     A,#0
        BZS     fg0
        POP     Y
        LDI     A,#EOF
        RTN
fg0:    LDI     A,#0
        STA     (fidx)
fg1:    ld_x    TBUFF
        LDA     (fidx)
        ADR     X
        INC     A
        STA     (fidx)
        LDA     (X)
        POP     Y
        RTN

; GETFN: parse the file name at Y into 'fcb' (a drive, a name of up to
; 8 characters, a type of up to 3, BAS if none). WHAT? if there is no
; name.
getfn:  SJP     ignblk
        ld_x    fcb
        LDI     A,#0
        SIN     X               ; the default drive
        LDI     UL,#10          ; blank the name and type
        LDI     A,#SPACE
gf1:    SIN     X
        LOP     .+2-gf1
        LDI     UL,#23          ; and zero the rest
        LDI     A,#0
gf2:    SIN     X
        LOP     .+2-gf2
        INC     Y               ; a drive: "d:"
        LDA     (Y)
        DEC     Y
        CPI     A,#':
        BZR     gf3
        LDA     (Y)
        SJP     upper
        SEC
        SBI     A,#'A-1
        STA     (fcb)
        INC     Y
        INC     Y
gf3:    ld_x    fcb+1           ; the name
        LDI     UL,#8
        SJP     gfpart
        LDA     (fcb+1)
        CPI     A,#SPACE
        jz      qwhat           ; no name
        LDA     (Y)
        CPI     A,#'.
        BZR     gf4
        INC     Y
        ld_x    fcb+9           ; the type
        LDI     UL,#3
        SJP     gfpart
        RTN
gf4:    ld_x    fcb+9           ; no type: BAS
        LDI     A,#'B
        SIN     X
        LDI     A,#'A
        SIN     X
        LDI     A,#'S
        SIN     X
        RTN

; GFPART: copy up to UL characters of a name from Y to X, upper case;
; skip the rest. It stops at a blank, '.', ':', ';', ',', CR.
gfpart: LDA     (Y)
        CPI     A,#SPACE+1
        BCR     gp9
        CPI     A,#'.
        BZS     gp9
        CPI     A,#':
        BZS     gp9
        CPI     A,#0x3B
        BZS     gp9
        CPI     A,#0x2C
        BZS     gp9
        INC     Y
        SJP     upper
        PSH     A
        LDA     UL
        BZS     gp1             ; full: skip it
        POP     A
        SIN     X
        DEC     UL
        BCH     gfpart
gp1:    POP     A
        BCH     gfpart
gp9:    RTN

; SETFCB: copy the default FCB (the name of the command tail) at X
; into 'fcb', with the type BAS if it has none.
setfcb: ld_y    fcb
        LDI     UL,#11
sf1:    LIN     X
        SIN     Y
        LOP     .+2-sf1
        LDI     A,#0
        LDI     UL,#23
sf2:    SIN     Y
        LOP     .+2-sf2
        LDA     (fcb+9)
        CPI     A,#SPACE
        BZR     sf3
        ld_x    fcb+9
        LDI     A,#'B
        SIN     X
        LDI     A,#'A
        SIN     X
        LDI     A,#'S
        SIN     X
sf3:    RTN

lstrom:                         ; all above is code (RND reads it)

; ------------------------------------------------------------------
; Data

zero:   .db     0, 0            ; 'currnt' -> 0: a direct command
negflg: .db     0, 0x80         ; 'currnt' -> negative: INPUT

ocsw:   .ds     1               ; switch for output
outdev: .ds     1               ; 0: console, 1: the file of SAVE
loading: .ds    1               ; 1: LOAD under way
currnt: .ds     2               ; points to current line
stkgos: .ds     2               ; saves SP in 'gosub'
varnxt: .ds     2               ; temp storage
stkinp: .ds     2               ; saves SP in 'input'
lopvar: .ds     2               ; 'for' loop save area
lopinc: .ds     2               ; increment
loplmt: .ds     2               ; limit
lopln:  .ds     2               ; line number
loppt:  .ds     2               ; text pointer
ranpnt: .ds     2               ; random number pointer
txtunf: .ds     2               ; -> unfilled text area
varbgn: .ds     2               ; variable @(0), end of the text area
stklmt: .ds     2               ; top limit for stack
stktop: .ds     2               ; S at the start (the stack is under it)
xt_l:   .ds     1               ; temporaries
xt_h:   .ds     1
xs_ret: .ds     2
tv_t:   .ds     1
tn_l:   .ds     1
tn_h:   .ds     1
xp_t:   .ds     1
ps_stop: .ds    1
oc_c:   .ds     1
dv_t:   .ds     1
cg_t:   .ds     1
ck_t:   .ds     1
fl_t:   .ds     1
mul_n:  .ds     1
ex_t:   .ds     1
it_t:   .ds     1
fidx:   .ds     1               ; index in the record of LOAD/SAVE
ln_n:   .ds     1               ; characters of the line of LOAD
bufp:   .ds     2               ; input buffer
bufe:   .ds     2               ; buffer ends
fcb:    .ds     36              ; the file of LOAD and SAVE
txtbgn:                         ; text save area begins
