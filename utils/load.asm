; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; LOAD: make a .COM program from an Intel HEX file, as the LOAD of
; CP/M 2.2. "LOAD NAME" reads NAME.HEX (made by ASM) and writes
; NAME.COM, the memory image from 0100H to the last byte loaded; the
; gaps are zero. A record of length 0 ends the file.

        .title  load
        .include "cpm.inc"
        .include "util.inc"

        .area   CODE (ABS)
        .org    0x0100

        .macro  pmsg m
        ld_y    m
        SJP     pstr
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

start:  LDI     S,#stktop-1
        LDA     (FCB+1)
        CPI     A,#0x20
        BZR     st1
        pmsg    m_nofile
        JMP     WBOOTV
st1:    ld_x    FCB             ; the HEX file: FCB, type HEX
        ld_y    hfcb
        LDI     UL,#8
st2:    LIN     X
        SIN     Y
        LOP     .+2-st2
        ld_x    t_hex
        LDI     UL,#2
st3:    LIN     X
        SIN     Y
        LOP     .+2-st3
        LDI     A,#0
        LDI     UL,#23
st4:    SIN     Y
        LOP     .+2-st4
        ld_y    hfcb
        bdos    F_OPEN
        CPI     A,#0xFF
        BZR     st5
        pmsg    m_nofile
        JMP     WBOOTV
st5:    LDA     (0x0006)        ; the top: below the BDOS
        DEC     A
        STA     (memtop)
        ld_x    buf             ; clear the image
st6:    LDI     A,#0
        SIN     X
        LDA     XH
        CPA     (memtop)
        BZR     st6
        LDI     A,#0xFF
        STA     (first)
        STA     (first+1)
        LDI     A,#0
        STA     (last)
        STA     (last+1)
        STA     (nbytes)
        STA     (nbytes+1)
        LDI     A,#128
        STA     (hpos)

; A record: ':', length, address, type, data, checksum
rec:    SJP     hgetc
        CPI     A,#EOF
        BZR     rc1
        JMP     done
rc1:    CPI     A,#':
        BZR     rec
        LDI     A,#0
        STA     (sum)
        SJP     gbyte
        STA     (len)
        BZR     rc2
        JMP     done
rc2:    SJP     gbyte
        STA     (addr+1)
        SJP     gbyte
        STA     (addr)
        SJP     gbyte           ; the type
        CPI     A,#1
        BZR     rc3
        JMP     done
rc3:    LDA     (addr+1)        ; below 0100H?
        BZR     rc4
        pmsg    m_low
        JMP     WBOOTV
rc4:    LDA     (addr)          ; the first address
        SEC
        SBC     (first)
        LDA     (addr+1)
        SBC     (first+1)
        BCS     rc5
        LDA     (addr)
        STA     (first)
        LDA     (addr+1)
        STA     (first+1)
rc5:    LDA     (addr)          ; X = buf + addr - 0100H
        STA     XL
        LDA     (addr+1)
        DEC     A
        STA     XH
        LDI     A,#<buf
        REC
        ADC     XL
        STA     XL
        LDI     A,#>buf
        ADC     XH
        STA     XH
rc6:    LDA     XH              ; room?
        CPA     (memtop)
        BCR     rc7
        pmsg    m_big
        JMP     WBOOTV
rc7:    PSH     X
        SJP     gbyte
        POP     X
        SIN     X
        LDA     (nbytes)
        REC
        ADI     A,#1
        STA     (nbytes)
        LDA     (nbytes+1)
        ADI     A,#0
        STA     (nbytes+1)
        LDA     (len)
        DEC     A
        STA     (len)
        BZR     rc6
        stxm    tmp             ; the end so far: X - buf + 0100H
        LDA     (tmp)
        SEC
        SBI     A,#<buf
        STA     (tmp)
        LDA     (tmp+1)
        SBI     A,#>buf
        INC     A
        STA     (tmp+1)
        LDA     (last)          ; last < end?
        SEC
        SBC     (tmp)
        LDA     (last+1)
        SBC     (tmp+1)
        BCS     rc8
        LDA     (tmp)
        STA     (last)
        LDA     (tmp+1)
        STA     (last+1)
rc8:    SJP     gbyte           ; the checksum
        LDA     (sum)
        BZS     rc9
        pmsg    m_sum
        JMP     WBOOTV
rc9:    JMP     rec

; The end: write NAME.COM, from 0100H to last.
done:   LDA     (last+1)
        BZR     dn1
        pmsg    m_empty
        JMP     WBOOTV
dn1:    LDI     A,#'C
        STA     (hfcb+9)
        LDI     A,#'O
        STA     (hfcb+10)
        LDI     A,#'M
        STA     (hfcb+11)
        LDI     A,#0
        STA     (hfcb+12)
        STA     (hfcb+32)
        ld_y    hfcb
        bdos    F_DELETE
        ld_y    hfcb
        bdos    F_MAKE
        CPI     A,#0xFF
        BZR     dn2
        pmsg    m_nodir
        JMP     WBOOTV
