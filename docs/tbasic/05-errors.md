# 5. Errors and problems

Everybody makes errors in programs. This chapter helps you find and correct them.

## The three messages

TBASIC has only three error messages. Each message is a question or an apology:

| Message | Meaning | Common causes |
|---|---|---|
| `WHAT?` | TBASIC does not understand the line. | A word with an error (`PRNT`), a missing bracket or `=`, a `NEXT` or `RETURN` without its `FOR` or `GOSUB`, an empty answer to `INPUT`, two comparisons without brackets |
| `HOW?` | TBASIC understands the line, but cannot do it. | A number larger than 32767, a division by 0, a `GOTO` or `GOSUB` to a line that does not exist, `RND` of 0 or less, a file that does not exist |
| `SORRY` | There is not enough memory. | A program too large, an index of `@` too large, too many `GOSUB` without `RETURN`, a full disk |

## Where is the error?

For an error in a direct command, TBASIC shows the message only:

```
>PRNT 5
WHAT?

OK
```

For an error in a program, TBASIC also shows the line, with a `?` where it stopped. The error is at the `?`, or just before it:

```
>10 PRINT "A"
>20 GOTO 99
>RUN
A
HOW?
  20 GOTO 99?

OK
```

Here, line 99 does not exist. To correct the error, type the line again, with the correction. Then type `RUN`.

## Examples of errors

### WHAT?

A minus sign after an operator:

```
>PRINT 7/-2
WHAT?

OK
>PRINT 7/(-2)
    -3

OK
```

A `NEXT` with the wrong variable. TBASIC runs the loop once, then stops at `NEXT J`, because the loop uses `I`:

```
>10 FOR I=1 TO 3
>20 PRINT I
>30 NEXT J
>RUN
     1
WHAT?
  30 NEXT J?

OK
```

A `RETURN` without a `GOSUB`:

```
>RETURN
WHAT?

OK
```

The word `END` does not exist in Tiny BASIC. Use `STOP`:

```
>END
WHAT?

OK
```

### HOW?

A result larger than 32767:

```
>PRINT 200*200
HOW?

OK
```

A division by 0:

```
>PRINT 1/0
HOW?

OK
```

A line that does not exist, and a file that does not exist:

```
>GOTO 1000
HOW?

OK
>LOAD GAME
HOW?

OK
```

### SORRY

A subroutine that calls itself without end. After about 60 calls, the memory for the `GOSUB` statements is full:

```
>10 GOSUB 10
>RUN
SORRY
  10 GOSUB? 10

OK
```

## Errors in INPUT

If the answer to `INPUT` has an error, TBASIC shows the message and asks the question again. The program does not stop. In this example, the user pushes Enter without a number:

```
A NUMBER:
WHAT?
A NUMBER:
```

To stop the program, push Ctrl-C.

## Problems and solutions

| Problem | Cause | Solution |
|---|---|---|
| `TBASIC?` at the CP/M prompt | `TBASIC.COM` is not on the disk | Type `make sysgen`, then `make run`, on your computer. Or select drive A: first with `A:`. |
| The program does not stop | A loop without an exit, for example `GOTO` to the same line | Push Ctrl-C. Then look at the conditions of the loop. |
| The screen shows nothing, but the program runs | You pushed Ctrl-O | Push Ctrl-O again |
| The program is gone after `BYE` | TBASIC keeps the program in memory only | Save the program with `SAVE` before `BYE`. |
| `N.` deleted my program | A direct `N.` is `NEW` | Type `N.` only in program lines. Save your program often. |
| A variable has a strange value | `RUN` does not set the variables to 0, so a variable keeps the value of the last run | Put a value into each variable at the start of the program |
| An element of `@` has a strange value | The elements of the list hold any value at the start | Put a value into each element before you read it |
| A `FOR` loop does not run as I expect | A false `IF` skips the rest of the line, also the `NEXT` | Put `NEXT` on its own line |
| `10/3*3` gives 9, not 10 | The division gives an integer: `10/3` is 3 | Multiply first: `10*3/3` is 10 |
| The random numbers are the same after each start | `RND` starts at the same place | See [chapter 6](06-techniques.md#different-random-numbers-at-each-run) |
| A program from my computer loads without its lines | The lines have no numbers | Each line of a program file must start with its number |
| `SAVE` gives `SORRY` | The disk is full, or its directory is full | Delete old files with `ERA`, or save on another drive: `SAVE B:NAME` |
