; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Small helpers for the machine tests.

; PUTC: print A on the console. Keeps every register.
putc:   PSH A
putc1:  LDA #(CON_STAT)
        ANI A,#CON_TX_READY
        BZS putc1
        POP A
        STA #(CON_DATA)
        RTN

; PSTR: print the string at X, ended by '$'. X ends after the '$'.
pstr:   LIN X
        CPI A,#'$
        BZS pstr1
        SJP putc
        BCH pstr
pstr1:  RTN

; EXIT: stop the emulator with exit code A.
exit:   STA #(EMU_EXIT)
        BCH exit
