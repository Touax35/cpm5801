# RTL model

The goal is a VHDL model of the whole board that runs the boot ROM and CP/M, by reuse of the chip models of the `pc1500` repository. The model is the same netlist as [the schematic](../kicad/), so a test that passes on it says something about the board.

## Reuse

| Piece | Where | Note |
|---|---|---|
| LH5801 | `pc1500/components/rtl/LH5801.vhd` (and `LH5801_core.vhd`) | The CPU. Generic `CLK_PER_POS` sets the clock ratio. |
| LH5810 | `pc1500/components/rtl/LH5810.vhd` (and `LH5810_core.vhd`) | Ports: CS0, CS1, nCS2 (active low), RS, D_I / D_O / D_OE, RW, ME0, ME1, DME0, DME1, W0, W1, WAIT_OUT, INT_OUT, IRQ, CL0, SD0, CL1, SD1, LC, P_PHI, PA, PB, PC |
| UART, port and bus checkers | `pc1500/components/tb/` (`vcUartRX`, `vcUartTX`, `vcPort`, `vcCPUbus`) | For the testbench |
| Board example | `pc1500/devices/pc1500/rtl/PC1500_core.vhd` | Shows how the two chips, the RAM and the decoder are connected on a real board |
| Constants | `machine/rtl/cpm5801_pkg.vhd` | Addresses, bits and disk layout. Use it in the model and the tests. |

## What is built (`machine/rtl/`)

| File | Content |
|---|---|
| `cpm5801_pkg.vhd` | Constants (addresses, register and port bits, disk layout) |
| `cpm5801_core.vhd` | The board: the netlist of the schematic, no tri-state. LH5801 and LH5810 from `pc1500`, a data-bus multiplexer as in `PC1500_core.vhd` |
| `cpm5801_decode.vhd` | U5-U10, gate by gate: `/IO_PIO`, `/IO_ROMOFF`, `/ROM_CS`, `/RAM_CE1`, RAM CE2 (JP9 is a generic), the `ROMEN` flip-flop |
| `sram128k.vhd` | U3: 128 KB, A16 = ME1, synchronous write, registered read (like `HM6116.vhd`) |
| `bootrom.vhd` | U4: 2 KB, contents from `bootrom_pkg`, which `tools/mkbootrom.py` makes from `boot.hex` |

The microSD card is not in the core: the core has the SPI pins. `tb/sd_card_model.vhd` is a card in SPI mode 0 (CMD0, 8, 16, 17, 24, 55, ACMD41, CMD58, SDHC) for the simulation.

Software for the simulation is in `machine/sw/`: `boot.asm` is the boot ROM of this board (LH5810 init, banner, SD init, block read, `ROM_OFF`, jump); `payload_sim.asm` is a test payload that the boot loads from block 0.

## Run

```bash
machine/tools/cpm5801_sim.sh          # build and run, exit 0 = PASS (about 15 s)
TRACE=true machine/tools/cpm5801_sim.sh   # also print each SD command
VCD=/tmp/cpm.vcd machine/tools/cpm5801_sim.sh
```

The script needs GHDL (`GHDL=` or on PATH), the sibling repositories `cpu5801`, `pc1500` and `as5801` (built: `make -C as5801/asxmak/linux/build as5801 aslink`), and python3. It builds in `build/rtl`.

`tb/tb_cpm5801.vhd` reads the console (9600 Bd, 8N2) and checks these lines, in order, and the state of the board at the end:

| Line | What it shows |
|---|---|
| `CP/M-5801` | Reset vector in the ROM, LH5810 select, serial transmit at 9600 Bd |
| (SD commands) | The soft SPI works: CMD0, CMD8, ACMD41, CMD58, CMD17 |
| `SYSTEM` | The block was loaded to D800H, `ROM_OFF` worked, and the payload runs |
| `RAM OK` | F800H-FFFFH is RAM after `ROM_OFF`; ME0 and ME1 are two different RAMs |
| `WAIT RX` then `INT OK` | A start bit on the console input sets IF1, INT drives MI, and the CPU takes the vector at FFF8H |
| `DONE` | End. The testbench also checks: ROMEN = 0, one block read, no write, card deselected |

A mutation (ROMEN never cleared) makes the run fail with `RAM BAD`, so the test sees the ROM overlay.

Synthesis: `cpm5801_decode` and `bootrom` pass GHDL `--synth` and Yosys `check -assert`, with no latch and no tri-state. The whole core was not synthesised: Yosys turns the 128 KB array into flip-flops. On an FPGA the array maps to block RAM.

## Not done

- `ACMD41_IDLE`, SD writes (CMD24) and the full 20-block boot (`bootcfg.inc`) are not run in the simulation (each block takes about 15 s of host time); `tools/mksw.sh OUT real` assembles the real boot.
- The aux and printer lines are wired but not tested.

## Fidelity

The CPU model `cpu5801` is **not cycle-accurate**: for example `NOP` takes 2 ΦOS periods where the chip takes 5 cycles (see `pc1500/components/tb/lht/chip-xfail.txt`). Because of that:

- The simulation can check the **logic**: the decoding, the reset, `ROM_OFF`, register access, the SPI protocol, the order of events, and CP/M itself.
- It **cannot check the timing of a software UART**. The soft-RX of the console and the aux lines must be tested with a model of the LH5801 that has correct cycle counts, or on the board.
- For simulation use a console input that does not depend on software timing (for example a testbench that sets IF1 and the data in a register-level stub), and say so in the test.

## Test plan: still to do

Covered by `tb_cpm5801`: reset vector, ROM overlay and `ROM_OFF`, ME0/ME1 RAMs, console transmit, SD read, PB7 interrupt (logic only). Still to do, each as a testbench that ends with an assertion:

1. **ROM_OFF glitches:** a read of F010H-F01FH does not clear `ROMEN`. Only a write does.
2. **LH5810 select:** F000H of ME0 and F010H of ME1 do not reach the chip.
3. **LH5810 registers:** write and read back DDA, DDB, OPA, OPC, MSK.
4. **Full boot:** the 20 blocks of a real system image load, the BIOS for this board starts, and the console shows the `A>` prompt. This needs the BIOS (see [software.md](software.md)).
5. **SD write** (CMD24), the aux and the printer lines.
