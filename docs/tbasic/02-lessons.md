# 2. Learn BASIC in 10 lessons

Each lesson teaches one new idea. Type the examples on your computer and compare the output. At the end of each lesson, an exercise lets you try the idea alone. The solutions are at the end of this chapter.

Start TBASIC before the first lesson. If you see an error message, read [chapter 5](05-errors.md).

## Lesson 1: Calculate

`PRINT` shows the result of a calculation:

```
>PRINT 2+2
     4

OK
```

The operators are `+` (add), `-` (subtract), `*` (multiply) and `/` (divide). `*` and `/` come before `+` and `-`, as in mathematics. Use brackets to change the order: `(2+3)*4` is 20.

TBASIC uses whole numbers (integers) only. A division gives a whole number. TBASIC removes the part after the decimal point:

```
>PRINT 10/3, 10-10/3*3, -7/2
     3     1    -3

OK
```

- `10/3` is 3. The exact result 3.33 becomes 3.
- `10-10/3*3` is 1. This is the remainder of the division of 10 by 3.
- `-7/2` is -3. The exact result -3.5 becomes -3.

The numbers must stay between -32767 and 32767. A larger result gives the message `HOW?`.

`PRINT` can also show text. Put the text between quotation marks:

```
>PRINT "HELLO, WORLD"
HELLO, WORLD

OK
```

A comma separates the items of a `PRINT`. Each number uses 6 columns. `#1` tells `PRINT` to use as few columns as necessary:

```
>PRINT "2+2=", 2+2
2+2=     4

OK
>PRINT "2+2=", #1, 2+2
2+2=4

OK
```

**Exercise 1.** How many hours does a year of 365 days have?

## Lesson 2: Variables

A variable is a box with a name. It holds one number. TBASIC has 26 variables, `A` to `Z`. At the start of TBASIC, all of them hold 0.

The sign `=` puts a number into a variable:

```
>A=5

OK
>B=A*2

OK
>PRINT A, B
     5    10

OK
```

`A=A+1` takes the value of `A`, adds 1, and puts the result back into `A`. A `;` separates two commands on the same line:

```
>A=A+1; PRINT A
     6

OK
```

**Exercise 2.** A book costs 12 euros. You buy 7 books. Put the price in `P` and the quantity in `Q`, then show the total.

## Lesson 3: Your first program

A program is a list of lines. Each line starts with a number. TBASIC keeps the lines in memory. Type `RUN` to run them:

```
>10 PRINT "WHAT IS YOUR NAME?"
>20 PRINT "I CANNOT READ NAMES. I READ NUMBERS."
>30 PRINT "GOODBYE"
>RUN
WHAT IS YOUR NAME?
I CANNOT READ NAMES. I READ NUMBERS.
GOODBYE

OK
```

TBASIC runs the lines in the order of their numbers, from the smallest to the largest. `LIST` shows the program:

```
>LIST
  10 PRINT "WHAT IS YOUR NAME?"
  20 PRINT "I CANNOT READ NAMES. I READ NUMBERS."
  30 PRINT "GOODBYE"

OK
```

To change a line, type it again with the same number. The new line replaces the old line:

```
>20 PRINT "I READ NUMBERS ONLY."
>LIST
  10 PRINT "WHAT IS YOUR NAME?"
  20 PRINT "I READ NUMBERS ONLY."
  30 PRINT "GOODBYE"

OK
```

Give numbers with steps of 10 to your lines: 10, 20, 30. Then you can add a line between two lines later, for example line 15.

`NEW` deletes the program. Use it before you start a new program:

```
>NEW

OK
```

**Exercise 3.** Write a program that shows your name on one line and your town on the next line.

## Lesson 4: Ask for a number

`INPUT` asks the user for a number and puts it into a variable. The text in quotation marks is the question:

```
>10 INPUT "YOUR AGE"A
>20 PRINT "IN 10 YEARS, YOU WILL BE ", #1, A+10
>RUN
YOUR AGE:14
IN 10 YEARS, YOU WILL BE 24

OK
```

TBASIC shows the question and `:`, then waits. Type a number and push Enter. If you do not give a question, TBASIC shows the name of the variable, for example `A:`.

