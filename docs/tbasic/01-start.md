# 1. Start and stop

This chapter tells you how to start TBASIC and how to type. It also tells you how to stop a program and how to leave TBASIC.

## Start TBASIC

Start CP/M-5801 with `make run`. CP/M shows its prompt `A>`. Type `TBASIC` and push Enter:

```
A>TBASIC

TINY BASIC

OK
>
```

`OK` tells you that TBASIC is ready. The prompt `>` tells you that TBASIC waits for you. You can type in uppercase or in lowercase. TBASIC understands `print` and `PRINT`.

To load a program at the start, type its name after `TBASIC`. For example, `TBASIC GAME` loads the program in the file `GAME.BAS`. [Chapter 3](03-programs.md) explains files.

## Type a line

Type a line, then push Enter. TBASIC reads the line only after Enter. Before Enter, you can correct the line with these keys:

| Key | Action |
|---|---|
| Backspace or Delete | Removes the last character |
| Ctrl-U | Removes the full line. TBASIC shows `^` on a new line, and you type the line again. |
| Enter | Sends the line to TBASIC |

To push Ctrl-U, hold the Ctrl key and push U.

In this example, the user types `PRINT 1+`, removes `1+` with two pushes of Backspace, and types `2*3`:

```
>PRINT 2*3
     6

OK
```

A line can have 79 characters at most. When the line is full, TBASIC does not keep more characters.

## Two kinds of lines

A line without a number is a **direct command**. TBASIC does it at once, and then shows `OK`:

```
>PRINT 2+2
     4

OK
```

A line that starts with a number is a **program line**. TBASIC keeps it in memory and does not do it now. The command `RUN` does the program lines, in the order of their numbers:

```
>10 PRINT "HELLO"
>RUN
HELLO

OK
```

[Chapter 2](02-lessons.md) teaches you to write programs.

## Stop a program

Some programs do not stop. For example, `10 GOTO 10` goes to line 10 again and again. To stop a program, push **Ctrl-C**. TBASIC stops the program and shows `OK`:

```
>10 GOTO 10
>RUN

OK
```

The program stays in memory. You can change it and run it again.

Ctrl-C also stops a program that waits for a number, and it stops `LIST`.

**Ctrl-O** stops the output on the screen, but the program continues. Push Ctrl-O again to see the output again.

## Leave TBASIC

Type `BYE` to go back to CP/M:

```
>BYE

A>
```

**Important:** after `BYE`, the program is not in memory. Save it before `BYE` with `SAVE NAME`. [Chapter 3](03-programs.md) explains `SAVE`.

## Leave CP/M-5801

At the prompt `A>`, push Ctrl-\ (Ctrl and the backslash key) to stop the emulator. You go back to the shell of your computer.

## Next

[Chapter 2](02-lessons.md) teaches BASIC in 10 lessons.
