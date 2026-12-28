; REC.ASM: show one record of a file, chosen by its number.
; "REC NAME.TYP" asks for a record number from 0 to 9, reads that
; record with function 33 and types its text up to the first CR.
BDOS    EQU     0005H
CONIN   EQU     1
CONOUT  EQU     2
PRINT   EQU     9
OPEN    EQU     15
RDRAND  EQU     33
FCB     EQU     005CH
TBUFF   EQU     0080H

        ORG     100H
start:  LDI     A,#0
        STA     (FCB+32)        ; cr = 0
        LDI     YH,#>FCB
        LDI     YL,#<FCB
        LDI     UL,#OPEN
        SJP     BDOS
        CPI     A,#0FFH
        BZS     nofile
        LDI     YH,#>ask
        LDI     YL,#<ask
        LDI     UL,#PRINT
        SJP     BDOS
        LDI     UL,#CONIN       ; one digit
        SJP     BDOS
        SEC
        SBI     A,#'0'          ; A = record number
        STA     (FCB+33)        ; r0, low byte first
        LDI     A,#0
        STA     (FCB+34)        ; r1
        STA     (FCB+35)        ; r2
        LDI     YH,#>FCB
        LDI     YL,#<FCB
        LDI     UL,#RDRAND
        SJP     BDOS
        CPI     A,#0
        BZR     nodata
        SJP     newline
        LDI     XH,#>TBUFF
        LDI     XL,#<TBUFF
show:   LIN     X
        CPI     A,#13
        BZS     done
        CPI     A,#1AH
        BZS     done
        PSH     X
        STA     YL
        LDI     UL,#CONOUT
        SJP     BDOS
        POP     X
        LDA     XL
        CPI     A,#0            ; XL = 0: past the end of 0080H-00FFH
        BZR     show
done:   SJP     newline
        RTN
nofile: LDI     YH,#>m_none
        LDI     YL,#<m_none
        BCH     msg
nodata: LDI     YH,#>m_data
        LDI     YL,#<m_data
msg:    LDI     UL,#PRINT
        JMP     BDOS
newline:
        LDI     YH,#>crlf
        LDI     YL,#<crlf
        LDI     UL,#PRINT
        JMP     BDOS

ask:    DB      'Record (0-9): $'
crlf:   DB      13,10,'$'
m_none: DB      13,10,'NO FILE',13,10,'$'
m_data: DB      13,10,'NO DATA',13,10,'$'
        END