**Exercise 4.** Write a program that asks for two numbers and shows their sum. Tip: one `INPUT` can ask more than one question. Separate them with a comma.

## Lesson 5: Make decisions

`IF` tests a condition. If the condition is true, TBASIC does the rest of the line. If the condition is false, TBASIC goes to the next line.

```
>10 INPUT "A NUMBER"N
>20 IF N<0 PRINT "NEGATIVE"
>30 IF N=0 PRINT "ZERO"
>40 IF N>0 PRINT "POSITIVE"
>50 GOTO 10
>RUN
A NUMBER:-3
NEGATIVE
A NUMBER:0
ZERO
A NUMBER:12
POSITIVE
A NUMBER:
WHAT?
A NUMBER:
OK
```

The comparisons are:

| Sign | Meaning |
|---|---|
| `=` | equal to |
| `#` | not equal to |
| `<` | less than |
| `>` | greater than |
| `<=` | less than or equal to |
| `>=` | greater than or equal to |

There is no `THEN` in Tiny BASIC. The command comes directly after the condition.

This program does not stop, because line 50 goes back to line 10. In the example, the user pushes Enter without a number. TBASIC shows `WHAT?` and asks again. Then the user pushes Ctrl-C to stop the program.

**Exercise 5.** Write a program that asks for a number and shows `EVEN` or `ODD`. Tip: the remainder of `N` divided by 2 is `N-N/2*2`.

## Lesson 6: Jump and repeat

`GOTO` jumps to another line. With `IF`, it makes a loop that stops:

```
>10 N=5
>20 PRINT N
>30 N=N-1
>40 IF N>0 GOTO 20
>50 PRINT "LIFT OFF!"
>RUN
     5
     4
     3
     2
     1
LIFT OFF!

OK
```

While `N` is greater than 0, line 40 goes back to line 20. When `N` is 0, the program continues at line 50.

**Exercise 6.** Write a program that counts from 1 to 5 with `GOTO`.

## Lesson 7: Count with FOR and NEXT

`FOR` and `NEXT` make a loop that counts. This program shows the table of 7:

```
>10 FOR I=1 TO 10
>20 PRINT "7 X ", #2, I, " = ", #2, 7*I
>30 NEXT I
>RUN
7 X  1 =  7
7 X  2 = 14
7 X  3 = 21
7 X  4 = 28
7 X  5 = 35
7 X  6 = 42
7 X  7 = 49
7 X  8 = 56
7 X  9 = 63
7 X 10 = 70

OK
```

`FOR I=1 TO 10` puts 1 into `I`. `NEXT I` adds 1 to `I` and goes back to the line after `FOR`, until `I` is greater than 10. `#2` shows the numbers in 2 columns, so the table is aligned.

`STEP` gives another step. A negative step counts down. A comma at the end of a `PRINT` keeps the next output on the same line:

```
>10 FOR I=10 TO 0 STEP -5; PRINT I,; NEXT I
>20 PRINT
>RUN
    10     5     0

OK
```

A `PRINT` without items ends the line.

**Exercise 7.** Show the squares of the numbers 1 to 10 on one line.

## Lesson 8: Subroutines

A subroutine is a part of a program that you can use many times. `GOSUB` goes to the subroutine. `RETURN` at its end goes back to the command after the `GOSUB`.

```
>10 FOR L=1 TO 4
>20 N=L; GOSUB 100
>30 NEXT L
>40 STOP
>100 REM PRINT N STARS ON A LINE
>110 FOR S=1 TO N; PRINT "*",; NEXT S
>120 PRINT
>130 RETURN
>RUN
*
**
***
****

OK
```

- `STOP` at line 40 stops the program. Without it, the program continues into the subroutine.
- `REM` starts a remark. TBASIC ignores the rest of the line. Use remarks to explain your program.

**Exercise 8.** Write a subroutine that shows a line of 10 `-` characters. Use it before and after a title.

## Lesson 9: Random numbers

`RND(6)` gives a random number from 1 to 6. Use it for games:

