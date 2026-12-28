-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
--
-- bootrom: the 2 KB boot ROM (U4, AT28C64B; A11 and A12 are tied low). Registered read, one clk after
-- A, like components/rtl/SC613128F.vhd. The contents are in bootrom_pkg, made by tools/mkbootrom.py
-- from the assembled boot ROM (address F800H becomes word 0).
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.bootrom_pkg.ALL;

entity bootrom is
    port (
        clk  : in  std_logic;
        A    : in  std_logic_vector(10 downto 0);
        D    : out std_logic_vector(7 downto 0);
        DOE  : out std_logic;
        nCE  : in  std_logic;                       -- /CE and /OE tied together (/ROM_CS)
        nOE  : in  std_logic
    );
end entity bootrom;

architecture rtl of bootrom is
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if is_x(A) then
                D <= (others => '0');
            else
                D <= boot_image(to_integer(unsigned(A)));
            end if;
        end if;
    end process;
    DOE <= '1' when nCE = '0' and nOE = '0' else '0';
end architecture rtl;
