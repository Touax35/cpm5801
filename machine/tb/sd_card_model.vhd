-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
--
-- sd_card_model: a microSD card in SPI mode 0, for the testbench (not synthesisable).
-- Commands: CMD0, CMD8, CMD16, CMD17 (read a block), CMD24 (write a block), CMD55, ACMD41, CMD58.
-- The card is SDHC: the argument of CMD17 and CMD24 is a block number. ACMD41 answers "idle" twice,
-- then "ready". The CRC is not checked.
-- INIT_FILE: text, one byte in hex on each line from the start of block 0 (see tools/mksdhex.py);
-- the rest is 00. ACMD41_IDLE is the number of "idle" answers.
-- The model counts the blocks that were read and written (READS, WRITES) and keeps the last write.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity sd_card_model is
    generic (
        NBLOCKS    : positive := 64;
        INIT_FILE  : string   := "";
        ACMD41_IDLE : natural := 2;
        TRACE      : boolean  := false
    );
    port (
        SCK     : in  std_logic;
        MOSI    : in  std_logic;
        CS_N    : in  std_logic;
        MISO    : out std_logic;
        READS   : out natural;
        WRITES  : out natural;
        LAST_WR : out natural                 -- block number of the last write
    );
end entity sd_card_model;

architecture sim of sd_card_model is
    type store_t is array (0 to NBLOCKS * 512 - 1) of std_logic_vector(7 downto 0);
    type queue_t is array (0 to 1023) of std_logic_vector(7 downto 0);
    type state_t is (S_CMD, S_ARG, S_RESP, S_WTOKEN, S_WDATA);
begin
    process
        variable store  : store_t := (others => x"00");
        variable q      : queue_t;
        variable qh, ql : natural := 0;                       -- next byte, number of bytes
        variable st     : state_t := S_CMD;
        variable cmd    : std_logic_vector(7 downto 0);
        variable arg    : std_logic_vector(31 downto 0);
        variable argn   : natural;
        variable app    : boolean := false;                   -- the next command is an application command
        variable idle_n : natural := 0;
        variable nrd, nwr, lastwr : natural := 0;
        variable blk    : natural;
        variable wcnt   : natural;
        variable wbuf   : std_logic_vector(7 downto 0);
        variable rx, tx : std_logic_vector(7 downto 0) := x"FF";
        variable bits   : natural := 0;
        variable l      : line;
        variable b      : std_logic_vector(7 downto 0);
        variable n      : natural := 0;
        file f          : text;
        variable status : file_open_status;

        procedure push(v : std_logic_vector(7 downto 0)) is
        begin
            q(ql) := v;
            ql := ql + 1;
        end procedure;

        procedure respond is
            variable c : natural := to_integer(unsigned(cmd(5 downto 0)));
        begin
            qh := 0; ql := 0;
            push(x"FF");                                     -- one byte before the response
            if app then
                app := false;
                if c = 41 then
                    if idle_n < ACMD41_IDLE then idle_n := idle_n + 1; push(x"01"); else push(x"00"); end if;
                else
                    push(x"04");
                end if;
                return;
            end if;
            case c is
                when 0 =>
                    idle_n := 0;
                    push(x"01");
                when 8 =>
                    push(x"01"); push(x"00"); push(x"00"); push(x"01"); push(x"AA");
                when 16 =>
                    push(x"00");
                when 55 =>
                    app := true; push(x"01");
                when 58 =>
                    push(x"00"); push(x"C0"); push(x"FF"); push(x"80"); push(x"00");
                when 17 =>
                    blk := to_integer(unsigned(arg(30 downto 0)));
                    if blk >= NBLOCKS then
                        push(x"04");
                    else
                        nrd := nrd + 1;
                        push(x"00"); push(x"FF"); push(x"FE");
                        for i in 0 to 511 loop push(store(blk * 512 + i)); end loop;
                        push(x"00"); push(x"00");
                    end if;
                when 24 =>
                    blk := to_integer(unsigned(arg(30 downto 0)));
                    if blk >= NBLOCKS then
                        push(x"04");
                    else
                        push(x"00");
                        st := S_WTOKEN;
                        return;
                    end if;
                when others =>
                    push(x"04");                              -- illegal command
            end case;
            st := S_RESP;
        end procedure;

        procedure byte_in(v : std_logic_vector(7 downto 0)) is
        begin
            -- the byte that goes out next
            if qh < ql then tx := q(qh); qh := qh + 1; else tx := x"FF"; end if;
            case st is
                when S_CMD =>
                    if v(7 downto 6) = "01" then
                        cmd := v; argn := 0; st := S_ARG;
                    end if;
                when S_ARG =>
                    if argn < 4 then
                        arg := arg(23 downto 0) & v;
                        argn := argn + 1;
                    else                                      -- the CRC byte: the command is complete
                        if TRACE then report "sd: CMD" & integer'image(to_integer(unsigned(cmd(5 downto 0)))) & " arg " & integer'image(to_integer(unsigned(arg(30 downto 0)))); end if;
                        respond;
                        if st = S_ARG then st := S_RESP; end if;
                        if qh < ql then tx := q(qh); qh := qh + 1; end if;
                    end if;
                when S_RESP =>
                    if qh >= ql and tx = x"FF" then st := S_CMD; end if;
                    if v(7 downto 6) = "01" then cmd := v; argn := 0; st := S_ARG; end if;
                when S_WTOKEN =>
                    if v = x"FE" then wcnt := 0; st := S_WDATA; end if;
                when S_WDATA =>
                    if wcnt < 512 then
                        store(blk * 512 + wcnt) := v;
                    end if;
                    wcnt := wcnt + 1;
                    if wcnt = 514 then                         -- data and 2 CRC bytes
                        nwr := nwr + 1; lastwr := blk;
                        qh := 0; ql := 0;
                        push(x"05"); push(x"00"); push(x"00"); push(x"FF");
                        st := S_RESP;
                        tx := x"FF";
                    end if;
            end case;
        end procedure;
    begin
        MISO <= '1';
        READS <= 0; WRITES <= 0; LAST_WR <= 0;
        if INIT_FILE /= "" then
            file_open(status, f, INIT_FILE, read_mode);
            if status = open_ok then
                while not endfile(f) and n < NBLOCKS * 512 loop
                    readline(f, l);
                    if l'length > 0 then
                        hread(l, b);
                        store(n) := b;
                        n := n + 1;
                    end if;
                end loop;
                file_close(f);
            else
                report "sd_card_model: cannot open " & INIT_FILE severity failure;
            end if;
        end if;
        loop
            wait on SCK, CS_N;
            if CS_N = '1' then
                bits := 0; st := S_CMD; qh := 0; ql := 0; tx := x"FF"; rx := x"FF";
                MISO <= '1';
            elsif rising_edge(SCK) then
                rx := rx(6 downto 0) & MOSI;
                bits := bits + 1;
                if bits = 8 then
                    bits := 0;
                    byte_in(rx);
                    READS <= nrd; WRITES <= nwr; LAST_WR <= lastwr;
                end if;
            elsif falling_edge(SCK) then
                MISO <= tx(7 - bits);
            end if;
        end loop;
    end process;
end architecture sim;
