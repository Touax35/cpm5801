; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; DUMP: print a file in hex. "DUMP NAME.TYP"
;
; Translated from the Digital Research source DUMP.ASM ("FILE DUMP
; PROGRAM, READS AN INPUT FILE AND PRINTS IN HEX", version 1.4,
; Copyright (c) 1975-1978 Digital Research), released for reuse by its
; rights holder in 2022. Register mapping as in os/bdos.asm (HL = X,
; DE = Y, BC = U).

        .title  dump
        .include "cpm.inc"
        .include "util.inc"

FCBCR   =       FCB+32          ; current (next) record number (0 to 127)

        .area   CODE (ABS)
        .org    0x0100

        ; set up stack
        LDX     S               ; entry stack pointer from the CCP
        LDA     XH
        STA     (oldsp)
        LDA     XL
        STA     (oldsp+1)
        LDI     S,#stktop-1     ; local stack area (restored at finis)
        ; read and print successive buffers
        SJP     setup           ; set up input file
        CPI     A,#255          ; 255 if file not present
        BZR     openok          ; skip if open is ok

        ; file not there, give error message and return
        ld_y    opnmsg
        SJP     err
        BCH     finis           ; to return

openok: ; open operation ok, set buffer index to end
        LDI     A,#0x80
        STA     (ibp)           ; set buffer pointer to 80H
        ; X contains next address to print
        LDI     XH,#0           ; start with 0000
        LDI     XL,#0

gloop:
        PSH     X               ; save line position
        SJP     gnb
        POP     X               ; recall line position (keeps C)
        BCS     finis           ; carry set by gnb if end file
        STA     UH
        ; print hex values
        ; check for line fold
        LDA     XL
        ANI     A,#0x0F         ; check low 4 bits
        BZR     nonum
        ; print line number
        SJP     crlf

        ; check for break key
        SJP     break
        ; accum lsb = 1 if character ready
        SHR                     ; into carry
        BCS     finis           ; don't print any more

        LDA     XH
        SJP     phex
        LDA     XL
        SJP     phex
nonum:
        INC     X               ; to next line number
        LDI     A,#0x20
        SJP     pchar
        LDA     UH
        SJP     phex
        BCH     gloop

finis:
        ; end of dump, return to ccp
        ; (note that a jmp to 0000h reboots)
        SJP     crlf
        LDA     (oldsp)
        STA     XH
        LDA     (oldsp+1)
        STA     XL
        STX     S
        ; stack pointer contains ccp's stack location
        RTN                     ; to the ccp

; subroutines

break:  ; check break key (actually any key will do)
        PSH     X               ; environment saved
        PSH     Y
        PSH     U
        bdos    C_STAT
        POP     U               ; environment restored
        POP     Y
        POP     X
        RTN

pchar:  ; print a character
        PSH     X               ; saved
        PSH     Y
        PSH     U
        STA     YL
        bdos    C_WRITE
        POP     U               ; restored
        POP     Y
        POP     X
        RTN

crlf:
        LDI     A,#CR
        SJP     pchar
        LDI     A,#LF
        BCH     pchar

pnib:   ; print nibble in reg a
        ANI     A,#0x0F         ; low 4 bits
        CPI     A,#10
        BCS     p10
        ; less than or equal to 9
        REC
        ADI     A,#'0
        BCH     pchar

        ; greater or equal to 10
p10:    REC
        ADI     A,#'A-10
        BCH     pchar

phex:   ; print hex char in reg a
        PSH     A
        SHR
        SHR
        SHR
        SHR
        SJP     pnib            ; print nibble
        POP     A
        BCH     pnib

err:    ; print error message
        ; Y addresses message ending with "$"
        bdos    C_WRITESTR
        RTN

gnb:    ; get next byte; C set at end of file
        LDA     (ibp)
        CPI     A,#0x80
        BZR     g0
        ; read another buffer
        SJP     diskr
        CPI     A,#0            ; zero value if read ok
        BZS     g0              ; for another byte (A = 0)
        ; end of data, return with carry set for eof
        SEC
        RTN

g0:     ; read the byte at buff+reg a
        PSH     A
        INC     A               ; index=index+1
        STA     (ibp)           ; back to memory
        POP     A
        ld_x    BUFF
        ADR     X               ; absolute character address is in X
        LDA     (X)             ; byte is in the accumulator
        REC                     ; reset carry bit
        RTN

setup:  ; set up file
        ; open the file for input
        LDI     A,#0
        STA     (FCBCR)         ; clear current record
        ld_y    FCB
        bdos    F_OPEN
        ; 255 in accum if open error
        RTN

diskr:  ; read disk file record
        PSH     X
        PSH     Y
        PSH     U
        ld_y    FCB
        bdos    F_READ
        POP     U
        POP     Y
        POP     X
        RTN

; fixed message area
signon: .ascii  "FILE DUMP VERSION 1.4$"
opnmsg: .db     CR,LF
        .ascii  "NO INPUT FILE PRESENT ON DISK$"

; variable area
ibp:    .ds     2               ; input buffer pointer
oldsp:  .ds     2               ; entry sp value from ccp

; stack area
        .ds     64              ; reserve 32 level stack
stktop:
