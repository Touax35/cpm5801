# Tiny BASIC reference

[Tutorial 5](../tutorials/05-tiny-basic.md) teaches TBASIC step by step. The [TBASIC manual](../tbasic/README.md) teaches BASIC to beginners, with no knowledge of programming. This page gives the full language.

TBASIC is Palo Alto Tiny BASIC, the BASIC interpreter of Li-Chen Wang (1976), for CP/M-5801. It is a translation to LH5801 code of version 2.0 for the Intel 8080. Roger Rauskolb published that version in *Interface Age* (December 1976). The translation includes the CHGSGN fix of Udo Munk (2019). The source of the translation is `utils/tbasic.asm`. [Internals](../internals.md#tbasic) explains the translation. The 8080 source is `altairsim/roms/tinybasic-2.0.asm` in [z80pack](https://github.com/udo-munk/z80pack).

## Start and stop

```
TBASIC
TBASIC NAME
```

TBASIC shows `TINY BASIC`, then `OK` and the prompt `>`. With a name, TBASIC first loads the program `NAME.BAS` (see `LOAD`).

`BYE` goes back to CP/M. Ctrl-C stops a program or a listing and goes back to the prompt `>`. It does not leave TBASIC.

## Lines

Type a line and push Return. If the line starts with a number from 1 to 32767, TBASIC keeps it in the program. A line with the same number replaces the old line. A number with no text after it deletes the line. A line without a number is a direct command. TBASIC does it at once.

To correct a line while you type it:

| Key | Action |
|---|---|
| DEL or Backspace | Deletes the last character |
| Ctrl-U or `}` | Deletes the line. TBASIC shows `^` on a new line. |
| Ctrl-O | Stops or starts the output |
| Ctrl-C | Stops and shows `OK` |

You can type commands, functions and variables in lowercase. Text in quotes keeps its case.

A line can hold more than one command. Put a `;` between the commands:

```
10 FOR I=1 TO 3; PRINT I; NEXT I
```

## Abbreviations

A period ends a word early. For example, `P.`, `PR.` and `PRI.` are all `PRINT`. TBASIC tests the words in the order of the tables below, so `L.` is `LIST` and `F.` is `FOR`.

## Direct commands

These commands are only for direct use. They cannot be in a program.

| Command | Action |
|---|---|
| `LIST` | Shows the program |
| `LIST n` | Shows the program from line n |
| `RUN` | Runs the program from its first line |
| `NEW` | Deletes the program |
| `BYE` | Goes back to CP/M |
| `SAVE name` | Writes the program to the file `name.BAS` |
| `LOAD name` | Deletes the program, then reads the file `name.BAS` |

The name of `SAVE` and `LOAD` can have a drive and a type, for example `SAVE B:GAME` or `LOAD B:GAME.TXT`. Without a type, the type is `BAS`.

`SAVE` writes the program as `LIST` shows it, as a text file. `LOAD` reads each line of a text file. It enters each line as a line that you type. It ignores empty lines and lines without a number. A line can end with CR LF, as in CP/M, or with LF only, as in Linux and macOS. So you can write a program with ED, or on your computer, and then load it.

## Statements

These commands can be in a program or direct.

| Statement | Action |
|---|---|
| `LET A=expr` | Gives the value of the expression to a variable. `LET` is optional: `A=5` is the same as `LET A=5`. Separate more than one with commas: `A=1, B=2`. |
| `PRINT list` | Prints the items of the list (see below) |
| `INPUT list` | Reads values for variables (see below) |
| `IF expr statement` | If the expression is not 0, does the rest of the line. Else goes to the next line. There is no `THEN`. |
| `GOTO expr` | Goes to the line with that number |
| `GOSUB expr` | Goes to a subroutine at the line with that number |
| `RETURN` | Goes back to the statement after the last `GOSUB` |
| `FOR V=e1 TO e2` | Starts a loop: V goes from e1 to e2 by steps of 1 |
| `FOR V=e1 TO e2 STEP e3` | The same, with steps of e3. e3 can be negative. |
| `NEXT V` | Adds the step to V. If V is not past the limit, goes back to the statement after the `FOR`. |
| `REM text` | A remark. TBASIC ignores the rest of the line. |
| `STOP` | Stops the program |

The body of a `FOR` loop runs at least once. `NEXT` makes the test. A `FOR` with the same variable as an active loop stops the old loop.

### PRINT

The items of a `PRINT` list are separated by commas:

| Item | Prints |
|---|---|
| An expression | Its value, right-aligned in 6 columns |
| `#n` | Nothing. The next numbers use n columns. |
| `"text"` or `'text'` | The text |
| `_` | A return to the start of the line, without a new line |

`PRINT` ends the line after the last item. If the list ends with a comma, the line does not end. For example, `PRINT "A=",A,` prints the value and stays on the line.

### INPUT

`INPUT` shows the name of each variable, then `:`, and waits for a value. A text in quotes before a variable replaces the name:

```
10 INPUT "YOUR AGE"A, B
```

You can type an expression, for example `2*3` or `B+1`. If the value has an error, TBASIC shows the error and asks again.

## Numbers and variables

The numbers are integers from -32767 to 32767.

The 26 variables are `A` to `Z`. They hold 0 at the start of TBASIC. `RUN` and `NEW` do not change them. There is also an array, `@(n)`. Its size is the free memory: the memory that the program does not use.

## Expressions

| Operators | Meaning |
|---|---|
| `( )` | Brackets |
| `*` `/` | Multiplication, division (the result is an integer: `-5/2` is `-2`) |
| `+` `-` | Addition, subtraction, sign |
| `=` `#` `>` `<` `>=` `<=` | Comparisons. The result is 1 (true) or 0 (false). `#` means "not equal". |

An expression can hold only one comparison.

## Functions

| Function | Value |
|---|---|
| `ABS(x)` | The absolute value of x |
| `RND(x)` | A random number from 1 to x. x must be more than 0. |
| `SIZE` | The number of free bytes (32767 at most) |

`RND` takes its numbers from the bytes of the TBASIC code. So after a start, the numbers always come in the same order.

## Errors

| Message | Cause |
|---|---|
| `WHAT?` | TBASIC does not understand the command |
| `HOW?` | TBASIC understands the command but cannot do it: an overflow, a division by 0, a line or a file that does not exist |
| `SORRY` | There is not enough memory, or too many `GOSUB` and `FOR` levels |

For an error in a program, TBASIC also shows the line, with a `?` where it stopped. Then it shows `OK`.

## Differences from the 8080 version

- The input and the output go through CP/M. The memory is the TPA.
- Commands, functions and variables can be in lowercase.
- Backspace deletes a character as DEL does, and Ctrl-U deletes the line as `}` does. A deleted character is removed from the screen. The 8080 version shows a `\`.
- `BYE`, `SAVE` and `LOAD` are new. `TBASIC NAME` loads a program.
- The line editor waits for keys with the BIOS. The 8080 version reads the serial port directly.
- `SIZE` is 32767 at most, because the free memory can be larger.
- The variables `A` to `Z` hold 0 at the start. In the 8080 version, they hold any value.

## Example

```
A>TBASIC
TINY BASIC

OK
>10 REM THE PRIMES UP TO 60
>20 FOR I=2 TO 60; @(I)=0; NEXT I
>30 FOR I=2 TO 60
>40 IF @(I)=0 PRINT #4,I,; FOR J=I*I TO 60 STEP I; @(J)=1; NEXT J
>50 NEXT I
>60 PRINT
>RUN
   2   3   5   7  11  13  17  19  23  29  31  37  41  43  47  53  59

OK
>SAVE PRIMES

OK
>BYE

A>
```
