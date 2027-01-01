# Machine tests

`make test` assembles each `test/NAME.asm` that has a `test/NAME.out` to `build/test/NAME.hex` and runs it with `tools/runtest.sh`. A test passes when the emulator exits with code 0 and the console output equals `test/NAME.out` byte for byte.

| File | Meaning |
|---|---|
| `NAME.asm` | The program. It ends with a write to `EMU_EXIT` (`exit` in `lib.inc`). |
| `NAME.out` | The expected console output. |
| `NAME.in` | Optional. The console input. LF is sent as CR. |
| `NAME.bios` | Optional, empty. The BIOS (`build/os/bios.hex`) is loaded too. |
| `NAME.boot` | Optional, empty. A boot test: `NAME.asm` stands in for the CCP. It is SYSGENed with the BIOS onto A:, and the machine starts from the boot ROM. |
| `NAME.bdos` | Optional, empty. A BDOS test: the BIOS, the BDOS and `ccpstub.asm` are loaded, and the machine starts with the BIOS cold boot, which sets up page zero and goes through the stub to the program at 0100H. |
| `NAME.sys` | Optional. A system test: the CCP, the BDOS and the BIOS are SYSGENed onto A:, `NAME.asm` (at 0100H) is put there as `NAME.COM` with cpmtools (`tools/hex2com.py`), and the machine starts from the boot ROM. `NAME.asm` is optional. The file lists the utilities (`utils/NAME.asm`) to put on A: too. `NAME.in` holds the commands. |
| `NAME.pre`, `NAME.post` | Optional shell scripts, run in `build/test/` with NAME as `$1`, before and after the run (after the SYSGEN of a system test). They use cpmtools (format `cpm5801` from `os/diskdefs`) to put files on B: (`NAME-b.img`) or check them. Without cpmtools the test is skipped. |
| `NAME.hd` | Optional, empty. The hard disk C: is attached too: `NAME-c.img`, made by `NAME.pre` or new. |
| `NAME.lst-out` | Optional. The expected printer output (`printer.txt`). |

Otherwise the program is loaded at 0100H and starts there. Drives A: and B: are new, formatted images in `build/test/`.

