; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; bdos.asm - calls to the BDOS and the BIOS from C.
;
;   unsigned char bdos(unsigned char function, unsigned int arg);
;   unsigned int bdosx(unsigned char function, unsigned int arg);
;       The function goes in UL and the argument in Y. The BDOS returns
;       A, and the 16-bit result in X, as SDCC wants them.
;   unsigned char bios(unsigned char entry, unsigned int arg);
;       Entry n of the jump table of the BIOS (0 is the cold boot), with
;       the argument in U.

        .module cpm_bdos
        .area   CODE

_bdos::
_bdosx::
        sta     ul
        lda     xh
        sta     yh
        lda     xl
        sta     yl
        jmp     0x0005

_bios::
        psh     a
        lda     xh
        sta     uh
        lda     xl
        sta     ul
        pop     a               ; X = (0001H) + 3 * entry - 3
        sta     yl              ; (0001H) is the warm boot, entry 1
        shl
        rec
        adc     yl
        rec
        adi     a, 0xFD
        sta     yl
        lda     (0x0002)
        rec
        adc     yl
        sta     xl
        lda     (0x0001)        ; the table does not cross a page
        sta     xh
        stx     p

