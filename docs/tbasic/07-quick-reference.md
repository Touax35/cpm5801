# 7. Quick reference card

All of TBASIC on one page. [Chapter 4](04-reference.md) gives the details.

## Start and stop

| Action | Type |
|---|---|
| Start TBASIC | `TBASIC` at the prompt `A>` |
| Start TBASIC and load `GAME.BAS` | `TBASIC GAME` |
| Stop a program | Ctrl-C |
| Go back to CP/M (the program is lost) | `BYE` |

## Commands (direct only)

| Command | Action |
|---|---|
| `RUN` | Runs the program |
| `LIST` / `LIST n` | Shows the program / from line n |
| `NEW` | Deletes the program |
| `SAVE name` | Writes the program to `name.BAS` |
| `LOAD name` | Reads the program from `name.BAS` |
| `BYE` | Goes back to CP/M |

## Program lines

| Action | Type |
|---|---|
| Add or replace a line | `20 PRINT "HI"` |
| Delete a line | `20` |
| Two statements on one line | `A=1; PRINT A` |

## Statements

| Statement | Example |
|---|---|
| `LET` (optional) | `A=B*2+1` or `LET A=5, B=6` |
| `PRINT` | `PRINT "TOTAL ", #1, T` |
| `INPUT` | `INPUT "YOUR AGE"A` |
| `IF` (no `THEN`) | `IF A>10 PRINT "LARGE"; GOTO 100` |
| `GOTO` | `GOTO 50` |
| `GOSUB` / `RETURN` | `GOSUB 1000` ... `1090 RETURN` |
| `FOR` / `NEXT` | `FOR I=1 TO 10 STEP 2` ... `NEXT I` |
| `REM` | `REM THIS IS A REMARK` |
| `STOP` | `STOP` |

## PRINT items

| Item | Shows |
|---|---|
| `expr` | A number in 6 columns |
| `#n` | Next numbers in n columns |
| `"text"` or `'text'` | The text |
| `,` at the end | No new line |

## Values

| Item | Rule |
|---|---|
| Numbers | Integers, -32767 to 32767 |
| Variables | `A` to `Z`, and the list `@(0)`, `@(1)`, ... |
| Operators | `*` `/`, then `+` `-`, then one comparison |
| Comparisons | `=` `#` (not equal) `<` `>` `<=` `>=`, result 1 or 0 |
| AND, OR, NOT | `(X)*(Y)`, `(X)+(Y)`, `(X)=0` |
| Remainder of A/B | `A-A/B*B` |
| Functions | `ABS(x)`, `RND(x)` (1 to x), `SIZE` (free memory) |

## Keys

| Key | Action |
|---|---|
| Backspace, Delete | Remove the last character |
| Ctrl-U | Remove the line |
| Ctrl-C | Stop |
| Ctrl-O | Hide or show the output |

## Messages

| Message | Meaning |
|---|---|
| `OK` | Ready |
| `WHAT?` | TBASIC does not understand |
| `HOW?` | TBASIC cannot do it (number too large, division by 0, no such line or file) |
| `SORRY` | Not enough memory |

## Abbreviations

`P.` = `PRINT`, `G.` = `GOTO`, `F.` = `FOR`, `I.` = `IF`, `IN.` = `INPUT`. Be careful: a direct `N.` is `NEW`.
