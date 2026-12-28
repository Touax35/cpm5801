; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; The hardware of the CP/M-5801 board (machine/): LH5810 registers in ME1 and the port bits.
; Same values as machine/rtl/cpm5801_pkg.vhd. Keep both files in step.
; Use the # forms: STA #(L_REG).

L_REG           =       0xF006  ; transmit data (writing starts the transmit and clears TD)
F_REG           =       0xF007
OPC             =       0xF008  ; port C: SD and printer lines
G_REG           =       0xF009  ; serial clock select
MSK             =       0xF00A  ; interrupt mask
IF_REG          =       0xF00B  ; interrupt flags
DDA             =       0xF00C
DDB             =       0xF00D
OPA             =       0xF00E  ; printer data
OPB             =       0xF00F  ; port B pins: SD MISO, ..., console receive

DIV_RESET       =       0xF004
ROM_OFF         =       0xF01F  ; any write in ME1 removes the boot ROM

G_9600          =       0x02    ; internal clock, pOS / 128: 9600 Bd at 1.2288 MHz

IF_IF1          =       0x02    ; PB7 rising edge: the start bit of the console receive
IF_TD           =       0x08    ; transmit done
MSK_IF1         =       0x02

; port B
PB_MISO         =       0x01
PB_DET          =       0x02
PB_CON_RX       =       0x80

; port C. The reset value is 00: /CS and /STROBE are low until the boot ROM sets them.
PC_SCK          =       0x02
PC_MOSI         =       0x04
PC_CS_N         =       0x08
PC_STB_N        =       0x10
PC_IDLE         =       PC_CS_N+PC_STB_N        ; card deselected, /RTS low (ready)
PC_SEL          =       PC_STB_N                ; card selected
