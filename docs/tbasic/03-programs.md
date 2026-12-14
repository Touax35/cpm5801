# 3. Work with your programs

This chapter tells you how to change a program, and how to keep it in a file on a disk.

## Change a program

| To | Type | Example |
|---|---|---|
| Add a line | The line, with a new number | `15 PRINT "NEW LINE"` |
| Replace a line | The line, with the number of the old line | `20 PRINT "CHANGED"` |
| Delete a line | The number of the line only | `20` |
| Show the program | `LIST` | `LIST` |
| Show the program from a line | `LIST` and the number | `LIST 100` |
| Delete the program | `NEW` | `NEW` |

The line numbers go from 1 to 32767. TBASIC keeps the lines in the order of their numbers, not in the order that you type them.

TBASIC cannot give new numbers to the lines. So use steps of 10 for your line numbers. Then you have space for 9 new lines between two lines.

If the program is long, `LIST` shows many lines. Push Ctrl-C to stop the list. Use `LIST 200` to start at line 200.

**Important:** `NEW` deletes the program at once. TBASIC does not ask a question first.

## Memory and files

TBASIC keeps your program in memory. `BYE` empties the memory. Stopping the emulator also empties the memory. To keep a program, write it to a file on a disk. A file has a name, for example `DICE.BAS`.

### Save a program

`SAVE` and a name write the program to a file:

```
>10 REM DICE
>20 PRINT "YOU THROW", #2, RND(6)
>SAVE DICE

OK
```

TBASIC adds the type `.BAS` to the name. So the file is `DICE.BAS`, on the current drive (usually A:). If the file exists, `SAVE` replaces it.

To save on another drive, put the drive before the name:

```
>SAVE B:DICE

OK
```

The name has 1 to 8 letters or digits. Do not use spaces. You can give another type, for example `SAVE DICE.TXT`.

### Load a program

`LOAD` and a name delete the program in memory, then read the file:

```
>LOAD DICE

OK
>LIST
  10 REM DICE
  20 PRINT "YOU THROW", #2, RND(6)

OK
```

If the file does not exist, TBASIC shows `HOW?`:

```
>LOAD GAME
HOW?

OK
```

To load a program at the start, type its name after `TBASIC` at the CP/M prompt:

```
A>TBASIC DICE
```

### Show your files

Go back to CP/M with `BYE`. The CP/M command `DIR` shows the files. `*.BAS` selects all files of the type `BAS`:

```
A>DIR *.BAS
A: DICE     BAS
A>DIR B:
B: DICE     BAS
```

A program file is a text file. The CP/M command `TYPE` shows it:

```
A>TYPE DICE.BAS
  10 REM DICE
  20 PRINT "YOU THROW", #2, RND(6)
```

### Delete a file

The CP/M command `ERA` deletes a file. Be careful: CP/M cannot get the file back.

```
A>ERA B:DICE.BAS
A>
```

## Make backups

A backup is a second copy of a file. If you delete or change a file by mistake, you still have the backup. Save important programs on two drives:

```
>SAVE GAME
>SAVE B:GAME
```

Or use a new name for each version: `SAVE GAME1`, `SAVE GAME2`. Then you can go back to an older version.

## Write a program with ED

A `.BAS` file is a text file, so you can also write it with the text editor ED. Each line must start with its number. Lines without a number and empty lines are not loaded. The [utility reference](../reference/utilities.md#ed) explains ED.

## Copy programs from your computer

You can write a program with a text editor on your computer, then copy it to a disk with cpmtools. Stop the emulator first. In the directory of CP/M-5801, type:

```bash
cp os/diskdefs build/
cd build
cpmcp -f cpm5801 a.img ../mygame.bas 0:mygame.bas
```

TBASIC loads files with Windows line ends (CR LF) and files with Linux or macOS line ends (LF). The directory `docs/examples` contains four programs. The [example page](../examples/README.md#basic-programs) tells you how to copy them.

To copy a program from the disk to your computer:

```bash
cpmcp -f cpm5801 a.img 0:dice.bas dice.bas
```

## How large can a program be?

The program and the list `@` share the free memory: about 52 000 bytes. A line uses its characters plus 3 bytes. So a program can have more than 1000 lines. `PRINT SIZE` shows the free memory (32767 at most, because larger numbers do not exist in TBASIC):

```
>PRINT SIZE
 32767

OK
```

## Next

[Chapter 4](04-reference.md) describes each word of TBASIC.
