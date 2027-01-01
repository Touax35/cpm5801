; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; core.asm - the parts of ZM that run for each instruction of a story.
;
;   byte fetch(void)                    the next byte of the program
;   word fetchw(void)                   the next word
;   word getvar(byte n)                 variable n: 0 is the stack, 1 to 15
;   void setvar(byte n, word value)     are local, the others are global
;
; A byte comes back in A and a word in X. A call can use all registers.

        .module core
        .globl  _pc, _nextpage

        .area   DATA
_sp::       .ds 2
_locals::   .ds 2
_globals::  .ds 2

        .area   CODE

_fetch::
        lda     (_pc)
        sta     xh
        lda     (_pc+1)
        sta     xl
        lin     x
        sta     ul
        lda     xl
        sta     (_pc+1)
        bzr     00001$
        lda     xh
        sta     (_pc)
        ani     a, 0x01
        bzr     00001$
        psh     u               ; a multiple of 512: the page is finished
        sjp     _nextpage
        pop     u
00001$: lda     ul
        rtn

_fetchw::
        sjp     _fetch
        psh     a
        sjp     _fetch
        sta     xl
        pop     a
        sta     xh
        rtn

_getvar::
        cpi     a, 0x00
        bzr     00001$
        lda     (_sp)           ; take it from the stack
        sta     xh
        lda     (_sp+1)
        sta     xl
        dec     x
        dec     x
        lda     xh
        sta     (_sp)
        lda     xl
        sta     (_sp+1)
        bch     load
00001$: sjp     varadr
load:   lin     x
        sta     uh
        lda     (x)
        sta     xl
        lda     uh
        sta     xh
        rtn

; X = the address of variable A, not 0. Uses YL.
varadr: cpi     a, 0x10
        bcs     00001$
        dec     a
        sta     yl
        lda     (_locals)
        sta     xh
        lda     (_locals+1)
        sta     xl
        bch     00002$
00001$: sec
        sbi     a, 0x10
        sta     yl
        lda     (_globals)
        sta     xh
        lda     (_globals+1)
        sta     xl
00002$: lda     yl
        adr     x
        lda     yl
        adr     x
        rtn

_setvar::
        sta     yl
        lda     xh
        sta     uh
        lda     xl
        sta     ul
        lda     yl
        cpi     a, 0x00
        bzr     00001$
        lda     (_sp)           ; put it on the stack
        sta     xh
        lda     (_sp+1)
        sta     xl
        lda     uh
        sin     x
        lda     ul
        sin     x
        lda     xh
        sta     (_sp)
        lda     xl
        sta     (_sp+1)
        rtn
00001$: sjp     varadr
        lda     uh
        sin     x
        lda     ul
        sta     (x)
        rtn
