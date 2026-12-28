# Tutorial 1: A first session

In this tutorial, you start CP/M, look at the files on the disks, and use the six built-in commands.

## Start CP/M

In the top directory of the repository, type:

```bash
make run
```

CP/M starts and shows its prompt:

```
CP/M-5801 64K, BIOS 0.1

A>
```

`A>` tells you that drive A: is the current drive.

## Show the files

Type `DIR`:

```
A>DIR
A: ASM      COM : CRACK    COM : DDT      COM : DUMP     COM
A: ED       COM : LOAD     COM : PIP      COM : STAT     COM
A: SUBMIT   COM : TBASIC   COM
```

Each name is a program (type `COM`). The order is the order of the directory on the disk.

To show some files only, give a name with wildcards. `?` matches one character, and `*` matches the rest of the name or the type:

```
A>DIR D*.COM
A: DDT      COM : DUMP     COM
```

## Show the free space

STAT is a program. It shows the free space on the drives that CP/M used since the last warm boot:

```
A>STAT
A: R/W, Space: 205k
```

`R/W` tells you that CP/M can write to the drive. The utilities use 29 KB of the 238 KB of the disk.

Give a file name to STAT to see the size of each file:

```
A>STAT *.COM
 Recs  Bytes  Ext Acc
   56     7k    1 R/W A:ASM.COM
   14     2k    1 R/W A:CRACK.COM
   34     5k    1 R/W A:DDT.COM
    3     1k    1 R/W A:DUMP.COM
   24     3k    1 R/W A:ED.COM
   11     2k    1 R/W A:LOAD.COM
   18     3k    1 R/W A:PIP.COM
   26     4k    1 R/W A:STAT.COM
   10     2k    1 R/W A:SUBMIT.COM
   30     4k    1 R/W A:TBASIC.COM
Bytes Remaining On A: 205k
```

`Recs` is the size in records of 128 bytes. `Bytes` is the space on the disk. The disk gives space in blocks of 1 KB.

## Make a file with SAVE

SAVE writes memory to a file. The memory starts at 0100H, where CP/M loads programs. `SAVE 1 ONE.COM` writes one page (256 bytes):

```
A>SAVE 1 ONE.COM
A>DIR ONE.COM
A: ONE      COM
```

Do not run ONE.COM. Its code is the start of the last program that ran, without the rest.

## Show a file

DUMP shows a file in hexadecimal:

```
A>DUMP ONE.COM

0000 FD 48 84 AE 0D FA 04 AE 0D FB AA 0E E3 6A 19 BE
0010 00 05 AE 0D FC 48 00 4A 81 05 B7 20 89 03 44 9E
...
```

The first column is the position in the file. Your bytes can be different. The file contains the start of STAT, the last program that ran.

TYPE shows a text file. ONE.COM is not text, so use TYPE with text files only. You make a text file in [tutorial 2](02-first-program.md).

## Change the name, then erase the file

```
A>REN TWO.COM=ONE.COM
A>DIR TWO.COM
A: TWO      COM
A>ERA TWO.COM
A>DIR TWO.COM
NO FILE
```

REN takes the new name first, then the old name.

## Use the other drives

Type the letter of a drive and a colon to make it the current drive:

```
A>B:
B>DIR
NO FILE
B>C:
C>DIR
NO FILE
C>A:
A>
```

Drive B: is an empty floppy disk. Drive C: is an empty 8 MB hard disk. The programs are on A:. To run a program from A: while another drive is current, give the drive: `A:STAT`.

## Use the user areas

Each disk has 16 user areas. Files in one user area are not visible from another:

```
A>USER 1
A>DIR
NO FILE
A>USER 0
A>
```

## Stop and start again

Push Ctrl-C at the prompt to do a warm boot. CP/M loads the command processor again and shows the prompt.

Push Ctrl-\ to stop the emulator. The files stay on the disk images in `build/`. The next `make run` starts with the same files.

## Next

In [tutorial 2](02-first-program.md), you write, assemble and run a program.
