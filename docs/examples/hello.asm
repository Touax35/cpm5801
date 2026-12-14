; HELLO.ASM: print a message, then return to CP/M.
; Assemble and run under CP/M-5801:
;   ASM HELLO
;   LOAD HELLO
;   HELLO
BDOS    EQU     0005H           ; the BDOS entry: SJP BDOS
PRINT   EQU     9               ; function 9: print a string ended by '$'
CR      EQU     13
LF      EQU     10

        ORG     100H            ; programs start at 0100H
start:  LDI     UL,#PRINT       ; UL = the function number (8080: C)
        LDI     YH,#>msg        ; Y = the address of the string (8080: DE)
        LDI     YL,#<msg
        SJP     BDOS
        RTN                     ; back to the CCP (or JMP 0: warm boot)

msg:    DB      'Hello from CP/M-5801!',CR,LF,'$'
        END
