# Maintenance guide

This guide gives the procedures to change, build, test and debug CP/M-5801. Read [Internals](internals.md) first for the design.

## Repository layout

| Path | Contents |
|---|---|
| `host/` | The emulator: `cpm_machine.c` and the I/O register map `cpm_io.h` |
| `os/` | The boot ROM, the CCP, the BDOS, the BIOS, the include files and `diskdefs` |
| `utils/` | The utilities. Each `utils/NAME.asm` becomes `NAME.COM`. |
| `test/` | The tests. See `test/README.md`. |
| `tools/` | The build tools |
| `docs/` | This documentation |
| `build/` | All build output. `make clean` removes it. |

## Make targets

| Target | Action |
|---|---|
| `make` | Builds the emulator `build/cpm5801` |
| `make os` | Assembles the boot ROM, the CCP, the BDOS and the BIOS to `build/os/` |
| `make utils` | Assembles the utilities to `build/utils/*.com` |
| `make test` | Builds everything and runs all tests |
| `make run` | Starts CP/M with `build/a.img`, `build/b.img` and `build/c.img` |
| `make sysgen` | Writes the system and the utilities to `build/a.img`. Keeps the other files. |
| `make clean` | Removes `build/` |
| `make help` | Shows the targets |

Each assembly also writes a listing next to the HEX file: `NAME.lst` (from the assembler) and `NAME.rst` (with the final addresses). Use the `.rst` file to find the address of a label.

## After a change

1. Run `make test`. All tests must show `PASS`.
2. If you changed the system or a utility, run `make sysgen` before `make run`. Without it, `build/a.img` keeps the old version.

## Run one test

```bash
make test                                  # builds what the test needs
sh tools/runtest.sh build/cpm5801 build ed # runs the test ed only
```

The output of the run is in `build/test/NAME.got`. If it is equal to `test/NAME.out`, the test passes.

## Add a test

1. Select the kind of test. `test/README.md` describes each kind and its files.
2. Write the files. A test of a utility usually has three files. `NAME.sys` names the utilities to copy. `NAME.pre` puts files on the disk. `NAME.in` contains the commands.
3. Make an empty `test/NAME.out`, then run the test. It fails.
4. Read `build/test/NAME.got` line by line. Make sure that each line is correct.
5. Copy it: `cp build/test/NAME.got test/NAME.out`.
6. Add a line for the test to the table in `test/README.md`.

Do not copy a `.got` file that you did not read. The expected output is the specification of the test.

## Change an expected output

If a change of the code changes the output of a test, the test fails. Compare `test/NAME.out` with `build/test/NAME.got`. If each difference comes from your change, copy the `.got` file to the `.out` file. If a difference has no reason, find the bug first.

## Add a utility

1. Write `utils/NAME.asm`. Start from a short utility, for example `utils/load.asm`. The file needs:

   ```
           .title  name
           .include "cpm.inc"
           .include "util.inc"
           .area   CODE (ABS)
           .org    0x0100
   ```

   At the end, include the routines: `.include "lib.inc"`.
2. Run `make utils`. The Makefile finds the new file. It makes `build/utils/NAME.com`.
3. Run `make sysgen` to put the program on `build/a.img`.
4. Add a system test (`test/NAME.sys`, `.in`, `.out`).
5. Add the utility to `docs/reference/utilities.md` and to the table of programs in `docs/user-guide.md`.

## Change the system

- The memory layout is in `os/cpm.inc`. If you move the CCP, also change `SYSGEN_BASE` in `host/cpm_io.h`. A change of the number of system tracks needs four changes: `SYSTRK` in `os/cpm.inc`, `SYSGEN_TRACKS` in `host/cpm_io.h`, `boottrk` in `os/diskdefs`, and the boot ROM.
- Keep `host/cpm_io.h` and `os/io.inc` the same. They define the I/O registers for C and for the assembler.
- The CCP and the BDOS must stay below the BIOS. After a change, read the end address of each part in `build/os/ccp.rst` and `build/os/bdos.rst`.
- A disk format change needs a change in the BIOS (DPB), in `host/cpm_io.h` (geometry) and in `os/diskdefs`.

