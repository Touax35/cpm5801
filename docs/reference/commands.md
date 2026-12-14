# Command reference

The CCP (console command processor) reads the commands after the prompt `A>`. The CCP of CP/M-5801 is a translation of the CCP of CP/M 2.2. It has the same commands and messages.

## Command line

A command line has up to 127 characters. The CCP changes lowercase letters to uppercase. The first word is the command. The rest of the line is the command tail.

| Term | Meaning |
|---|---|
| `d:` | A drive letter, `A:` to `P:`. CP/M-5801 has A:, B:, C: and D:. |
| `ufn` | An unambiguous file name, without wildcards: `d:NAME.TYP` |
| `afn` | An ambiguous file name. `?` matches one character. `*` fills the rest of the name or of the type with `?`. |

If the CCP cannot do a command, it types the command with a question mark: `FOO?`.

## d: (change the drive)

```
A>B:
B>
```

Makes drive d: the current drive. The prompt shows the new drive. If the drive does not exist, the BDOS shows `Bdos Err On d: Select`. After a key, CP/M goes back to A:.

## DIR

```
DIR
DIR d:
DIR afn
```

Shows the files of the current user area that match `afn`. Without a name, `DIR` shows all files (`*.*`). The files with the system attribute (`$SYS`, set with STAT) do not show. If no file matches, `DIR` shows `NO FILE`.

```
A>DIR D*.COM
A: DDT      COM : DUMP     COM
```

## ERA

```
ERA afn
```

Erases the files that match `afn` in the current user area. For `ERA *.*`, the CCP asks `ALL (Y/N)?` first. If no file matches, `ERA` shows `NO FILE`. A read-only file causes `Bdos Err On d: File R/O`.

## TYPE

```
TYPE ufn
```

Types a text file on the console. TYPE stops at the first Ctrl-Z (1AH). Push any key to stop TYPE before the end. If the disk has an error, TYPE shows `READ ERROR`.

## REN

```
REN newufn=oldufn
```

Gives a new name to a file. If a file with the new name exists, REN shows `FILE EXISTS`. If the old file does not exist, REN shows `NO FILE`.

## SAVE

```
SAVE n ufn
```

Writes n pages of memory to a file. A page is 256 bytes. The memory starts at 0100H. Use SAVE after a program, for example DDT, put code in memory. If the disk is full, SAVE shows `NO SPACE`.

## USER

```
USER n
```

Selects user area n, 0 to 15. The files of each user area are separate. CP/M starts in user area 0. A warm boot keeps the user area.

## Programs

```
NAME tail
d:NAME tail
```

Loads `NAME.COM` from the current drive, or from drive d:, at 0100H. Then the CCP calls it at 0100H. Before the call, the CCP prepares page zero:

| Address | Contents |
|---|---|
| 005CH | An FCB (file control block) with the first file name of the tail |
| 006CH | The second file name of the tail (16 bytes) |
| 0080H | The length of the tail, then the tail in uppercase |

The [programming guide](programming.md#start-of-a-program) gives the details. A program returns to the CCP with `RTN`, or with a jump to 0000H (a warm boot).

If the file does not exist, the CCP shows `NAME?`. If the program is too large for the memory, the CCP shows `BAD LOAD`.

## Warm boot

Push Ctrl-C at the start of a line. CP/M loads the CCP and the BDOS again from drive A:, resets the disk system, and shows the prompt. A disk that STAT made read-only becomes writable again.

## Batch files

If the file `A:$$$.SUB` exists, the CCP reads its commands before the console. SUBMIT makes this file. See [SUBMIT](utilities.md#submit).
