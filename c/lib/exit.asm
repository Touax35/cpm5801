; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; exit.asm - exit(): call the hook of the file functions, if there is one
; (cpm_exit_hook, set by fopen()), then do a warm boot.
;
; __sdcc_lh5801_sp and __sdcc_lh5801_atexit are names that the startup
; code of SDCC uses. They have no use on CP/M.

        .module cpm_exit
        .area   CODE

_exit::
        lda     (_cpm_exit_hook)
        bzr     exit1
_cpm_exit::
        jmp     0x0000
exit1:  sta     xh
        lda     (_cpm_exit_hook + 1)
        sta     xl
        sjp     exit2
        jmp     0x0000
exit2:  stx     p

__sdcc_lh5801_atexit::
        rtn

        .area   DATA
__sdcc_lh5801_sp::
        .ds     2
_cpm_exit_hook::
        .ds     2
