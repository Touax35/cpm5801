# Tutorial 5: Programs in Tiny BASIC

In this tutorial, you write programs in BASIC with TBASIC, the Tiny BASIC interpreter. An interpreter runs the program text directly. You do not assemble the program. You learn to:

1. Calculate with direct commands.
2. Type a program, list it, run it and correct it.
3. Save the program to a file and load it again.
4. Read values with `INPUT`, and stop a program with Ctrl-C.

Start CP/M with `make run` before you start. If your system disk is older than TBASIC, run `make sysgen` first.

## Start TBASIC

```
A>TBASIC

TINY BASIC

OK
>
```

`OK` tells you that TBASIC is ready. The prompt is `>`.

## Direct commands

A line without a number is a direct command. TBASIC does it at once:

```
>PRINT 2+3*4
    14

OK
>PRINT "HELLO"
HELLO

OK
```

TBASIC calculates with integers from -32767 to 32767. `*` and `/` come before `+` and `-`. `PRINT` shows a number in 6 columns.

## Type a program

A line that starts with a number is a program line. TBASIC keeps it and does not run it. This program shows a table of temperatures:

```
>10 REM CELSIUS TO FAHRENHEIT
>20 FOR C=0 TO 100 STEP 20
>30 PRINT C, C*9/5+32
>40 NEXT C
```

- `REM` is a remark. TBASIC ignores it.
- `FOR` and `NEXT` make a loop. The variable `C` goes from 0 to 100, with steps of 20.
- `PRINT` shows the items of a list. A comma separates the items.

`LIST` shows the program. `RUN` runs it:

```
>LIST
  10 REM CELSIUS TO FAHRENHEIT
  20 FOR C=0 TO 100 STEP 20
  30 PRINT C, C*9/5+32
  40 NEXT C

OK
>RUN
     0    32
    20    68
    40   104
    60   140
    80   176
   100   212

OK
```

## Correct the program

Add a line with an error:

```
>50 PRNT "END"
>RUN
     0    32
    20    68
    40   104
    60   140
    80   176
   100   212
WHAT?
  50 P?RNT "END"

OK
```

`WHAT?` tells you that TBASIC does not understand the line. TBASIC shows the line and puts `?` where it stopped. Here, TBASIC reads `P` as a variable and expects `=`.

To correct a line, type it again with the same number. To add a line between two lines, use a number between their numbers:

```
>50 PRINT "END"
>15 PRINT "     C     F"
>LIST
  10 REM CELSIUS TO FAHRENHEIT
  15 PRINT "     C     F"
  20 FOR C=0 TO 100 STEP 20
  30 PRINT C, C*9/5+32
  40 NEXT C
  50 PRINT "END"

OK
>RUN
     C     F
     0    32
    20    68
    40   104
    60   140
    80   176
   100   212
END

OK
```

To delete a line, type its number only:

```
>50

OK
```

Before you push Enter, Backspace removes the last character, and Ctrl-U removes the line.

## Save and load the program

`SAVE` writes the program to a file of type `BAS`. `BYE` goes back to CP/M:

```
>SAVE TEMP

OK
>BYE

A>TYPE TEMP.BAS
  10 REM CELSIUS TO FAHRENHEIT
  15 PRINT "     C     F"
  20 FOR C=0 TO 100 STEP 20
  30 PRINT C, C*9/5+32
  40 NEXT C
```

The file is a text file. So you can also change it with ED.

Give the name of the file after `TBASIC` to load the program at the start:

```
A>TBASIC TEMP

TINY BASIC

OK
>RUN
     C     F
     0    32
    20    68
    40   104
    60   140
    80   176
   100   212

OK
```

In TBASIC, `LOAD TEMP` does the same thing.

## Read values

`NEW` deletes the program. This program reads a temperature and converts it:

```
>NEW

OK
>10 INPUT "CELSIUS"C
>20 PRINT C*9/5+32
>30 GOTO 10
>RUN
CELSIUS:37
    98
CELSIUS:-40
   -40
CELSIUS:*5
WHAT?
CELSIUS:100
   212
CELSIUS:
OK
```

- `INPUT` shows the text, then `:`, and waits for a value. The value goes into `C`.
- `GOTO 10` goes back to line 10. So the program does not stop.
- If the value has an error, TBASIC shows the error and asks again.
- At `CELSIUS:`, push Ctrl-C. TBASIC stops the program and shows `OK`. Ctrl-C also stops a program that does not wait for a value.

In TBASIC, Ctrl-C does not go back to CP/M. Type `BYE` to go back to CP/M:

```
>BYE

A>
```

## Next

- The [TBASIC manual](../tbasic/README.md) has 10 lessons with exercises, techniques and a list of the error messages.
- The [Tiny BASIC reference](../reference/tbasic.md) gives all commands, functions and messages.
- The [example programs](../examples/README.md#basic-programs) contain four BASIC programs: a sieve for prime numbers, a game, the towers of Hanoi and a multiplication table.
