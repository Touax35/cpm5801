-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
--
-- sram128k: the 128 KB static RAM of the board (U3, AS6C1008-55), no tri-state.
-- Same style as components/rtl/HM6116.vhd of the pc1500 repository:
--   * the write is synchronous: one word per rising clk while the chip is selected and /WE = 0, so the
--     word holds the last bus value; clk must be much faster than the bus cycle;
--   * the read is registered: DO is the word at A, one clk later;
--   * the data bus is split into DI (write data), DO (read data) and DOE ('1' = the chip drives it).
-- Pins: A16 is the CPU output ME1, so the first 64 KB are ME0 and the second are ME1.
-- Power-up contents are zero (a simulation convention; the real RAM is undefined).
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity sram128k is
    port (
        clk  : in  std_logic;                       -- write and read clock
        A    : in  std_logic_vector(16 downto 0);   -- A16 = ME1
        DI   : in  std_logic_vector(7 downto 0);
        DO   : out std_logic_vector(7 downto 0);
        DOE  : out std_logic;
        nCE1 : in  std_logic;                       -- chip enable 1, active low
        CE2  : in  std_logic;                       -- chip enable 2, active high
        nOE  : in  std_logic;                       -- output enable, active low
        nWE  : in  std_logic                        -- write enable, active low
    );
end entity sram128k;

architecture rtl of sram128k is
    type ram_t is array (0 to 131071) of std_logic_vector(7 downto 0);
begin
    process (clk)
        variable ram : ram_t := (others => (others => '0'));
        variable sel : boolean;
    begin
        if rising_edge(clk) then
            sel := (nCE1 = '0') and (CE2 = '1') and not is_x(A);
            if sel and nWE = '0' then
                ram(to_integer(unsigned(A))) := DI;
            end if;
            if not is_x(A) then
                DO <= ram(to_integer(unsigned(A)));
            else
                DO <= (others => '0');
            end if;
        end if;
    end process;
    DOE <= '1' when nCE1 = '0' and CE2 = '1' and nOE = '0' and nWE = '1' else '0';
end architecture rtl;
