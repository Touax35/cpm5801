-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
--
-- cpm5801_decode: the address decoder of the mem sheet, gate by gate (doc/memory-map.md).
--   U5  74HC688   AD15..AD8 = F0H                        -> page_f0
--   U6  74HC138   ME1, page_f0, AD7 = 0, AD6..AD4        -> /IO_PIO (000), /IO_ROMOFF (001)
--   U7  74HC30    NAND8(AD15..AD11, ME0, ROMEN, R/W)     -> /ROM_CS
--   U8  74HC10    NAND3(/IO_PIO, /IO_ROMOFF, /ROM_CS)    -> /RAM_CE1
--   U9  74HC32    /IO_ROMOFF + R/W                       -> ROMOFF_CLK
--   U10 74HC74    ROMEN: D = 0, clocked by ROMOFF_CLK, set by /RESET
--   JP9           RAM CE2 = DME0 + DME1 (LH5810) or ME0 + ME1 (CPU)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity cpm5801_decode is
    generic (
        CE2_FROM_LH5810 : boolean := true       -- JP9: true = DME0 + DME1, false = ME0 + ME1
    );
    port (
        RESETn     : in  std_logic;             -- the /RESET net
        AD         : in  std_logic_vector(15 downto 0);
        ME0, ME1   : in  std_logic;
        RWn        : in  std_logic;             -- R/W: '1' = read
        DME0, DME1 : in  std_logic;             -- from the LH5810
        nIO_PIO    : out std_logic;             -- F000H-F00FH, ME1: the LH5810 (its CS2)
        nIO_ROMOFF : out std_logic;             -- F010H-F01FH, ME1
        nROM_CS    : out std_logic;             -- reads of F800H-FFFFH, ME0, while ROMEN
        nRAM_CE1   : out std_logic;
        RAM_CE2    : out std_logic;
        ROMEN      : out std_logic
    );
end entity cpm5801_decode;

architecture rtl of cpm5801_decode is
    signal page_f0, io_pio, io_romoff, rom_cs, romoff_clk : std_logic;
    signal romen_q : std_logic := '1';
begin
    page_f0   <= '1' when AD(15 downto 8) = x"F0" else '0';
    io_pio    <= '0' when ME1 = '1' and page_f0 = '1' and AD(7) = '0' and AD(6 downto 4) = "000" else '1';
    io_romoff <= '0' when ME1 = '1' and page_f0 = '1' and AD(7) = '0' and AD(6 downto 4) = "001" else '1';
    rom_cs    <= not (ME0 and AD(15) and AD(14) and AD(13) and AD(12) and AD(11) and romen_q and RWn);
    nIO_PIO    <= io_pio;
    nIO_ROMOFF <= io_romoff;
    nROM_CS    <= rom_cs;
    nRAM_CE1   <= not (io_pio and io_romoff and rom_cs);
    RAM_CE2    <= (DME0 or DME1) when CE2_FROM_LH5810 else (ME0 or ME1);

    -- ROMEN: a write cycle of F010H-F01FH has /IO_ROMOFF = 0 and R/W = 0; the OR rises once, at the end of the cycle.
    romoff_clk <= io_romoff or RWn;
    process (romoff_clk, RESETn)
    begin
        if RESETn = '0' then
            romen_q <= '1';
        elsif rising_edge(romoff_clk) then
            romen_q <= '0';
        end if;
    end process;
    ROMEN <= romen_q;
end architecture rtl;
