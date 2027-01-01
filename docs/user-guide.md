# User guide

This guide tells you how to use CP/M-5801 after you start it. If CP/M-5801 is not built yet, read [Installation](install.md) first.

CP/M-5801 works like CP/M 2.2 on an 8080 or Z80 computer. The commands, the file names and the messages are the same. The programs are different, because they contain LH5801 code. A CP/M program for the 8080 does not run on CP/M-5801.

## The prompt

When CP/M is ready, it shows the prompt:

```
A>
```

The letter is the current drive. You type a command after the prompt and push Enter. CP/M changes lowercase letters to uppercase.

The command line accepts these control keys:

| Key | Action |
|---|---|
| Backspace (Ctrl-H) | Removes the last character |
| Delete (DEL) | Removes the last character and shows it again |
| Ctrl-U or Ctrl-X | Removes the full line |
| Ctrl-R | Types the line again |
| Ctrl-E | Moves to a new line on the screen. The command does not end. |
| Ctrl-P | Starts or stops a copy of the console output to the printer |
| Ctrl-S | Stops the output. Push any key to continue. |
| Ctrl-C | At the start of a line: a warm boot (see below) |

A warm boot loads the command processor again from drive A: and shows the prompt. Use it to stop a program, or after you change a floppy disk.

## Drives

CP/M-5801 has four drives:

| Drive | Image file (`make run`) | Type | Space for files |
|---|---|---|---|
| A: | `build/a.img` | 8-inch floppy disk, with the system | 238 KB |
| B: | `build/b.img` | 8-inch floppy disk | 238 KB |
| C: | `build/c.img` | 8 MB hard disk | 8160 KB |
| D: | `build/apps.img`, if `make apps` made it ([the programs](../apps/README.md)) | 8-inch floppy disk | 238 KB |

To change the current drive, type its letter and a colon:

```
A>C:
C>
```

The system starts from drive A:. CP/M loads a program from the current drive. To use another drive, give it before the name of the program: `A:STAT`.

If you use a drive that does not exist, CP/M shows `Bdos Err On E: Select`. Push any key. CP/M goes back to drive A:.

## File names

A file name has three parts:

```
d:NAME.TYP
```

- `d:` is the drive. If you do not give it, CP/M uses the current drive.
- `NAME` has one to eight characters.
- `TYP` is the type. It has zero to three characters.

CP/M uses the type to know what the file contains:

| Type | Contents |
|---|---|
| `COM` | A program that CP/M can run |
| `ASM` | A source file for the assembler ASM |
| `HEX` | A program in Intel HEX format, from ASM |
| `PRN` | A listing from ASM |
| `SUB` | A list of commands for SUBMIT |
| `BAS` | A program for TBASIC |
| `BAK` | The previous copy of a file that ED changed |
| `$$$` | A temporary file |

Some commands accept an ambiguous file name: a name with wildcards. `?` matches one character. `*` matches the rest of the name or of the type. For example, `*.COM` matches all programs, and `TEST?.ASM` matches `TEST1.ASM` and `TESTA.ASM`.

## User areas

Each drive has 16 user areas, 0 to 15. A user area is a separate group of files on the same disk. CP/M starts in user area 0. The command `USER n` selects user area n. `DIR` shows only the files of the current user area.

## Built-in commands

The command processor contains six commands. They work on every drive, without a program file.

| Command | Action |
|---|---|
| `DIR` or `DIR afn` | Shows the files of the current user area |
| `ERA afn` | Erases files. `ERA *.*` asks `ALL (Y/N)?` first. |
| `TYPE ufn` | Shows a text file on the console |
| `REN new=old` | Gives a new name to a file |
| `SAVE n ufn` | Writes n pages (256 bytes each) from address 0100H to a file |
| `USER n` | Selects user area n |

In this table, `afn` is an ambiguous file name and `ufn` is a name without wildcards. The [command reference](reference/commands.md) gives the full description.

## Programs

Any other command is the name of a program. CP/M loads `NAME.COM` at address 0100H and runs it. The rest of the line goes to the program. If the file does not exist, CP/M shows the command with a question mark:

```
A>FOO
FOO?
```

The system disk contains these programs:

