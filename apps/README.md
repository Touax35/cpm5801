# Programs for CP/M-5801

This directory has games and tools of the CP/M world for CP/M-5801. `make apps` builds them and puts them on the floppy image `build/apps.img`. `make run` then attaches this image as drive D:.

```bash
make apps                # needs ../sdcc-pc1500 and cpmtools
make run MHZ=3.375       # CP/M at the speed of the nano board
```

Then type, for example:

```
A>D:
D>ZM ZORK1
```

For the nano board, run `make apps` and then `make nano`. The programs are then on D: of the card image `build/nano/card.img`.

## The programs

| Command | Program | Made from |
|---|---|---|
| `ZM ZORK1` | Zork I. ZM plays all the version 3 stories of Infocom (`.Z3` files) | New C and LH5801 code. The story is the one that Microsoft published in 2025 |
| `ADVENT` | Colossal Cave Adventure, 350 points | The C source in `sdcc-pc1500`, with a new input and output module |
| `MAZEZAM` | MazezaM, a puzzle game with 42 levels | The C source of Malcolm Tyrrell, in its CP/M version |
| `2048` | 2048, the game of Gabriele Cirulli | New LH5801 code |
| `CPMTRIS` | Cpmtris, a tetris clone | The Z80 source of Russell Marks, translated by hand |
| `QE FILE` | `qe`, a small screen editor with the keys of `vi` | The C source of David Given |

The screen programs use the codes of the ADM-3A terminal. The nano board knows them. On the emulator, the option `--adm3a` shows them on your terminal, and `make run` gives this option.

## Zork and ZM

`ZM NAME` loads `NAME.Z3`. It asks for a key before the start. The time until you type starts the random numbers. `ZM NAME N` starts them with the number N, so the game is the same each time.

`SAVE` and `RESTORE` ask for a file name. ENTER alone takes the name of the story, with the type `SAV`. Put the file on B: or C: if the floppy is full, for example `B:GAME1`.

ZM keeps the first part of the story in memory. It reads the other pages from the disk when it needs them. A turn of Zork I takes about 1 to 3 seconds at 3.375 MHz.

## Adventure

`ADVENT` reads its texts from `ADVENT.DAT`, which must be on the current drive. `SUSPEND` saves the game in `ADVENT.SAV` and stops. The next start asks if you want to go on with it. `ADVENT N` starts the random numbers with N.

## MazezaM

Move with 8, 4, 6 and 2, or with W, A, S and D. Push the rows of blocks to get from the left side to the right side. R starts the level again and costs a life. Q stops.

## 2048

Move with the arrows, with W, A, S and D, or with Ctrl-E, Ctrl-S, Ctrl-D and Ctrl-X. Q stops.

## Cpmtris

K moves left, L moves right, S turns the block, D drops it. The arrows do the same. Q stops.

The speed of the blocks comes from a delay loop, so it depends on the clock. The default is for 3.4 MHz. `CPMTRIS N` is for another clock: N is the clock in MHz, multiplied by 10. The emulator without `MHZ=` runs much too fast for this game.

## qe

`QE FILE` opens a file, or makes a new one. These are the main keys:

| Key | Action |
|---|---|
| `h` `j` `k` `l` | Move. `b` and `w` move by words, `^` and `$` go to the ends of the line |
| `i` `A` `o` `O` | Insert here, at the end of the line, in a new line below, in a new line above. ESC ends it |
| `x` `dd` `dw` `d$` | Delete a character, a line, a word, the rest of the line |
| `r` `cw` `J` | Replace a character, change a word, join two lines |
| `G` | Go to the end of the file |
| `:` | Give commands. `w` saves, `q` quits. An empty line goes back to the text |

`qe` stays in the command line after `w`. Type `q` there, without a second colon.

## Licenses

| Program | License |
|---|---|
| ZM, 2048 | GPL 3 or later, see [LICENSE](../LICENSE) |
| Zork I (`zm/zork1.z3`) | MIT, see [zm/zork1.LICENSE](zm/zork1.LICENSE). "Zork" is a trademark, and the license does not give you rights on the name |
| Cpmtris | GPL 2 or later, see [cpmtris/COPYING](cpmtris/COPYING) |
| MazezaM | GPL, see the start of the source |
| `qe` | BSD, see [qe/COPYING](qe/COPYING) |
| Adventure | Public domain. The new module is under the GPL 3 or later |

The story comes from `COMPILED/zork1.z3` of <https://github.com/historicalsource/zork1>. It is release 119, serial number 880429.

## Tests

`make test-apps` plays the programs on the emulator and looks at the screen. See [test/README.md](../test/README.md).

## Add a program

[c/README.md](../c/README.md) explains how to build a C program. For a screen program in assembly, include `apps/scr.inc`. It has the screen, the keys and the random numbers. `2048/2048.asm` shows how to use it. Add the program to `APPS_COM` in the [Makefile](../Makefile).
