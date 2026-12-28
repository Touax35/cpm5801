# Tutorial 4: Files, disks and batch jobs

In this tutorial, you copy files with PIP and use the hard disk C:. You also protect a file with STAT and run commands from a SUBMIT file. You need the files `HI.*` from [tutorial 2](02-first-program.md).

## Copy files to another drive

PIP copies files. The destination comes first, then `=`, then the source. A destination with a drive only keeps the names of the files:

```
A>PIP B:=HI.*
COPYING -
HI.BAK
HI.HEX
HI.PRN
HI.COM
HI.ASM

A>DIR B:
B: HI       BAK : HI       HEX : HI       PRN : HI       COM
B: HI       ASM
```

STAT shows the sizes on B::

```
A>STAT B:*.*
 Recs  Bytes  Ext Acc
    2     1k    1 R/W B:HI.ASM
    2     1k    1 R/W B:HI.BAK
    1     1k    1 R/W B:HI.COM
    1     1k    1 R/W B:HI.HEX
    3     1k    1 R/W B:HI.PRN
Bytes Remaining On B: 233k
```

## Copy a file with a new name

Give a full name as the destination. This command copies `HI.ASM` to the hard disk C: as `HELLO.ASM`:

```
A>PIP C:HELLO.ASM=HI.ASM

A>C:
C>DIR
C: HELLO    ASM
C>A:
A>
```

The hard disk C: holds 8 MB and 1024 files. Use it for large work. A floppy disk holds 238 KB and 64 files.

## Use PIP with more than one command

Start PIP without a command. It shows the prompt `*` and runs each command that you type. An empty line ends PIP.

```
A>PIP

*B:COPY.ASM=HI.ASM

*CON:=B:COPY.ASM
; HI.ASM: my first program
        ORG     100H
...

*
A>
```

`CON:` is the console. `CON:=B:COPY.ASM` types the file. In the same way, `LST:=` prints a file to `printer.txt`.

## Protect a file

STAT can make a file read-only (`$R/O`). CP/M then refuses to change or erase it:

```
A>STAT B:COPY.ASM $R/O
B:COPY.ASM set to R/O

A>ERA B:COPY.ASM
Bdos Err On B: File R/O
```

Push any key. CP/M goes back to the prompt. Make the file writable again (`$R/W`), then erase it:

```
A>STAT B:COPY.ASM $R/W
B:COPY.ASM set to R/W

A>ERA B:COPY.ASM
A>
```

## Run a batch job with SUBMIT

A SUBMIT file is a text file of type `SUB`. It contains commands, one on each line. `$1` is the first parameter that you give to SUBMIT, `$2` the second, and so on.

Write `BUILD.SUB` with ED. It assembles, loads and runs a program:

```
A>ED BUILD.SUB
NEW FILE
*i
ASM $1
LOAD $1
$1
^Z

*e
```

Run it with the name of the program as the parameter:

```
A>SUBMIT BUILD HI

A>ASM HI
CP/M-5801 ASSEMBLER VERS 1.0
0113H
0 ERROR(S)
END OF ASSEMBLY

A>LOAD HI
FIRST ADDRESS 0100
LAST  ADDRESS 0112
BYTES READ    0013
RECORDS WRITTEN 01

A>HI
Hello!

A>
```

CP/M shows each command before it runs it. To stop a batch job, push a key while a command runs. CP/M then erases `$$$.SUB`, the file of the commands that are left.

## Exchange files with your computer

Stop the emulator with Ctrl-\. Then use cpmtools in the `build` directory. Copy `os/diskdefs` there first:

```bash
cp os/diskdefs build/
cd build
cpmls -f cpm5801 b.img
cpmcp -f cpm5801 b.img 0:hi.asm hi.asm
cpmcp -T raw -f cpm5801-hd c.img hi.asm 0:hi2.asm
```

The floppy disks use the format `cpm5801`. The hard disk uses the format `cpm5801-hd`. `0:` is user area 0.

## Next

You know the main tools now. The references give the details:

- [Command reference](../reference/commands.md)
- [Utility reference](../reference/utilities.md)
- [Programming guide](../reference/programming.md)
