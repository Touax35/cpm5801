-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
--
-- cpm5801_core: the CP/M-5801 board (kicad/, rev 0.2), with no tri-state. Same netlist as the schematic:
--   cpu sheet  U1 LH5801                       -> LH5801 of components/rtl (pc1500 repository)
--   io sheet   U2 LH5810, U11 inverters         -> LH5810_core of components/rtl
--   mem sheet  U3 RAM, U4 boot ROM, decoder     -> sram128k, bootrom, cpm5801_decode
--   sd sheet   microSD, level shifters          -> not here: the card is outside (tb/sd_card_model.vhd)
-- Modelled as in devices/pc1500/rtl/PC1500_core.vhd:
--   * SYSCLK is a fast clock (the clock of the RAM and ROM, and the CPU model clock; pOS = SYSCLK / CLK_PER_POS);
--   * the data bus is a multiplexer: each device gives its data and an enable, the bus is the OR of the enabled
--     data, and 00 when no device is enabled. The CPU reads the bus without its own drive (see PC1500_core);
--   * the LH5810 INT pin level is "not INT_OUT" and drives MI.
-- The pin polarity follows doc/io.md: the console and aux receive inputs go through the 74HCT14 inverters
-- (U11), so the start bit is a rising edge on PB7 / PB3. The LH5810 serial output SD0 goes straight to J2.
library ieee;
use ieee.std_logic_1164.all;
use work.cpm5801_pkg.all;

entity cpm5801_core is
    generic (
        CLK_PER_POS     : positive := 8;        -- SYSCLK periods per pOS period (LH5801 model)
        CE2_FROM_LH5810 : boolean  := true      -- JP9
    );
    port (
        RESETn     : in  std_logic;             -- reset button / power-on, active low
        SYSCLK     : in  std_logic;

        -- console, J2 (TTL, idle high)
        CON_TX     : out std_logic;             -- LH5810 SD0
        CON_RX_IN  : in  std_logic;
        CON_RTS_N  : out std_logic;             -- PC7, active low

        -- aux, J3
        AUX_TX     : out std_logic;             -- PC5
        AUX_RX_IN  : in  std_logic;             -- PB3 through an inverter

        -- printer, J4
        LPT_D      : out std_logic_vector(7 downto 0);   -- PA0..PA7
        LPT_STB_N  : out std_logic;             -- PC4
        LPT_BUSY   : in  std_logic;             -- PB2

        -- microSD (5 V side of the level shifters)
        SD_SCK     : out std_logic;             -- PC1
        SD_MOSI    : out std_logic;             -- PC2
        SD_CS_N    : out std_logic;             -- PC3
        SD_MISO    : in  std_logic;             -- PB0
        SD_DET     : in  std_logic;             -- PB1, low = a card is in

        LED_DISK   : out std_logic;             -- PC6

        -- J5, extension of the LH5810
        EXT_PB     : in  std_logic_vector(6 downto 4);
        EXT_PC0    : out std_logic;
        EXT_IRQ    : in  std_logic;
        -- J1, the CPU inputs IN0..IN7
        CPU_IN     : in  std_logic_vector(7 downto 0);

        -- test points
        TP_AD      : out std_logic_vector(15 downto 0);
        TP_ME0     : out std_logic;
        TP_ME1     : out std_logic;
        TP_RWN     : out std_logic;
        TP_DATA    : out std_logic_vector(7 downto 0);
        TP_ROMEN   : out std_logic;
        TP_POS     : out std_logic
    );
end entity cpm5801_core;

architecture rtl of cpm5801_core is
    signal reset_h  : std_logic;                -- RESET net, active high (CPU pin 1 and LH5810 pin 44)
    signal ad       : std_logic_vector(15 downto 0);
    signal me0, me1, rwn, pos, ha : std_logic;
    signal dbus, ext_bus, cpu_do : std_logic_vector(7 downto 0);
    signal cpu_oe   : std_logic;
    signal wait_s, int_out, mi_s : std_logic;

    signal dme0, dme1 : std_logic;
    signal nio_pio, nio_romoff, nrom_cs, nram_ce1, ram_ce2, romen : std_logic;

    signal rom_do, ram_do, lh_do : std_logic_vector(7 downto 0);
    signal rom_oe, ram_oe, lh_oe : std_logic;
    signal ram_noe   : std_logic;

    signal pa_o, pa_oe, pa_i, pb_i, pb_o, pb_oe, pc : std_logic_vector(7 downto 0);
    signal sd0_s     : std_logic;

    -- unused outputs of the CPU
    signal h_u : std_logic_vector(7 downto 0);
    signal pu_u, pv_u, disp_u, opf_u, bak_u, od_u, pphi_u, bfo_u : std_logic;