| Program | Use |
|---|---|
| `STAT` | Shows the free space, the file sizes and the disk data. Sets file and disk attributes. |
| `PIP` | Copies files between drives, and to and from the devices |
| `ED` | Edits text files, one line at a time |
| `ASM` | Assembles an LH5801 program from a `.ASM` file |
| `LOAD` | Makes a `.COM` program from the `.HEX` file of ASM |
| `DDT` | Loads a program, runs it step by step, and shows memory and code |
| `DUMP` | Shows a file in hexadecimal |
| `SUBMIT` | Runs the commands of a `.SUB` file |
| `CRACK` | A game: find the combination of a safe |
| `TBASIC` | Tiny BASIC: write and run programs in BASIC. The [TBASIC manual](tbasic/README.md) teaches it to beginners |

The [utility reference](reference/utilities.md) describes each program.

## Devices

CP/M has four logical devices. In CP/M-5801, the emulator connects them to your computer:

| Device | PIP name | Connection |
|---|---|---|
| Console | `CON:` | Your terminal |
| Printer | `LST:` | The file `printer.txt`. The emulator adds the output at its end. |
| Punch | `PUN:` | The file `punch.txt`. The emulator adds the output at its end. |
| Reader | `RDR:` | The file `reader.txt`. After its end, the reader gives Ctrl-Z. |

The files are in the directory where the emulator runs. With `make run`, that is the top directory of the repository.

For example, this command prints a file:

```
A>PIP LST:=REPORT.TXT
```

## Batch files

SUBMIT runs a list of commands from a file. Write the commands in a file of type `SUB`, one command on each line. In the file, `$1` to `$9` are the parameters that you give to SUBMIT.

```
A>TYPE BUILD.SUB
ASM $1
LOAD $1
A>SUBMIT BUILD HELLO
```

SUBMIT writes the commands to the file `A:$$$.SUB`. The command processor then runs them one after the other.

## Files from your computer

Use cpmtools on your computer to copy files to and from a disk image. Stop the emulator first. cpmtools reads the disk formats from the file `os/diskdefs`. Run the commands in the directory that contains `diskdefs`:

```bash
cp os/diskdefs build/
cd build
cpmls -f cpm5801 a.img                    # the files on A:
cpmcp -f cpm5801 a.img notes.txt 0:notes.txt  # to A:, user area 0
cpmcp -f cpm5801 a.img 0:hello.prn .      # copy HELLO.PRN from A:
cpmls -T raw -f cpm5801-hd c.img          # the hard disk C: has its own format
```

For `c.img`, always give `-T raw`. Without it, cpmtools cannot open a new hard disk image.

Text files for CP/M end their lines with CR LF (carriage return and line feed). If the last 128-byte record is not full, the text ends with Ctrl-Z (1AH). Many files from Linux or macOS end their lines with LF only. TYPE and ED expect CR LF. `cpmcp -t` changes the line ends and adds the Ctrl-Z when it copies a text file to a disk.

## Error messages

| Message | Meaning | What to do |
|---|---|---|
| `NAME?` | CP/M did not find `NAME.COM`, or the command has an error | Make sure that the program is on the drive |
| `NO FILE` | `DIR` or `ERA` found no file with that name | |
| `Bdos Err On d: Select` | The drive does not exist | Push a key. CP/M goes back to A:. |
| `Bdos Err On d: Bad Sector` | The disk image has an error | Push Ctrl-C for a warm boot, or another key to ignore the error |
| `Bdos Err On d: R/O` | The program wrote to a read-only drive | Push a key. Then a warm boot makes the drive writable again. |
| `Bdos Err On d: File R/O` | The program wrote to a read-only file | Push a key. Use `STAT d:NAME.TYP $R/W` to make the file writable. |

## Memory

The programs run in the TPA (transient program area). The TPA starts at 0100H and ends at D7FFH, below the command processor. That is 55 KB. A program can also use the memory of the command processor, up to E0FFH. The next warm boot loads the command processor again.

## More information

- [Tutorials](tutorials/README.md): step-by-step lessons
- [Command reference](reference/commands.md) and [utility reference](reference/utilities.md)
- [Programming guide](reference/programming.md): write your own programs
