# 4. Language reference

This chapter describes each part of the TBASIC language. Use it to find the details of a word. To learn the language, read [chapter 2](02-lessons.md) first.

In the syntax lines:

- `n` is a number, and `expr` is an expression (see [Expressions](#expressions)).
- `V` is a variable, `A` to `Z`, or an element of the list: `@(expr)`.
- Text in square brackets `[ ]` is optional. Do not type the brackets.

## Contents

- [Commands](#commands): `BYE`, `LIST`, `LOAD`, `NEW`, `RUN`, `SAVE`
- [Statements](#statements): `FOR`, `GOSUB`, `GOTO`, `IF`, `INPUT`, `LET`, `NEXT`, `PRINT`, `REM`, `RETURN`, `STOP`
- [Functions](#functions): `ABS`, `RND`, `SIZE`
- [Numbers](#numbers), [variables](#variables), [expressions](#expressions)
- [Lines and abbreviations](#lines-and-abbreviations)
- [Keys](#keys)
- [Limits](#limits)

## Commands

You type the commands directly. They cannot be in a program line.

### BYE

```
BYE
```

Goes back to CP/M. The program in memory is lost. Save it first with `SAVE`.

### LIST

```
LIST
LIST n
```

Shows the program. With `n`, the list starts at line `n`, or at the next line after it. Ctrl-C stops the list.

### LOAD

```
LOAD name
```

Deletes the program in memory, then reads the program in the file `name`. The name can have a drive (`B:GAME`) and a type (`GAME.TXT`). Without a type, the type is `.BAS`. If the file does not exist, TBASIC shows `HOW?`.

`LOAD` reads each line of the file as a line that you type. It ignores empty lines and lines without a number.

### NEW

```
NEW
```

Deletes the program in memory. The variables keep their values.

### RUN

```
RUN
```

Runs the program from its first line. The program stops at these points: after its last line, at `STOP`, at an error, or at Ctrl-C. `RUN` does not set the variables to 0.

### SAVE

```
SAVE name
```

Writes the program to the file `name`, as `LIST` shows it. The rules for the name are the same as for `LOAD`. If the file exists, `SAVE` replaces it. If the disk is full, TBASIC shows `SORRY`.

## Statements

The statements can be in a program line or in a direct command. A `;` separates two statements on the same line.

### FOR and NEXT

```
FOR V=expr1 TO expr2 [STEP expr3]
NEXT V
```

Makes a loop. `FOR` puts the value of `expr1` into `V`. `NEXT V` adds the step (`expr3`, or 1 without `STEP`) to `V`. If `V` is not past `expr2`, TBASIC goes back to the statement after `FOR`. Else it continues after `NEXT`.

- TBASIC calculates `expr2` and `expr3` once, at the `FOR`.
- The loop runs at least once, because `NEXT` makes the test.
- With a negative step, the loop counts down. "Past" then means "less than".
- Loops can be in loops. Each `FOR` needs its own variable.
- A `FOR` with the variable of an active loop stops the old loop.

```
>10 FOR I=10 TO 0 STEP -5; PRINT I,; NEXT I
>20 PRINT
>RUN
    10     5     0

OK
```

### GOSUB and RETURN

```
GOSUB expr
RETURN
```

`GOSUB` goes to the line with the number `expr`. `RETURN` goes back to the statement after the last `GOSUB`. A subroutine can call another subroutine, and it can call itself. The [towers of Hanoi](../examples/hanoi.bas) show this.

`RETURN` must be the last statement of its line. Without a `GOSUB` before it, `RETURN` gives `WHAT?`. There can be about 60 active `GOSUB` statements at the same time. More give `SORRY`.

### GOTO

```
GOTO expr
```

Goes to the line with the number `expr`. If the line does not exist, TBASIC shows `HOW?`. The number can be a calculation, for example `GOTO 100*C` ([chapter 6](06-techniques.md#menus) shows a menu with this).

`GOTO` must be the last statement of its line.

### IF

```
IF expr statement [; statement ...]
```

If the value of `expr` is not 0, TBASIC does the statements after the condition. If it is 0, TBASIC goes to the next line. A comparison has the value 1 (true) or 0 (false).

There is no `THEN` and no `ELSE`. For a false condition, test the opposite condition on another line.

```
>10 INPUT "A NUMBER"N
>20 IF N-N/2*2=0 PRINT "EVEN"
>30 IF N-N/2*2#0 PRINT "ODD"
>RUN
A NUMBER:7
ODD

OK
```

### INPUT

```
INPUT ["question"]V [, ["question"]V ...]
```

For each variable, TBASIC shows the question (or the name of the variable) and `:`, and waits. The user types a number or an expression and pushes Enter. The value goes into the variable.

- The user can type an expression, for example `2*3` or `B+1`.
- If the value has an error, TBASIC shows the message and asks again.
- Ctrl-C stops the program.

```
>10 INPUT "FIRST NUMBER"A, "SECOND NUMBER"B
>20 PRINT "THE SUM IS ", #1, A+B
>RUN
FIRST NUMBER:12
SECOND NUMBER:30
THE SUM IS 42

OK
```

### LET

```
[LET] V=expr [, V=expr ...]
```

Puts the value of `expr` into the variable `V`. The word `LET` is optional: `A=5` is the same as `LET A=5`. A comma separates more than one assignment: `A=1, B=2`.

### PRINT

```
PRINT [item] [, item ...] [,]
```

Shows the items. A comma separates the items. The items are:

| Item | Shows |
|---|---|
| `expr` | The value, aligned on the right, in 6 columns (or the number of columns of the last `#n`). A longer number uses more columns. |
| `#n` | Nothing. The next numbers of this `PRINT` use `n` columns. `#1` shows them without spaces. |
| `"text"` or `'text'` | The text. With `'`, the text can contain `"`, and with `"`, it can contain `'`. |
| `_` | Goes back to the start of the line, without a new line |

After the last item, `PRINT` ends the line. A comma at the end of the list keeps the line open. The next `PRINT` then continues on the same line. `PRINT` without items ends the line (or shows an empty line).

```
>PRINT "2+2=", #1, 2+2
2+2=4

OK
>PRINT 'SHE SAID "YES"', "IT'S OK"
SHE SAID "YES"IT'S OK

OK
```

### REM

```
REM any text
```

A remark. TBASIC ignores the rest of the line. Use remarks to explain your program.

### STOP

```
STOP
```

Stops the program and shows `OK`. A program also stops after its last line. There is no `END` statement in Tiny BASIC: use `STOP`.

`STOP` must be the last statement of its line.

## Functions

A function gives a value. Use it in an expression.

| Function | Value | Example |
|---|---|---|
| `ABS(expr)` | The absolute value: the value without its sign | `ABS(-7)` is 7 |
| `RND(expr)` | A random number from 1 to `expr`. `expr` must be 1 or more. | `RND(6)` is 1, 2, 3, 4, 5 or 6 |
| `SIZE` | The number of free bytes in memory, 32767 at most | `PRINT SIZE` |

`RND` takes its numbers from the code of TBASIC. After each start of TBASIC, the numbers come in the same order. [Chapter 6](06-techniques.md#different-random-numbers-at-each-run) shows how to change this.

## Numbers

The numbers are integers from -32767 to 32767. There are no decimal numbers. A result outside this range gives `HOW?`.

In a program, write numbers without spaces and without a decimal point: `1000`, not `1 000` or `1000.0`.

## Variables

| Variable | Contents |
|---|---|
| `A` to `Z` | 26 variables, one number each. They hold 0 at the start of TBASIC. `RUN` and `NEW` do not change them. |
| `@(expr)` | The list. Its index is 0 or more. It can have about 26 000 elements. A large program makes this number smaller. At the start, the elements hold any value. |

A variable has one letter. `AB` is not a variable. You can type the letter in lowercase: `a` is the same variable as `A`.

## Expressions

An expression is a calculation. TBASIC calculates in this order:

| Order | Operators | Meaning |
|---|---|---|
| 1 | `( )` | Brackets, functions, numbers, variables |
| 2 | `*` `/` | Multiplication, division (the result is an integer, without the part after the point: `-7/2` is -3) |
| 3 | `+` `-` | Addition, subtraction. A `-` or `+` at the start: sign. |
| 4 | `=` `#` `<` `>` `<=` `>=` | Comparison. The result is 1 (true) or 0 (false). |

An expression can have only one comparison. To use more, put each comparison in brackets: `(A>1)*(B>1)`. [Chapter 6](06-techniques.md#and-or-and-not) explains this.

A sign can come only at the start of an expression. `7/-2` gives `WHAT?`. Write `7/(-2)`.

## Lines and abbreviations

- A program line starts with a number from 1 to 32767. A line with the number 0 is a direct command.
- A line can have 79 characters at most.
- Spaces are optional, except in text. `FORI=1TO9` is the same as `FOR I=1 TO 9`. Spaces make programs easier to read.
- You can type the words in lowercase. `LIST` shows the lines as you typed them.
- A period after the first letters of a word replaces the end of the word. For example, `P.` is `PRINT`, `G.` is `GOTO` and `F.` is `FOR`. If two words start with the same letters, TBASIC selects the first word of the list below.

| Line | Words, in the order of the test |
|---|---|
| Direct command | `LIST`, `RUN`, `NEW`, `BYE`, `SAVE`, `LOAD`, then the words of a program line |
| Program line | `NEXT`, `LET`, `IF`, `GOTO`, `GOSUB`, `RETURN`, `REM`, `FOR`, `INPUT`, `PRINT`, `STOP` |

**Be careful:** in a program line, `N.` is `NEXT`. In a direct command, `N.` is `NEW`, which deletes the program. In the same way, a direct `R.` is `RUN`, and a direct `S.` is `SAVE`.

## Keys

| Key | Action |
|---|---|
| Enter | Ends the line |
| Backspace or Delete | Removes the last character of the line |
| Ctrl-U or `}` | Removes the full line. TBASIC shows `^` on a new line. |
| Ctrl-C | Stops the program or the list, and shows `OK` |
| Ctrl-O | Stops the output on the screen. The program continues. Ctrl-O again shows the output again. |

## Limits

| Item | Limit |
|---|---|
| Numbers | -32767 to 32767 |
| Line numbers | 1 to 32767 |
| Characters in a line | 79 |
| Variables | 26 (`A` to `Z`) and the list `@` |
| Elements of `@` | About 26 000, less with a large program |
| Program size | About 52 000 bytes, shared with `@` |
| Active `GOSUB` statements | About 60, less with active `FOR` loops |
| Comparisons in an expression | 1, more with brackets |
