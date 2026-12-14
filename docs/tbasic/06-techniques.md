# 6. Techniques

Tiny BASIC has few words. This chapter shows how to do more with them.

## AND, OR and NOT

Tiny BASIC has no `AND`, `OR` or `NOT`. But a comparison gives 1 (true) or 0 (false). So you can calculate with comparisons:

| To test | Write | Why |
|---|---|---|
| X and Y | `(X)*(Y)` | Only 1 and 1 give the product 1 |
| X or Y | `(X)+(Y)` | Only 0 and 0 give the sum 0 |
| not X | `(X)=0` | 1 if X is 0 (false), 0 if X is 1 (true) |

Put each comparison in brackets:

```
>10 A=7; B=3
>20 IF (A>5)*(B>5) PRINT "BOTH ARE LARGER THAN 5"
>30 IF (A>5)+(B>5) PRINT "ONE OR BOTH ARE LARGER THAN 5"
>40 IF (A=B)=0 PRINT "A AND B ARE DIFFERENT"
>50 PRINT "17 MOD 5 = ", #1, 17-17/5*5
>60 M=A; IF B>M M=B
>70 PRINT "THE LARGER IS ", #1, M
>RUN
ONE OR BOTH ARE LARGER THAN 5
A AND B ARE DIFFERENT
17 MOD 5 = 2
THE LARGER IS 7

OK
```

Line 20 shows nothing, because `B>5` is false.

## Remainder (modulo)

The remainder of the division of A by B is `A-A/B*B`. Line 50 above shows it: the remainder of 17 divided by 5 is 2.

The remainder tells you if a number is even (`N-N/2*2=0`). It also tells you if a number is a multiple of another number.

## Largest and smallest

Line 60 above puts the larger of `A` and `B` into `M`. First `M` gets `A`. Then `M` gets `B` if `B` is larger. For the smaller number, use `<`.

## ELSE

There is no `ELSE`. Test the opposite condition on the next line:

```
20 IF N-N/2*2=0 PRINT "EVEN"
30 IF N-N/2*2#0 PRINT "ODD"
```

Or jump over the "else" part with `GOTO`:

```
20 IF X>10 GOTO 50
30 PRINT "SMALL"
40 GOTO 60
50 PRINT "LARGE"
60 REM THE PROGRAM CONTINUES HERE
```

## Menus

`GOTO` and `GOSUB` accept a calculation. So a number selects a line directly:

```
>10 INPUT "CHOICE (1 TO 3)"C
>20 IF (C<1)+(C>3) GOTO 10
>30 GOSUB 100*C
>40 GOTO 10
>100 PRINT "YOU CHOSE ONE"; RETURN
>200 PRINT "YOU CHOSE TWO"; RETURN
>300 PRINT "YOU CHOSE THREE"; RETURN
>RUN
CHOICE (1 TO 3):2
YOU CHOSE TWO
CHOICE (1 TO 3):7
CHOICE (1 TO 3):3
YOU CHOSE THREE
CHOICE (1 TO 3):
OK
```

Line 20 refuses the numbers outside 1 to 3. For the choice 2, line 30 calls the subroutine at line 200. The user stops the program with Ctrl-C.

## Different random numbers at each run

After each start of TBASIC, `RND` gives the same numbers in the same order. This is useful to test a program. For a game, ask the player for a number, and use `RND` that number of times before the game:

```
>10 INPUT "PICK A NUMBER FROM 1 TO 50"N
>20 FOR I=1 TO N; X=RND(6); NEXT I
>30 PRINT "YOU THROW", #2, RND(6)
>RUN
PICK A NUMBER FROM 1 TO 50:17
YOU THROW 4

OK
```

Each number of the player gives a different start.

## Tables with rows and columns

The list `@` has one index. For a table, calculate the index from the row and the column. With `R*10+C`, row 2 and column 3 is element 23. This method works for up to 9 columns:

```
>10 REM A TABLE OF 3 ROWS AND 4 COLUMNS IN @
>20 FOR R=1 TO 3; FOR C=1 TO 4
>30 @(R*10+C)=R*C
>40 NEXT C; NEXT R
>50 FOR R=1 TO 3; FOR C=1 TO 4
>60 PRINT #4, @(R*10+C),
>70 NEXT C; PRINT; NEXT R
>RUN
   1   2   3   4
   2   4   6   8
   3   6   9  12

OK
```

For a larger table, use `R*100+C`.

## Output on the screen

- **Columns.** A number uses 6 columns. Use `#n` to change the number of columns. Make `n` large enough for the largest number: else the numbers touch.
- **Text and a number together.** Use `#1`, and put a space at the end of the text: `PRINT "TOTAL ", #1, S`.
- **More output on the same line.** End the `PRINT` with a comma.
- **An empty line.** `PRINT` without items.
- **Quotation marks in a text.** Put the text between the other kind of quotation marks:

```
>PRINT 'SHE SAID "YES"', "IT'S OK"
SHE SAID "YES"IT'S OK

OK
```

## Good programs

- Start each program with a `REM` line that tells what the program does.
- Put each part that you use more than once into a subroutine.
- Put the subroutines after the main part, for example from line 1000, and end the main part with `STOP`.
- Put a value into each variable at the start of the program.
- Save your program often, with a new name for each important version.

