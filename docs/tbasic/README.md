# TBASIC user manual

Welcome to TBASIC. TBASIC lets you write your own programs in BASIC, a simple programming language, on CP/M-5801.

This manual is for everyone. You do not need to know programming. You do not need to know CP/M. Start at the first chapter and do the examples on your computer. After a few hours, you can write your own games and calculations.

## What is TBASIC?

A program is a list of instructions for a computer. BASIC is a language for these instructions. Its words are simple English words, for example `PRINT`, `INPUT`, `IF` and `GOTO`.

TBASIC is a version of Tiny BASIC. Li-Chen Wang wrote Tiny BASIC in 1976 for the first personal computers, which had very little memory. So Tiny BASIC is small, and you can learn all of it quickly. It has:

- 26 variables for numbers, `A` to `Z`, and one list of numbers, `@`
- 11 statements, 7 commands and 3 functions
- integer numbers from -32767 to 32767

TBASIC has no text variables and no decimal numbers. These limits make it easy to learn.

## What you need

- CP/M-5801, built and started. The [installation guide](../install.md) tells you how. In short: type `make run` in the directory of CP/M-5801.
- The program `TBASIC.COM` on drive A:. The system disk of `make run` contains it. If your disk is older than TBASIC, type `make sysgen` once, then `make run`.

## How to read this manual

In the examples, a line that starts with a prompt is a line that you type:

| Prompt | Meaning |
|---|---|
| `A>` | CP/M waits for a command |
| `>` | TBASIC waits for a command or a program line |
| `TEXT:` | A program asks for a number (an `INPUT` statement) |

Type the text after the prompt, then push the Enter key. All other lines are the output of the computer. All examples in this manual are real output. The test `tbmanual` of CP/M-5801 runs them again after each change.

## Contents

| Chapter | You learn |
|---|---|
| [1. Start and stop](01-start.md) | Start TBASIC, use the keyboard, stop a program, leave TBASIC |
| [2. Learn BASIC in 10 lessons](02-lessons.md) | Calculations, variables, programs, input, decisions, loops, subroutines, random numbers and lists |
| [3. Work with your programs](03-programs.md) | Change lines, save programs to files, load them, make backups |
| [4. Language reference](04-reference.md) | Each command, statement, function and operator, with examples |
| [5. Errors and problems](05-errors.md) | The meaning of each message, and the solution to common problems |
| [6. Techniques](06-techniques.md) | Useful methods: AND and OR, remainders, menus, tables, better random numbers |
| [7. Quick reference card](07-quick-reference.md) | All of TBASIC on one page |
| [8. Glossary](08-glossary.md) | The meaning of the words of this manual |

## Quick start

If you are in a hurry, do these four steps:

```
A>TBASIC

TINY BASIC

OK
>10 PRINT "HELLO"
>RUN
HELLO

OK
>BYE

A>
```

1. `TBASIC` starts TBASIC. It shows `OK` and the prompt `>`.
2. `10 PRINT "HELLO"` is a program with one line.
3. `RUN` runs the program.
4. `BYE` goes back to CP/M.

**Important:** `BYE` deletes the program from memory. To keep a program, save it first with `SAVE NAME`. [Chapter 3](03-programs.md) explains this.

## More information

- [Tutorial 5](../tutorials/05-tiny-basic.md): a short tutorial for readers who know CP/M
- [Tiny BASIC reference](../reference/tbasic.md): the compact reference for programmers
- [Example programs](../examples/README.md#basic-programs): four complete programs
