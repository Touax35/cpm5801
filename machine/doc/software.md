# Software changes for this machine

The CCP and the BDOS are the same. The boot ROM and the BIOS must be written again for the hardware of [io.md](io.md), because the emulator registers (`CON_*`, `DSK_*`) do not exist on this board. The boot ROM of this board is written: `machine/sw/boot.asm` (it runs in the RTL simulation, see [rtl.md](rtl.md)). The BIOS is not.

## Boot ROM (2 KB, F800H-FFFFH)

1. Set the stack. Disable interrupts (they are off at reset).
2. Write 02H to G (F009H) and reset the divider (F004H). Set DDA, DDB and the output port C to the idle values (/CS high, /STROBE high, /RTS low).
3. Initialise the microSD (see [io.md](io.md)). If there is no card (PB1 high) print a message and stop.
4. Read the 20 blocks of the system tracks into D800H, deblocking is not needed.
5. Write any value to F01FH (ME1) to remove the ROM, and jump to F300H.

The ROM must not rely on RAM before step 1: RAM contents are random at power on.

## BIOS

- **Console:** `CONOUT` writes L and waits for the end of transmit. `CONST` and `CONIN` use the queue filled by the interrupt handler on PB7.
- **Interrupt:** MI is at FFF8H. Write its jump into the vector page. The handler reads IF (F00BH) to know the cause, receives the byte, and clears the flag.
- **Disks:** `SELDSK`, `SETTRK`, `SETSEC`, `SETDMA`, `READ`, `WRITE` map a 128-byte sector to a card block with the layout in [io.md](io.md) and a 512-byte buffer. The BIOS must flush a block it changed before it reads another one.
- **LIST, PUNCH, READER:** as in [io.md](io.md).
- **Size:** the BIOS must stay below FF00H, because the vector page is above it. Check the size of the new BIOS plus the 512-byte buffer against the memory (the system is built for 64 KB).

## Not the same as the emulator

- There is no `EMU_EXIT` and no host files.
- The tests of `test/` run on the emulator only. A BIOS for this machine needs its own tests: first on an RTL model (see [rtl.md](rtl.md)), then on the board.
- The soft-UART loops need the instruction cycle counts of the LH5801. The assembler listing (`.lst`) shows them in brackets for each instruction, e.g. `[ 7]` for `SJP`. Check them on the chip with an oscilloscope. The RTL CPU model does not keep them.
