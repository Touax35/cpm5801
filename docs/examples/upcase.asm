; UPCASE.ASM: read a line from the console and print it in upper case.
; It shows BDOS functions 10 (read a line), 2 (print a character) and
; 9 (print a string), and a loop over the characters with X.
BDOS    EQU     0005H
CONOUT  EQU     2
PRINT   EQU     9
READLN  EQU     10
CR      EQU     13
LF      EQU     10

        ORG     100H
start:  LDI     UL,#PRINT
        LDI     YH,#>prompt
        LDI     YL,#<prompt
        SJP     BDOS
        LDI     UL,#READLN      ; read into buf: buf+0 = the size,
        LDI     YH,#>buf        ; buf+1 = the count read, then the text
        LDI     YL,#<buf
        SJP     BDOS
        LDI     UL,#PRINT       ; a new line
        LDI     YH,#>crlf
        LDI     YL,#<crlf
        SJP     BDOS
        LDA     (buf+1)         ; the count
        BZS     done
        DEC     A
        STA     (count)         ; the characters left after this one
        LDI     XH,#>(buf+2)    ; X walks along the text
        LDI     XL,#<(buf+2)
loop:   LDA     (X)
        INC     X
        CPI     A,#'a           ; C is set when A >= 'a' (no borrow)
        BCR     out
        CPI     A,#'z+1
        BCS     out
        ANI     A,#0DFH         ; a lower case letter: to upper case
out:    STA     YL              ; YL = the character (8080: E)
        PSH     X               ; the BDOS keeps no register
        LDI     UL,#CONOUT
        SJP     BDOS
        POP     X
        LDA     (count)
        STA     UL
        DEC     A
        STA     (count)
        LDA     UL              ; was it the last one?
        BZR     loop
done:   LDI     UL,#PRINT
        LDI     YH,#>crlf
        LDI     YL,#<crlf
        SJP     BDOS
        RTN

prompt: DB      'Type a line: $'
crlf:   DB      CR,LF,'$'
count:  DB      0
buf:    DB      80,0            ; up to 80 characters
        DS      80
        END
