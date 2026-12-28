; CLS.ASM: clear an ANSI terminal and move the cursor to the top left.
        ORG     100H
start:  LDI     UL,#9           ; BDOS function 9: print a string
        LDI     YH,#>seq
        LDI     YL,#<seq
        SJP     5
        RTN
seq:    DB      27,'[2J',27,'[H$'
        END