begin
    reset_h <= not RESETn;

    -- U1: LH5801 ----------------------------------------------------------------------------
    u_cpu : entity work.LH5801
        generic map (CLK_PER_POS => CLK_PER_POS)
        port map (
            clk => SYSCLK, RESETn => RESETn, XL => "00",
            pOS => pos, wWAIT => wait_s, HA => ha,
            AD => ad, ME0 => me0, ME1 => me1,
            D_in => ext_bus, D_out => cpu_do, D_oe => cpu_oe,
            INN => CPU_IN, RWn => rwn,
            NMI => '0', MI => mi_s,
            HINn => ha, H => h_u,
            VA => '0', VB => '0', VM => '0', VDIS => '0',
            PU => pu_u, PV => pv_u, DISP => disp_u,
            OPF => opf_u, BAK => bak_u, BRQ => '0', OD => od_u,
            Pphi => pphi_u, BFO => bfo_u, BFI => '0');

    -- the LH5810 INT pin is high on a request; R5 holds it low otherwise
    mi_s <= not int_out;

    -- decoder -------------------------------------------------------------------------------
    u_dec : entity work.cpm5801_decode
        generic map (CE2_FROM_LH5810 => CE2_FROM_LH5810)
        port map (RESETn => RESETn, AD => ad, ME0 => me0, ME1 => me1, RWn => rwn,
                  DME0 => dme0, DME1 => dme1,
                  nIO_PIO => nio_pio, nIO_ROMOFF => nio_romoff, nROM_CS => nrom_cs,
                  nRAM_CE1 => nram_ce1, RAM_CE2 => ram_ce2, ROMEN => romen);

    -- U3: RAM, A16 = ME1; /OE = /RD = not R/W; /WE = R/W ----------------------------------------
    ram_noe <= not rwn;
    u_ram : entity work.sram128k
        port map (clk => SYSCLK, A => me1 & ad, DI => dbus, DO => ram_do, DOE => ram_oe,
                  nCE1 => nram_ce1, CE2 => ram_ce2, nOE => ram_noe, nWE => rwn);

    -- U4: boot ROM -------------------------------------------------------------------------
    u_rom : entity work.bootrom
        port map (clk => SYSCLK, A => ad(10 downto 0), D => rom_do, DOE => rom_oe,
                  nCE => nrom_cs, nOE => nrom_cs);

    -- U2: LH5810 ----------------------------------------------------------------------------
    -- pin values of the ports: PA is only an output here; PB is read from the pins.
    pa_i <= pa_o and pa_oe;
    pb_i <= (not CON_RX_IN)        -- PB7: console receive, through U11
          & EXT_PB(6 downto 4)     -- PB6..PB4: J5
          & (not AUX_RX_IN)        -- PB3: aux receive, through U11
          & LPT_BUSY               -- PB2
          & SD_DET                 -- PB1
          & SD_MISO;               -- PB0
    u_io : entity work.LH5810_core
        port map (
            PHI_OS => pos, RESET => reset_h,
            PA_I => pa_i, PA_O => pa_o, PA_OE => pa_oe,
            PB_I => pb_i, PB_O => pb_o, PB_OE => pb_oe,
            PC => pc, P_PHI => '0',
            CS0 => ad(12), CS1 => ad(13), nCS2 => nio_pio,
            RS => ad(3 downto 0),
            D_I => dbus, D_O => lh_do, D_OE => lh_oe, RW => rwn,
            ME0 => me0, ME1 => me1, DME0 => dme0, DME1 => dme1,
            W0 => '0', W1 => '0', WAIT_OUT => wait_s, INT_OUT => int_out,
            IRQ => EXT_IRQ,
            CL0_I => '0', CL0_O => open, CL0_OE => open, SD0 => sd0_s,
            CL1 => '0', SD1 => '1', LC => '0');

    -- data bus ------------------------------------------------------------------------------
    dbus <= ext_bus or cpu_do when cpu_oe = '1' else ext_bus;
    bus_mux : process (all)
        function gate(d : std_logic_vector; en : std_logic) return std_logic_vector is
        begin
            if en = '1' then return d; else return (d'range => '0'); end if;
        end function gate;
    begin
        ext_bus <= gate(rom_do, rom_oe) or gate(ram_do, ram_oe) or gate(lh_do, lh_oe);
    end process bus_mux;

    -- pins ----------------------------------------------------------------------------------
    CON_TX    <= sd0_s;
    CON_RTS_N <= pc(PC_CON_RTS);
    AUX_TX    <= pc(PC_AUX_TX);
    LPT_D     <= pa_o;
    LPT_STB_N <= pc(PC_LPT_STB);
    SD_SCK    <= pc(PC_SD_SCK);
    SD_MOSI   <= pc(PC_SD_MOSI);
    SD_CS_N   <= pc(PC_SD_CS_N);
    LED_DISK  <= pc(PC_LED);
    EXT_PC0   <= pc(PC_FREE);

    TP_AD <= ad;  TP_ME0 <= me0;  TP_ME1 <= me1;  TP_RWN <= rwn;
    TP_DATA <= dbus;  TP_ROMEN <= romen;  TP_POS <= pos;
end architecture rtl;
