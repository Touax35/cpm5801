# Commands and keys

## Command line

| Command | Action |
|---|---|
| `d:` | Changes the drive (A: to D:) |
| `DIR [d:][afn]` | Shows files |
| `ERA afn` | Erases files |
| `TYPE ufn` | Shows a text file |
| `REN new=old` | Renames a file |
| `SAVE n ufn` | Saves n pages from 0100H |
| `USER n` | Selects user area 0 to 15 |
| `NAME tail` | Runs `NAME.COM` |

| Key | Action |
|---|---|
| Ctrl-H, DEL | Removes a character |
| Ctrl-U, Ctrl-X | Removes the line |
| Ctrl-R, Ctrl-E | Types the line again, or goes to a new screen line |
| Ctrl-P | Copies the output to the printer, on and off |
| Ctrl-S | Stops the output |
| Ctrl-C | Warm boot, at the start of a line |
| Ctrl-\ | Stops the emulator |

## Utilities

| Command | Action |
|---|---|
| `STAT [d:][afn] [$R/O or $R/W or $SYS or $DIR]` | Free space, file sizes, attributes |
| `STAT d:=R/O`, `STAT DSK:`, `STAT USR:`, `STAT DEV:`, `STAT VAL:` | Drive, disk data, users, devices |
| `PIP dst=src1,src2` | Copies and joins. Devices: `CON:` `LST:` `PUN:` `RDR:` `NUL:` `EOF:` |
| `ED NAME.TYP` | Edits text |
| `ASM NAME[.shp]` | Assembles. s, h, p: drives of source, HEX and PRN |
| `LOAD NAME` | Makes `NAME.COM` from `NAME.HEX` |
| `DDT [NAME.TYP]` | Debugs |
| `DUMP NAME.TYP` | Shows a file in hexadecimal |
| `SUBMIT NAME p1 p2` | Runs `NAME.SUB`. `$1` to `$9`, `$$`, `^X` |
| `TBASIC [NAME]` | Tiny BASIC |

## ED

| Command | Action | Command | Action |
|---|---|---|---|
| `nA` | Append lines | `nD` | Delete characters |
| `nW` | Write lines | `nK` | Delete lines |
| `B`, `-B` | Top, end | `nFtext` | Find |
| `nC` | Move characters | `nSold^Znew` | Substitute |
| `nL` | Move lines | `E` | Save and end |
| `nT`, `nP` | Type lines, pages | `H` | Save and continue |
| `I` | Insert until Ctrl-Z | `Q` | Quit |

## DDT

| Command | Action | Command | Action |
|---|---|---|---|
| `Ds,e` | Dump | `Ha,b` | Sum, difference |
| `Ls,e` | List code | `Gs,b,c` | Go, with breakpoints |
| `Ss` | Set bytes | `X` | Registers |
| `Fs,e,b` | Fill | `Iname`, `R` | Name, read a file |
| `Ms,e,d` | Move | `G0` | Leave |

# Programming

## BDOS calls

UL = function, Y or YL = argument, `SJP 5`. Result in A, or in X for 16 bits. No register stays.

| No. | Function | No. | Function |
|---|---|---|---|
| 0 | Warm boot | 19 | Delete |
| 1 | Console input, A | 20 | Read sequential |
| 2 | Console output, YL | 21 | Write sequential |
| 3 | Reader, A | 22 | Make file |
| 4 | Punch, YL | 23 | Rename |
| 5 | List, YL | 24 | Login vector, X |
| 6 | Direct I/O: YL = FFH, FEH or char | 25 | Current drive, A |
| 7 | Get I/O byte | 26 | Set DMA, Y |
| 8 | Set I/O byte | 27 | Allocation vector, X |
| 9 | Print `$` string, Y | 28 | Write protect drive |
| 10 | Read line, Y = buffer | 29 | Read-only vector, X |
| 11 | Console status: 01H or 0 | 30 | Set attributes |
| 12 | Version: X = 0022H | 31 | DPB address, X |
| 13 | Reset disks | 32 | User area, YL |
| 14 | Select drive, YL | 33 | Read random |
| 15 | Open, Y = FCB | 34 | Write random |
| 16 | Close | 35 | File size |
| 17 | Search first | 36 | Set random record |
| 18 | Search next | 37 | Reset drives, Y |
| | | 40 | Write random, zero fill |

Directory functions (15 to 19, 22, 23, 30) return 0 to 3, or FFH.

Random errors: 1 unwritten record, 2 disk full, 3 cannot close extent, 4 unwritten extent, 5 directory full, 6 past end.

## Page zero and FCB

| Address | Contents | FCB offset | Contents |
|---|---|---|---|
| 0000H | `JMP` BIOS+3 | 0 | Drive |
| 0003H | I/O byte | 1-8 | Name |
| 0004H | User and drive | 9-11 | Type |
| 0005H | `JMP` BDOS | 12 | ex |
| 005CH | FCB 1 | 13-14 | s1, s2 |
| 006CH | FCB 2 | 15 | rc |
| 0080H | Tail, DMA | 16-31 | Blocks |
| 0100H | Program | 32 | cr |
| | | 33-35 | r0, r1, r2 |

## Memory

| Addresses | Contents |
|---|---|
| 0000H-00FFH | Page zero |
| 0100H-D7FFH | TPA |
| D800H-E0FFH | CCP |
| E100H-F2FFH | BDOS |
| F300H-FEFFH | BIOS |
| FF00H-FFFFH | Vectors |

## BIOS entries (offset from F300H)

| Offset | Entry | Offset | Entry | Offset | Entry |
|---|---|---|---|---|---|
| 00 | BOOT | 12 | PUNCH UL | 24 | SETDMA U |
| 03 | WBOOT | 15 | READER A | 27 | READ A |
| 06 | CONST A | 18 | HOME | 2A | WRITE A |
| 09 | CONIN A | 1B | SELDSK UL, X | 2D | LISTST A |
| 0C | CONOUT UL | 1E | SETTRK U | 30 | SECTRAN U, Y, X |
| 0F | LIST UL | 21 | SETSEC U | | |

## Carry rules

After a compare or a subtraction, C set means no borrow. Use `REC` before `ADI` and `SEC` before `SBI`. Code addresses have the high byte first. CP/M data has the low byte first.
