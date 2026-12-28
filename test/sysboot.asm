; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; A stand-in for the CCP, at CCP. The test runner SYSGENs it with the
; BIOS onto A: and starts the machine from the boot ROM: ROM, cold boot,
; this program, a warm boot through 0000H, this program again.

        .title  sysboot
        .include "io.inc"
        .include "cpm.inc"

FLAG    =       0x0040          ; survives the warm boot

        .area   CODE (ABS)
        .org    CCP

        LDA     UL              ; the BIOS passes the drive in UL: A:
        BZR     fail
        LDA     (WBOOTV)        ; page zero: two JMPs
        CPI     A,#0xBA
        BZR     fail
        LDA     (BDOSV)
        CPI     A,#0xBA
        BZR     fail
        LDA     (BDOSV+1)
        CPI     A,#>BDOSE
        BZR     fail
        LDA     (FLAG)
        CPI     A,#0x5A
        BZS     second
        LDI     A,#0x5A
        STA     (FLAG)
        LDI     XH,#>m_cold
        LDI     XL,#<m_cold
        SJP     pstr
        JMP     WBOOTV          ; warm boot: reloads this program

second: LDI     XH,#>m_warm
        LDI     XL,#<m_warm
        SJP     pstr
        LDI     A,#0
        SJP     exit

fail:   LDI     XH,#>m_fail
        LDI     XL,#<m_fail
        SJP     pstr
        LDI     A,#1
        SJP     exit

m_cold: .ascii  "cold boot OK"
        .db     13,10
        .ascii  "$"
m_warm: .ascii  "warm boot OK"
        .db     13,10
        .ascii  "$"
m_fail: .ascii  "FAIL"
        .db     13,10
        .ascii  "$"
        .include "lib.inc"
