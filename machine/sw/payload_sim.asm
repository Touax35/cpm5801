; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Test payload for the RTL simulation (tb/tb_cpm5801.vhd). The boot ROM loads it from block 0 of the
; card to D800H and jumps to it, after it has removed the ROM. It checks the hardware that the boot
; does not use, and prints one line for each check.
;
;   RAM     the ROM is gone: FF00H (under the ROM) is RAM; ME0 and ME1 are two RAMs
;   VEC     the vectors FFF8H..FFFFH are RAM and keep what is written
;   INT     a start bit on PB7 sets IF1, INT drives MI, and the CPU takes the vector at FFF8H
;   DONE    the last line

        .title  CP/M-5801 test payload
        .include "hw.inc"

flag    =       0x0020          ; set by the interrupt handler

        .area   PAYLOAD (ABS)
        .org    0xD800

start:  LDI     S,#0x00FF
        LDI     XH,#>m_sys
        LDI     XL,#<m_sys
        SJP     puts

; RAM under the old ROM
        LDI     A,#0x5A
        STA     (0xFF00)
        LDA     (0xFF00)
        CPI     A,#0x5A
        BZR     bad_ram
; ME0 and ME1 are different RAMs
        LDI     A,#0x55
        STA     (0x1234)
        LDI     A,#0xAA
        STA     #(0x1234)
        LDA     (0x1234)
        CPI     A,#0x55
        BZR     bad_ram
        LDA     #(0x1234)
        CPI     A,#0xAA
        BZR     bad_ram
        LDI     XH,#>m_ram
        LDI     XL,#<m_ram
        SJP     puts
        BCH     t_int
bad_ram: LDI    XH,#>m_bad
        LDI     XL,#<m_bad
        SJP     puts

; interrupt: the vector, high byte first, then enable IF1 and the CPU
t_int:  LDI     A,#0
        STA     (flag)
        LDI     A,#>handler
        STA     (0xFFF8)
        LDI     A,#<handler
        STA     (0xFFF9)
        LDI     A,#0
        STA     #(IF_REG)       ; clear IF0, IF1
        LDI     A,#MSK_IF1
        STA     #(MSK)
        SIE
        LDI     XH,#>m_wait
        LDI     XL,#<m_wait
        SJP     puts            ; the testbench sends a start bit after this line
w1:     LDA     (flag)
        BZS     w1
        RIE
        LDI     XH,#>m_int
        LDI     XL,#<m_int
        SJP     puts
        LDI     XH,#>m_done
        LDI     XL,#<m_done
        SJP     puts
end:    HLT
        BCH     end

handler: PSH    A
        LDI     A,#0
        STA     #(IF_REG)       ; clear IF1
        LDI     A,#1
        STA     (flag)
        POP     A
        RTI

puts:   LIN     X
        BZS     pu1
        STA     UL
        LDA     UL
        STA     #(L_REG)
pu2:    LDA     #(IF_REG)
        ANI     A,#IF_TD
        BZS     pu2
        BCH     puts
pu1:    RTN

m_sys:  .ascii  "SYSTEM"
        .db     13,10,0
m_ram:  .ascii  "RAM OK"
        .db     13,10,0
m_bad:  .ascii  "RAM BAD"
        .db     13,10,0
m_wait: .ascii  "WAIT RX"
        .db     13,10,0
m_int:  .ascii  "INT OK"
        .db     13,10,0
m_done: .ascii  "DONE"
        .db     13,10,0