```
>10 FOR I=1 TO 5
>20 PRINT "YOU THROW", #2, RND(6)
>30 NEXT I
>RUN
YOU THROW 2
YOU THROW 4
YOU THROW 1
YOU THROW 1
YOU THROW 5

OK
```

After each start of TBASIC, the random numbers come in the same order. [Chapter 6](06-techniques.md#different-random-numbers-at-each-run) shows how to get other numbers.

**Exercise 9.** Write a program that throws a coin: it shows `HEADS` or `TAILS`.

## Lesson 10: Lists of numbers

The list `@` holds many numbers. `@(1)` is its first element, `@(2)` its second element, and so on. The number in brackets is the index. It can be a variable.

```
>10 REM READ 5 NUMBERS, THEN SHOW THEM IN REVERSE ORDER
>20 FOR I=1 TO 5
>30 INPUT "NUMBER"@(I)
>40 NEXT I
>50 S=0
>60 FOR I=5 TO 1 STEP -1
>70 PRINT @(I),
>80 S=S+@(I)
>90 NEXT I
>100 PRINT
>110 PRINT "TOTAL ", #1, S, ", AVERAGE ", S/5
>RUN
NUMBER:4
NUMBER:8
NUMBER:15
NUMBER:16
NUMBER:23
    23    16    15     8     4
TOTAL 66, AVERAGE 13

OK
```

The list uses the free memory. It can have about 26 000 elements. At the start, its elements can hold any value. Put a value into an element before you read it.

**Exercise 10.** Write a program that reads 3 numbers into the list and shows the largest.

## Solutions

There are other correct solutions. If your program gives the correct output, it is correct.

**Exercise 1.**

```
>PRINT 365*24
  8760

OK
```

**Exercise 2.**

```
>P=12; Q=7; PRINT P*Q
    84

OK
```

**Exercise 3.**

```
>10 PRINT "MY NAME IS ANNE."
>20 PRINT "I LIVE IN PARIS."
>RUN
MY NAME IS ANNE.
I LIVE IN PARIS.

OK
```

**Exercise 4.**

```
>10 INPUT "FIRST NUMBER"A, "SECOND NUMBER"B
>20 PRINT "THE SUM IS ", #1, A+B
>RUN
FIRST NUMBER:12
SECOND NUMBER:30
THE SUM IS 42

OK
```

**Exercise 5.** `#` means "not equal to".

```
>10 INPUT "A NUMBER"N
>20 IF N-N/2*2=0 PRINT "EVEN"
>30 IF N-N/2*2#0 PRINT "ODD"
>RUN
A NUMBER:7
ODD

OK
```

**Exercise 6.**

```
>10 I=1
>20 PRINT I
>30 I=I+1
>40 IF I<6 GOTO 20
>RUN
     1
     2
     3
     4
     5

OK
```

**Exercise 7.**

```
>10 FOR I=1 TO 10; PRINT I*I,; NEXT I
>20 PRINT
>RUN
     1     4     9    16    25    36    49    64    81   100

OK
```

**Exercise 8.**

```
>10 GOSUB 100
>20 PRINT "MY TITLE"
>30 GOSUB 100
>40 STOP
>100 FOR I=1 TO 10; PRINT "-",; NEXT I
>110 PRINT
>120 RETURN
>RUN
----------
MY TITLE
----------

OK
```

**Exercise 9.** If the condition is true, `STOP` ends the program after `HEADS`. Run it more than once:

```
>10 IF RND(2)=1 PRINT "HEADS"; STOP
>20 PRINT "TAILS"
>RUN
TAILS

OK
>RUN
TAILS

OK
>RUN
HEADS

OK
```

**Exercise 10.** In line 30, a false `IF` skips the rest of the line. So `NEXT I` must be on its own line, line 40.

```
>10 FOR I=1 TO 3; INPUT "NUMBER"@(I); NEXT I
>20 M=@(1)
>30 FOR I=2 TO 3; IF @(I)>M M=@(I)
>40 NEXT I
>50 PRINT "THE LARGEST IS ", #1, M
>RUN
NUMBER:5
NUMBER:42
NUMBER:17
THE LARGEST IS 42

OK
```

## Next

You know the main parts of TBASIC now. [Chapter 3](03-programs.md) tells you how to keep your programs in files.