| Test | Checks |
|---|---|
| `hello` | Console output and input |
| `disk` | The disk controller: a sector written, read back and compared |
| `nanovid` | The screen driver of the nano board (`os/nano_vid.inc`) on plain RAM: control codes, scroll, colors, reverse, erase, the last cell |
| `bios` | The BIOS entries through the jump table: CONOUT, CONST, SELDSK, SECTRAN, SETTRK, SETSEC, SETDMA, WRITE, READ (B:), an error on a bad sector, LIST |
| `sysboot` | Boot ROM, SYSGEN, cold boot, page zero, warm boot through 0000H |
| `bdoscon` | BDOS console functions 1, 2, 5, 7, 8, 9, 10, 11, 12, 14, 25 through 0005H |
| `bdosfile` | BDOS file functions on B:: make, sequential write past the first extent, close, open, sequential read to end of file, file size, random read and write, search first and next, rename, delete, login vector, DPB. `bdosfile.post` reads the file back with cpmtools |
| `bdostype` | A file put on B: by cpmtools (`bdostype.pre`), opened and typed by the BDOS |
| `system` | The whole system from the boot ROM: CCP prompt, DIR, TYPE, SAVE, REN, ERA (one file, `*.*` with Y), USER, drive change, select error and return to A:, `SYSTEM.COM` with its command tail and FCBs, return by RTN and by warm boot, command errors |
| `dump` | DUMP of a 200-byte file, and of a missing file |
| `stat` | STAT: space left, file sizes (two extents, sorted), DSK:, USR:, DEV:, VAL:, I/O byte assignment, $R/O $R/W $SYS $DIR, d:=R/O |
| `pip` | PIP: wild-card copy to B:, file copy, copy onto itself, join, CON: LST: as source and destination, errors, the `*` mode. `pip.post` compares the copies with cpmtools |
| `submit` | SUBMIT: parameters, `$$`, empty lines, the CCP running `$$$.SUB`, a missing file |
| `crack` | The CRACK game with a seed from the command tail: tries scored with + and -, keys refused (bell), BS, a safe cracked, Y/N, Q to give up, the tally |
| `hdisk` | The hard disk C:: STAT DSK:, a 300 KB file from cpmtools (10 directory entries, 16-bit block numbers), PIP copies to and on C:, ERA, space left. `hdisk.post` checks the copies with cpmtools |
| `ed` | ED: #A, B, T, L, K, C, D, I (inline and insert mode), F, S, errors, E (NAME.BAK), H, Q, a new file |
| `asm` | ASM and LOAD: HELLO.ASM assembled, loaded and run, its listing; errors (M, U, O, S, R) with the listing on the console; FORMS.ASM, every form of every instruction (`tools/mkforms.py`), whose code `asm.post` compares with that of AS5801 |
| `examples` | The example programs of `docs/examples/`: each one assembled with ASM, loaded with LOAD and run |
| `debug` | DDT: DEBUG.COM read and listed (the disassembler), breakpoints, X, G back to the CCP, H, S, D, F, M, I (FCB and tail), R of a missing file, errors, G0 |
| `tbmanual` | The examples of the TBASIC manual (`docs/tbasic/`): the quick start, the 10 lessons and their solutions, `SAVE` and `LOAD` with `DIR`, `TYPE` and `ERA`, the error messages and the techniques. Each example in the manual must be a part of `tbmanual.out` |
| `tbexamples` | The BASIC programs of `docs/examples/`, copied with LF line ends: each one loaded by `TBASIC NAME` and run |
| `tbasic` | TBASIC: `TBASIC B:PRIMES` loads a lowercase program from cpmtools (`tbasic.pre`) and runs it (`@` array, `FOR` in `IF`); expressions, `PRINT` formats and strings, `FOR` with `STEP`, nested `GOSUB`, relations, `RND`, `ABS`, `SIZE`; `HOW?`, `WHAT?` and `SORRY` (direct and in a line), `INPUT` with an error and a retry, a `FOR` that stops an older loop, overflow in `NEXT`, Ctrl-C in a running program, DEL, BS, `}` and Ctrl-U, abbreviations, lowercase; `SAVE`, `NEW`, `LOAD`, a missing file, `BYE`. `tbasic.post` checks the saved file with cpmtools |

## The disks of the nano board

`make test-nano` runs `test/nano.py`. It needs cpmtools. Each test makes the image of a FAT32 card (`machine/tools/fatcard.py`), boots the machine of the nano board from it (`--card`) and types commands. Then it checks the files on B:, C: and D:, and that only sectors of the image files changed. `python3 test/nano.py NAME` runs one test.

| Test | Checks |
|---|---|
| `plain` | PIP and ERA on B:, C: and D:, with the image files in one piece |
| `pieces` | The same, with files in pieces of 3 clusters |
| `large`, `spc128` | The same, with clusters of 32 KB and 64 KB on a large card |
| `single` | Every cluster on its own, clusters of 512 bytes, no partition table |
| `far`, `far-whole` | The end of C:, in pieces and in one piece |
| `missing` | No `b.img`, and a `d.img` with a wrong size: a select error, then A: again |
| `no-a` | No `a.img`: the message of the boot ROM |

## The programs of apps/

`make test-apps` runs `test/apps.py`. It needs cpmtools and `../sdcc-pc1500`. Each test boots CP/M on a pseudo-terminal with the program on B:, types keys and looks at the screen. `python3 test/apps.py NAME` runs one test. The files are in `build/test/apps/`.

| Test | Checks |
|---|---|
| `2048` | A whole game. After each move, the board and the score must follow the rules |
| `cpmtris` | A robot plays until 5 lines are full, or until it loses. The blocks on the screen must be where the robot expects them |
| `zork1` | The commands of `zork.in`, with a fight, `SAVE`, `RESTORE` and a death. `zref.py`, a separate interpreter in Python, must give the same text in each turn. Then a saved game in a new run |
| `advent` | The lamp, the keys, `SUSPEND`, and the saved game in a new run |
| `mazezam` | The title, two steps in level 1, the end |
| `qe` | A file edited, saved and typed |
| `clib` | The C library: arguments, `printf`, `malloc`, files, `exit` (`clib.c`) |
