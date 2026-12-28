-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
--
-- Testbench of cpm5801_core: the boot ROM (sw/boot.asm) starts the board, prints the banner on the console,
-- starts the SD card model, loads block 0 (sw/payload_sim.asm) and removes the ROM; the payload then checks
-- the RAM and the PB7 interrupt. The testbench reads the console (9600 Bd, 8N2: 128 pOS per bit), sends a
-- start bit when the payload asks, and checks the lines in order and the state of the board.
--
-- Not checked here: the timing of a software UART receive. The CPU model is not cycle-accurate (doc/rtl.md).
-- generics: SD_FILE = the card contents (tools/mksdhex.py); CLK_PER_POS = SYSCLK periods per pOS.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.cpm5801_pkg.all;

entity tb_cpm5801 is
    generic (
        SD_FILE     : string   := "sd.hex";
        CLK_PER_POS : positive := 8;
        TIMEOUT     : time     := 400 ms;
        TRACE       : boolean  := false
    );
end entity tb_cpm5801;

architecture sim of tb_cpm5801 is
    constant CLK_T    : time := 10 ns;
    constant BIT_T    : time := CLK_T * CLK_PER_POS * POS_PER_BIT;   -- one serial bit

    signal clk        : std_logic := '0';
    signal resetn     : std_logic := '0';
    signal con_tx, con_rts_n, aux_tx, lpt_stb_n, led : std_logic;
    signal con_rx_in  : std_logic := '1';
    signal lpt_d      : std_logic_vector(7 downto 0);
    signal sd_sck, sd_mosi, sd_cs_n, sd_miso : std_logic;
    signal tp_ad      : std_logic_vector(15 downto 0);
    signal tp_data    : std_logic_vector(7 downto 0);
    signal tp_me0, tp_me1, tp_rwn, tp_romen, tp_pos, ext_pc0 : std_logic;
    signal sd_reads, sd_writes, sd_last : natural;
    signal done       : boolean := false;
    signal send_rx    : boolean := false;      -- the payload is waiting: send a start bit

    type str_array is array (natural range <>) of string(1 to 9);
    constant EXPECT : str_array := (
        "CP/M-5801", "SYSTEM   ", "RAM OK   ", "WAIT RX  ", "INT OK   ", "DONE     ");
    type nat_array is array (0 to 5) of natural;
    constant LEN    : nat_array := (9, 6, 6, 7, 6, 4);
begin
    clk <= not clk after CLK_T / 2 when not done else '0';

    dut : entity work.cpm5801_core
        generic map (CLK_PER_POS => CLK_PER_POS)
        port map (
            RESETn => resetn, SYSCLK => clk,
            CON_TX => con_tx, CON_RX_IN => con_rx_in, CON_RTS_N => con_rts_n,
            AUX_TX => aux_tx, AUX_RX_IN => '1',
            LPT_D => lpt_d, LPT_STB_N => lpt_stb_n, LPT_BUSY => '0',
            SD_SCK => sd_sck, SD_MOSI => sd_mosi, SD_CS_N => sd_cs_n, SD_MISO => sd_miso, SD_DET => '0',
            LED_DISK => led,
            EXT_PB => "000", EXT_PC0 => ext_pc0, EXT_IRQ => '0', CPU_IN => x"00",
            TP_AD => tp_ad, TP_ME0 => tp_me0, TP_ME1 => tp_me1, TP_RWN => tp_rwn,
            TP_DATA => tp_data, TP_ROMEN => tp_romen, TP_POS => tp_pos);

    card : entity work.sd_card_model
        generic map (NBLOCKS => 8, INIT_FILE => SD_FILE, TRACE => TRACE)
        port map (SCK => sd_sck, MOSI => sd_mosi, CS_N => sd_cs_n, MISO => sd_miso,
                  READS => sd_reads, WRITES => sd_writes, LAST_WR => sd_last);

    reset_p : process
    begin
        resetn <= '0';
        wait for 20 * CLK_T * CLK_PER_POS;       -- more than 3 pOS periods
        resetn <= '1';
        wait;
    end process;

    -- the console: 8N2 on CON_TX
    console : process
        variable ch   : std_logic_vector(7 downto 0);
        variable line_s : string(1 to 80);
        variable n    : natural := 0;
        variable idx  : natural := 0;          -- the line that is expected
        variable ok   : boolean := true;
    begin
        wait until resetn = '1';
        loop
            wait until falling_edge(con_tx);
            wait for BIT_T + BIT_T / 2;          -- the middle of data bit 0
            for i in 0 to 7 loop
                ch(i) := con_tx;
                wait for BIT_T;
            end loop;
            -- we are in the middle of the first stop bit
            assert con_tx = '1' report "framing error" severity failure;
            if ch = x"0D" then
                null;
            elsif ch = x"0A" and n = 0 then
                null;                            -- an empty line (the banner starts with CR LF)
            elsif ch = x"0A" then
                report "console: " & line_s(1 to n);
                if idx <= 5 then
                    if n /= LEN(idx) or line_s(1 to n) /= EXPECT(idx)(1 to LEN(idx)) then
                        report "FAILED: expected line " & integer'image(idx) & " '" & EXPECT(idx)(1 to LEN(idx)) &
                               "', got '" & line_s(1 to n) & "'" severity failure;
                    end if;
                    if idx = 3 then send_rx <= true; end if;
                    if idx = 5 then
                        -- the end: check the state of the board
                        assert tp_romen = '0' report "FAILED: the boot ROM is still on" severity failure;
                        assert sd_reads = 1 report "FAILED: blocks read: " & integer'image(sd_reads) severity failure;
                        assert sd_writes = 0 report "FAILED: the card was written" severity failure;
                        assert sd_cs_n = '1' report "FAILED: the card is still selected" severity failure;
                        report "PASS: cpm5801 boot, " & integer'image(sd_reads) & " block read";
                        done <= true;
                        finish;
                    end if;
                    idx := idx + 1;
                end if;
                n := 0;
            else
                n := n + 1;
                line_s(n) := character'val(to_integer(unsigned(ch)));
            end if;
        end loop;
    end process;

    -- a start bit on the console receive line, when the payload waits
    rx_p : process
    begin
        wait until send_rx;
        wait for 50 us;
        con_rx_in <= '0';                         -- the start bit, then 'A' (41H), LSB first, stop
        wait for BIT_T;
        for i in 0 to 7 loop
            con_rx_in <= '1' when (65 / 2**i) mod 2 = 1 else '0';
            wait for BIT_T;
        end loop;
        con_rx_in <= '1';
        wait;
    end process;

    watchdog : process
    begin
        wait for TIMEOUT;
        report "FAILED: timeout, the boot did not finish (reads=" & integer'image(sd_reads) & ")" severity failure;
    end process;
end architecture sim;