## Change the instruction tables

`utils/distab.inc` is generated. Do not edit it. Change `tools/mkdistab.py`, then run `make utils`. After a change of the script or of the instruction list, the Makefile makes the file again. The test `asm` compares all forms of ASM with AS5801. Run it after each change of the tables.

## Update the sibling repositories

```bash
git -C ../sail5801 pull
git -C ../as5801 pull
make clean
make test
```

`sail5801` and `as5801` are separate repositories: this one does not record their versions. Run the tests after each update. A change of the instruction list of AS5801 changes `utils/distab.inc`.

## Debug

| Tool | Use |
|---|---|
| `--trace` | The emulator prints each instruction with the registers on the error output. The output is large. Use it with `--max-steps`. |
| `--max-steps N` | Stops a program that does not end |
| `--adm3a` | Shows the screen codes of an ADM-3A on your terminal. `make run` uses it |
| `--card IMAGE` | The machine of the nano board, with the image of a FAT32 microSD card. Needs `--rom build/os/boot_nano.hex` |
| `--count` | Prints the instructions and the cycles at the end |
| `--mhz N` | Runs at the speed of an LH5801 with a clock of N MHz. The times come from the cycles of the model. The nano board has 3.375 MHz |
| DDT | Debugs a program on CP/M-5801 itself |
| `build/os/*.rst`, `build/utils/*.rst` | The addresses of all labels and instructions |
| `cpmls`, `cpmcp` | Look at the files on a disk image after a run |

To find where a program crashed, run it with `--trace 2> trace.txt`, then read the last lines of `trace.txt`.

## Rules for LH5801 code

These rules cause most bugs. The [programming guide](reference/programming.md#lh5801-notes) gives more.

- After a compare or a subtraction, a set C means no borrow.
- `ADI` and `SBI` use the carry. Clear or set it first.
- `LDI` and `STA` change no flag.
- `STA` and a 16-bit `POP` between a test and its branch keep the flags. `LDA` changes Z.

## Rules for ASxxxx (the build assembler)

AS5801 is ASxxxx with an LH5801 back end. These rules apply to it:

- Macro names ignore case. So no macro can have the name of an instruction, for example `LDX`. The utilities use `ld_x` and `ld_y`.
- In `.ascii`, a text with `"` needs another delimiter: `.ascii /say "hi"/`.
- `#' '` gives an error. Use `#0x20` for a space.
- Constant expressions have 16 bits. A product can overflow without a message.
- `.dw` puts the high byte first.
- `LOP` takes a raw distance: `LOP .+2-label`.
- The `.ds` count must be an absolute value. An expression with a label of the same area is not absolute.

## Documentation

The documentation is in `docs/`, in English. It follows the [Simple English](https://github.com/AminBlg/SimpleEnglish) rules: short sentences, active voice, simple tenses, the modals "can", "will" and "must" only, and one term for one meaning. The repository of these rules contains a linter, `evals/ste_lint.py`:

```bash
git clone https://github.com/AminBlg/SimpleEnglish /tmp/se
python3 /tmp/se/evals/ste_lint.py --type procedural docs/install.md
```

The examples in the tutorials are real output. If you change a message or a utility, run the commands of the tutorials again. Then update the text. The test `examples` assembles and runs the programs in `docs/examples/`. The test `tbexamples` runs the BASIC programs there with TBASIC. The test `tbmanual` runs the examples of the TBASIC manual in `docs/tbasic/`. If you change TBASIC, compare its output with the code blocks of the manual.

## License

All files are under the GPL 3.0 or later. Each source file starts with an `SPDX-License-Identifier` line and a copyright line. Add both to new files.
