; TAIL.ASM: show what the CCP gives a program. "TAIL any words"
; The CCP puts the command tail at 0080H (a length byte, then the text,
; in upper case) and the first two file names in the FCBs at 005CH and
; 006CH. This program prints the tail, then the first name.
BDOS    EQU     0005H
CONOUT  EQU     2
PRINT   EQU     9
FCB     EQU     005CH
TBUFF   EQU     0080H

        ORG     100H
start:  LDI     YH,#>m_tail
        LDI     YL,#<m_tail
        SJP     pstr
        LDA     (TBUFF)         ; the length of the tail
        BZS     t2
        DEC     A
        STA     UL              ; LOP runs UL+1 times
        LDI     XH,#>(TBUFF+1)
        LDI     XL,#<(TBUFF+1)
t1:     LIN     X               ; A = (X), then X = X+1
        SJP     putc
        LOP     .+2-t1          ; UL = UL-1; again unless it was 0
t2:     LDI     A,#']
        SJP     putc
        LDI     YH,#>m_name
        LDI     YL,#<m_name
        SJP     pstr
        LDI     XH,#>(FCB+1)    ; the 8 characters of the name
        LDI     XL,#<(FCB+1)
        LDI     UL,#7
t3:     LIN     X
        SJP     putc
        LOP     .+2-t3
        LDI     A,#'.
        SJP     putc
        LDI     UL,#2           ; and the 3 of the type
t4:     LIN     X
        SJP     putc
        LOP     .+2-t4
        LDI     YH,#>m_end
        LDI     YL,#<m_end
        JMP     pstr            ; pstr returns to the CCP for us

; PUTC: print A. Keeps X and U (the BDOS keeps no register).
putc:   PSH     X
        PSH     U
        STA     YL
        LDI     UL,#CONOUT
        SJP     BDOS
        POP     U
        POP     X
        RTN

; PSTR: print the string at Y, ended by '$'.
pstr:   LDI     UL,#PRINT
        JMP     BDOS

m_tail: DB      'Tail: [$'
m_name: DB      13,10,'First file name: $'
m_end:  DB      13,10,'$'
        END
