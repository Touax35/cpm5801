-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Lionel Tchernatinsky mailto:lionel@tchernatins.ky
--
-- cpm5801_pkg: the constants of the CP/M-5801 machine (board version, see
-- machine/doc/). Addresses are for the LH5801 bus: 16-bit AD, with ME0 or
-- ME1 selecting the 64 KB space. Names follow os/io.inc where the same
-- thing exists there.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

package cpm5801_pkg is
  subtype addr_t is std_logic_vector(15 downto 0);
  subtype byte_t is std_logic_vector(7 downto 0);

  ---------------------------------------------------------------------------
  -- Clock. The crystal gives 2.4576 MHz, the CPU divides it by 2: pOS is
  -- 1.2288 MHz. One machine cycle is two pOS periods. 9600 Bd is pOS / 128.
  ---------------------------------------------------------------------------
  constant XTAL_HZ     : natural := 2_457_600;
  constant POS_HZ      : natural := XTAL_HZ / 2;
  constant BAUD        : natural := 9600;
  constant POS_PER_BIT : natural := POS_HZ / BAUD;       -- 128

  ---------------------------------------------------------------------------
  -- ME0: 64 KB of RAM. The boot ROM covers F800H-FFFFH for reads until
  -- ROM_OFF is written.
  ---------------------------------------------------------------------------
  constant ROM_BASE    : addr_t := x"F800";
  constant ROM_SIZE    : natural := 2048;

  ---------------------------------------------------------------------------
  -- ME1: F000H-F00FH is the LH5810, F010H-F01FH is ROM_OFF. The rest of
  -- ME1 is RAM that CP/M does not use.
  ---------------------------------------------------------------------------
  constant PIO_BASE    : addr_t := x"F000";               -- RS3:RS0 = AD3:AD0
  constant ROM_OFF     : addr_t := x"F01F";               -- any write (F010H-F01FH)

  -- LH5810 registers (RS3:RS0 = AD3:AD0, so the address is F000H + RS).
  -- F000H-F003H are not registers.
  constant PIO_RESET   : addr_t := x"F004";               -- write: reset the divider
  constant PIO_U       : addr_t := x"F005";               -- read: serial receive data
  constant PIO_L       : addr_t := x"F006";               -- write: serial transmit data
  constant PIO_F       : addr_t := x"F007";               -- modulation clocks FX, FY
  constant PIO_OPC     : addr_t := x"F008";               -- port C
  constant PIO_G       : addr_t := x"F009";               -- clock and wait control
  constant PIO_MSK     : addr_t := x"F00A";               -- interrupt masks
  constant PIO_IF      : addr_t := x"F00B";               -- interrupt flags
  constant PIO_DDA     : addr_t := x"F00C";               -- port A direction
  constant PIO_DDB     : addr_t := x"F00D";               -- port B direction
  constant PIO_OPA     : addr_t := x"F00E";               -- port A
  constant PIO_OPB     : addr_t := x"F00F";               -- port B

  -- G register: internal clock (G3 = 0), divider pOS / 128 (G2:G0 = 010),
  -- no wait (G7:G5 = 000), no clock output (G4 = 0): 9600 Bd transmit.
  constant G_9600      : byte_t := x"02";
  -- MSK bits and IF bits
  constant MSK_IRQ     : byte_t := x"01";
  constant MSK_PB7     : byte_t := x"02";
  constant MSK_RD      : byte_t := x"04";
  constant MSK_TD      : byte_t := x"08";
  constant IF_IRQ      : byte_t := x"01";
  constant IF_PB7      : byte_t := x"02";
  constant IF_RD       : byte_t := x"04";
  constant IF_TD       : byte_t := x"08";                 -- set when a transmit ends, reset by a write to L

  ---------------------------------------------------------------------------
  -- LH5810 port bits
  ---------------------------------------------------------------------------
  -- Port A: PA0-PA7 = printer data D0-D7
  -- Port B (inputs):
  constant PB_SD_MISO  : natural := 0;
  constant PB_SD_DET   : natural := 1;
  constant PB_LPT_BUSY : natural := 2;
  constant PB_AUX_RX   : natural := 3;
  constant PB_CON_RX   : natural := 7;                    -- also the PB7 interrupt
  -- Port C (outputs):
  constant PC_FREE     : natural := 0;                    -- J5
  constant PC_SD_SCK   : natural := 1;
  constant PC_SD_MOSI  : natural := 2;
  constant PC_SD_CS_N  : natural := 3;
  constant PC_LPT_STB  : natural := 4;                    -- /STROBE
  constant PC_AUX_TX   : natural := 5;
  constant PC_LED      : natural := 6;
  constant PC_CON_RTS  : natural := 7;                    -- /RTS
  -- Console TX is the serial output SD0 of the LH5810 (pin 51), not a port bit.

  ---------------------------------------------------------------------------
  -- CPU vectors (high byte first), read from ME0
  ---------------------------------------------------------------------------
  constant VEC_MI      : addr_t := x"FFF8";
  constant VEC_TIMER   : addr_t := x"FFFA";
  constant VEC_NMI     : addr_t := x"FFFC";
  constant VEC_RESET   : addr_t := x"FFFE";

  ---------------------------------------------------------------------------
  -- microSD card in SPI mode: logical block 512 bytes = 4 CP/M sectors.
  ---------------------------------------------------------------------------
  constant SD_LBA_A    : natural := 0;
  constant SD_LBA_B    : natural := 1024;
  constant SD_LBA_D    : natural := 2048;
  constant SD_LBA_C    : natural := 4096;
  constant SD_BLOCKS_FD : natural := 501;                 -- 256256 bytes, rounded up
  constant SD_BLOCKS_HD : natural := 16384;               -- 8 MB
  constant SECTOR_SIZE : natural := 128;
  constant FD_TRACKS   : natural := 77;
  constant FD_SECTORS  : natural := 26;
  constant HD_TRACKS   : natural := 512;
  constant HD_SECTORS  : natural := 128;
  constant SYS_TRACKS  : natural := 3;                    -- 78 sectors = 20 SD blocks
end package cpm5801_pkg;
