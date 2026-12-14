; WC.ASM: count the lines and the characters of a text file.
; "WC NAME.TYP". It shows file reading through the BDOS: the CCP has
; put the name in the FCB at 005CH; function 15 opens the file, and
; function 20 reads it, a 128-byte record at a time, into 0080H.
; A text file ends at the first ^Z (1AH), or at its last record.
BDOS    EQU     0005H
PRINT   EQU     9
OPEN    EQU     15
READ    EQU     20
FCB     EQU     005CH
TBUFF   EQU     0080H
CR      EQU     13
LF      EQU     10
EOF     EQU     1AH

        ORG     100H
start:  LDI     A,#0
        STA     (FCB+32)        ; read from the first record
        LDI     UL,#OPEN
        LDI     YH,#>FCB
        LDI     YL,#<FCB
        SJP     BDOS
        CPI     A,#0FFH         ; 0FFH: no such file
        BZR     next
        LDI     YH,#>m_none
        LDI     YL,#<m_none
        LDI     UL,#PRINT
        JMP     BDOS

next:   LDI     UL,#READ        ; the next record, into 0080H
        LDI     YH,#>FCB
        LDI     YL,#<FCB
        SJP     BDOS
        CPI     A,#0            ; not 0: the end of the file
        BZR     done
        LDI     XH,#>TBUFF
        LDI     XL,#<TBUFF
        LDI     UL,#127         ; 128 characters
rec:    LIN     X
        CPI     A,#EOF
        BZS     done
        PSH     A
        LDA     (chars)         ; chars = chars + 1 (low byte first)
        REC                     ; ADI adds the carry: clear it first
        ADI     A,#1
        STA     (chars)
        LDA     (chars+1)
        ADI     A,#0
        STA     (chars+1)
        POP     A
        CPI     A,#LF
        BZR     rec1
        LDA     (lines)
        REC
        ADI     A,#1
        STA     (lines)
        LDA     (lines+1)
        ADI     A,#0
        STA     (lines+1)
rec1:   LOP     .+2-rec
        BCH     next

done:   LDA     (lines)
        STA     XL
        LDA     (lines+1)
        STA     XH
        SJP     pdec
        LDI     YH,#>m_lines
        LDI     YL,#<m_lines
        LDI     UL,#PRINT
        SJP     BDOS
        LDA     (chars)
        STA     XL
        LDA     (chars+1)
        STA     XH
        SJP     pdec
        LDI     YH,#>m_chars
        LDI     YL,#<m_chars
        LDI     UL,#PRINT
        JMP     BDOS

; PDEC: print X in decimal, without leading zeros.
pdec:   LDI     A,#0
        STA     (lead)          ; no digit printed yet
        LDI     YH,#>pow
        LDI     YL,#<pow
pd1:    LIN     Y               ; U = the next power of ten
        STA     UH
        LIN     Y
        STA     UL
        LDI     A,#'0
        STA     (digit)
pd2:    LDA     XL              ; X = X - U while there is no borrow
        SEC
        SBC     UL
        STA     (lo)
        LDA     XH
        SBC     UH
        BCR     pd3             ; a borrow: this digit is done
        STA     XH
        LDA     (lo)
        STA     XL
        LDA     (digit)
        INC     A
        STA     (digit)
        BCH     pd2
pd3:    LDA     UL              ; the units are always printed
        CPI     A,#1
        BZS     pd4
        LDA     (lead)
        BZR     pd4
        LDA     (digit)
        CPI     A,#'0
        BZS     pd5             ; a leading zero
pd4:    LDI     A,#1
        STA     (lead)
        LDA     (digit)
        PSH     X
        PSH     Y
        PSH     U
        STA     YL
        LDI     UL,#2
        SJP     BDOS
        POP     U
        POP     Y
        POP     X
pd5:    LDA     UL
        CPI     A,#1
        BZR     pd1
        RTN

pow:    DW      10000,1000,100,10,1     ; DW: high byte first
m_none: DB      'NO FILE',CR,LF,'$'
m_lines: DB     ' LINES',CR,LF,'$'
m_chars: DB     ' CHARACTERS',CR,LF,'$'
lines:  DW      0               ; counters: low byte first, like CP/M
chars:  DW      0               ; data (DW would store them high first,
lead:   DB      0               ; but 0 is 0 either way)
digit:  DB      0
lo:     DB      0
        END
