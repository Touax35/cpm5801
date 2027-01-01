; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; crt0.asm - the start of a C program for CP/M-5801 (tools/ccpm.py).
;
; This module is linked first, so its HOME code is at 0100H. It puts the
; stack under the BDOS, over the CCP, and goes on into the startup code
; that SDCC writes for the module with main() (c/lib/main.c). That code
; clears DATA, copies the initialized variables, and calls main(). The
; program ends with a warm boot, which loads the CCP again.

        .module crt0

        .area   HOME
        .area   GSINIT
        .area   GSFINAL
        .area   CONST
        .area   INITIALIZER
        .area   CODE
        .area   DATA
        .area   INITIALIZED
        .area   HEAP

        .area   HOME
__cpm_start::
        lda     (0x0006)        ; the page of the BDOS, as in TBASIC
        sta     xh
        ldi     xl, 0x00
        dec     x
        stx     s
        sjp     __cpm_run
        jmp     0x0000          ; never here: main() of main.c calls exit()
__cpm_run:                      ; the startup code follows

        .area   HEAP
___sdcc_heap::                  ; the first free byte after the program
