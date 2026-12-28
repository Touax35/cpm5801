; CAPS.ASM: a console output driver. It changes lowercase letters to
; uppercase. The program copies the driver above the BIOS and patches
; the CONOUT entry of the BIOS jump table. Run it once after a cold boot.
CONENT  EQU     0F30DH          ; address field of the CONOUT jump
HOME    EQU     0FC00H          ; free memory above the BIOS

        ORG     100H
start:  LDA     (CONENT)        ; already installed?
        CPI     A,#0FCH
        BZS     done
        LDA     (CONENT)        ; keep the old address in the driver
        STA     (next+1)
        LDA     (CONENT+1)
        STA     (next+2)
        LDI     XH,#>driver     ; copy the driver to HOME
        LDI     XL,#<driver
        LDI     YH,#>HOME
        LDI     YL,#<HOME
        LDI     UL,#size-1      ; LOP loops UL+1 times
copy:   LIN     X
        SIN     Y
        LOP     .+2-copy        ; LOP takes the distance back
        LDI     A,#<HOME        ; point CONOUT to the driver
        STA     (CONENT+1)
        LDI     A,#>HOME
        STA     (CONENT)
done:   RTN

; The driver. UL = the character. It uses relative branches only, so
; it runs at any address.
driver: LDA     UL
        CPI     A,#'a'
        BCR     next            ; C clear: below 'a'
        CPI     A,#'z'+1
        BCS     next            ; C set: above 'z'
        ANI     A,#0DFH
        STA     UL
next:   JMP     0               ; the old CONOUT, set at installation
size    EQU     $-driver
        END
