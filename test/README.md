# Machine tests

`make test` assembles each `test/NAME.asm` to `build/test/NAME.hex` and runs it with `tools/runtest.sh`. A test passes when the emulator exits with code 0 and the console output equals `test/NAME.out` byte for byte.

| File | Meaning |
|---|---|
| `NAME.asm` | The program. It ends with a write to `EMU_EXIT` (`exit` in `lib.inc`). |
| `NAME.out` | The expected console output. |
| `NAME.in` | Optional. The console input. LF is sent as CR. |
| `NAME.bios` | Optional, empty. The BIOS (`build/os/bios.hex`) is loaded too. |
| `NAME.boot` | Optional, empty. A boot test: `NAME.asm` stands in for the CCP. It is SYSGENed with the BIOS onto A:, and the machine starts from the boot ROM. |
| `NAME.lst-out` | Optional. The expected printer output (`printer.txt`). |

Without `NAME.boot`, the program is loaded at 0100H and starts there. Drives A: and B: are new, formatted images in `build/test/`.

| Test | Checks |
|---|---|
| `hello` | Console output and input |
| `disk` | The disk controller: a sector written, read back and compared |
| `bios` | The BIOS entries through the jump table: CONOUT, CONST, SELDSK, SECTRAN, SETTRK, SETSEC, SETDMA, WRITE, READ (B:), an error on a bad sector, LIST |
| `sysboot` | Boot ROM, SYSGEN, cold boot, page zero, warm boot through 0000H |