dn2:    LDA     (last)          ; endp = buf + last - 0100H
        REC
        ADI     A,#<buf
        STA     (endp)
        LDA     (last+1)
        ADI     A,#>buf
        DEC     A
        STA     (endp+1)
        LDI     A,#0
        STA     (nrec)
        STA     (nrec+1)
        ld_x    buf
dn3:    LDA     XL              ; X < endp?
        SEC
        SBC     (endp)
        LDA     XH
        SBC     (endp+1)
        BCS     dn4
        PSH     X
        LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        bdos    F_DMAOFF
        ld_y    hfcb
        bdos    F_WRITE
        POP     X
        CPI     A,#0
        BZS     dn3a
        pmsg    m_full
        JMP     WBOOTV
dn3a:   LDI     A,#128
        ADR     X
        LDA     (nrec)
        REC
        ADI     A,#1
        STA     (nrec)
        LDA     (nrec+1)
        ADI     A,#0
        STA     (nrec+1)
        BCH     dn3
dn4:    ld_y    hfcb
        bdos    F_CLOSE
        pmsg    m_first
        LDA     (first+1)
        SJP     phex
        LDA     (first)
        SJP     phex
        SJP     crlf
        pmsg    m_last
        LDA     (last)          ; the last byte: last - 1
        SEC
        SBI     A,#1
        STA     (tmp)
        LDA     (last+1)
        SBI     A,#0
        SJP     phex
        LDA     (tmp)
        SJP     phex
        SJP     crlf
        pmsg    m_bytes
        LDA     (nbytes+1)
        SJP     phex
        LDA     (nbytes)
        SJP     phex
        SJP     crlf
        pmsg    m_recs
        LDA     (nrec+1)
        BZS     dn5
        SJP     phex
dn5:    LDA     (nrec)
        SJP     phex
        SJP     crlf
        JMP     WBOOTV

; GBYTE: A = the next two hex digits, added to the checksum.
gbyte:  SJP     gnib
        SHL
        SHL
        SHL
        SHL
        STA     (tmp2)
        SJP     gnib
        ORA     (tmp2)
        STA     (tmp2)
        REC
        ADC     (sum)
        STA     (sum)
        LDA     (tmp2)
        RTN

; GNIB: A = the value of the next hex digit.
gnib:   SJP     hgetc
        CPI     A,#'A
        BCS     gn1
        SEC
        SBI     A,#'0
        BCH     gn2
gn1:    ANI     A,#0xDF
        SEC
        SBI     A,#'A-10
gn2:    CPI     A,#16
        BCS     gn8
        RTN
gn8:    pmsg    m_bad
        JMP     WBOOTV

; HGETC: A = the next character of the HEX file; EOF at its end.
hgetc:  LDA     (hpos)
        CPI     A,#128
        BZR     hg1
        ld_y    hbuf
        bdos    F_DMAOFF
        ld_y    hfcb
        bdos    F_READ
        CPI     A,#0
        BZS     hg0
        LDI     A,#EOF
        RTN
hg0:    LDI     A,#0
        STA     (hpos)
hg1:    ld_y    hbuf
        ADR     Y
        LDA     (hpos)
        INC     A
        STA     (hpos)
        LDA     (Y)
        RTN

        .include "lib.inc"

t_hex:  .ascii  "HEX"
m_nofile: .ascii "NO HEX FILE"
        .db     CR,LF
        .ascii  "$"
m_low:  .ascii  "ADDRESS BELOW 0100H"
        .db     CR,LF
        .ascii  "$"
m_big:  .ascii  "PROGRAM TOO LARGE"
        .db     CR,LF
        .ascii  "$"
m_sum:  .ascii  "CHECKSUM ERROR"
        .db     CR,LF
        .ascii  "$"
m_bad:  .ascii  "INVALID HEX DIGIT"
        .db     CR,LF
        .ascii  "$"
m_empty: .ascii "NOTHING TO LOAD"
        .db     CR,LF
        .ascii  "$"
m_nodir: .ascii "NO DIRECTORY SPACE"
        .db     CR,LF
        .ascii  "$"
m_full: .ascii  "DISK FULL"
        .db     CR,LF
        .ascii  "$"
m_first: .ascii "FIRST ADDRESS $"
m_last: .ascii  "LAST  ADDRESS $"
m_bytes: .ascii "BYTES READ    $"
m_recs: .ascii  "RECORDS WRITTEN $"

memtop: .db     0
hpos:   .db     0
sum:    .db     0
len:    .db     0
cnt:    .db     0
tmp2:   .db     0
first:  .dw     0               ; (these are low byte first)
last:   .dw     0               ; the end: one after the last byte
addr:   .dw     0
nbytes: .dw     0
tmp:    .dw     0
endp:   .dw     0
nrec:   .dw     0
hfcb:   .ds     36
hbuf:   .ds     128
        .ds     64
stktop:
buf:                            ; the image of 0100H...
