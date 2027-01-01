; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; argv2.asm - main.c stores argv in the second parameter of the main() of
; the program. This module is linked only if that main() has no second
; parameter.

        .module cpm_argv2
        .area   DATA
_cpm_main_PARM_2::
        .ds     2
