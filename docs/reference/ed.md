# The editor ED

ED is the text editor of CP/M-5801. It works with one line of commands at a time, so it works on each terminal.

## How ED works

ED does not change a file in place. It uses three things:

- The source file, `NAME.TYP`.
- The buffer, a part of the text in memory.
- The new file, `NAME.$$$`.

You move lines from the source file into the buffer with the command A. You change the text in the buffer. You move lines from the buffer to the new file with W, or all at once with E. At the end, the source file gets the name `NAME.BAK` and the new file gets the name `NAME.TYP`. So the previous version stays on the disk.

A pointer marks a position in the buffer, between two characters. Each command works from the pointer.

## Start ED

```
ED NAME.TYP
```

For a file that does not exist, ED shows `NEW FILE`. ED then shows its prompt `*`.

## Edit a file

This session changes one word of a file with three lines. `^Z` is the character Ctrl-Z. The number sign `#` means "as many as there are".

```
A>ED FRUIT.TXT

*#A
*B
*#T
alpha
beta
gamma
*Fbeta
*0LT
beta
*Sbeta^Zdelta
*0LT
delta
*E

A>TYPE FRUIT.TXT
alpha
delta
gamma
```

`#A` reads the whole file. `B` moves to the start of the buffer, and `#T` types it. `Fbeta` finds the word. `0LT` moves to the start of the line and types it. `Sbeta^Zdelta` changes the next `beta` to `delta`. After `Fbeta`, the pointer is after the word, so `0L` comes first: it lets S find the same `beta`.

## Make a new file

```
A>ED NEW.TXT
NEW FILE
*I
first line
second line
^Z
*E
```

`I` starts the insert mode. Each line that you type goes into the buffer. Ctrl-Z ends the insert mode.

## Commands

In the table, n is a number. Without n, the value is 1. `#` is 65535. `-n` goes back.

| Command | Action |
|---|---|
| `nA` | Appends n lines of the source file to the buffer |
| `nW` | Writes n lines from the start of the buffer to the new file |
| `B`, `-B` | Moves the pointer to the start, or to the end, of the buffer |
| `nC` | Moves the pointer n characters |
| `nL` | Moves the pointer n lines. `0L` moves to the start of the line. |
| `nT` | Types n lines. `0T` types from the start of the line to the pointer. |
| `nP` | n times: moves the pointer 23 lines forward and types 23 lines. `0P` types 23 lines without a move. |
| `I`, `Itext^Z` | Inserts lines until Ctrl-Z, or inserts the text |
| `nD` | Deletes n characters |
| `nK` | Deletes n lines |
| `nFtext` | Finds the text n times |
| `nSold^Znew` | Substitutes new for old n times |
| `E` | Ends ED and saves the file |
| `H` | Saves the file and starts again on the new one |
| `Q` | Quits and keeps the source file. ED asks `Q-(Y/N)?` first. |

You can write several commands on one line, for example `0LT`. A text ends at Ctrl-Z or at the end of the line.

## Large files

A file can be larger than the memory. Append a part, change it, and write it out before you append the next part. For example, `200W` writes 200 lines, and `200A` reads 200 more.

## Errors

When a command cannot finish, ED shows `BREAK "x" AT c` and ignores the rest of the line. c is the command letter.

| x | Cause |
|---|---|
| `#` | ED did not find the text |
| `>` | The buffer is full. Write lines out with W. |
| `?` | ED does not know the command |

Other messages are `NO FILE NAME`, `NO DIRECTORY SPACE` and `DISK WRITE ERROR`.

## Differences from the ED of CP/M 2.2

ED keeps the case of the text. It has no commands J, M, N, O, R, U, V, X and Z, and no line numbers.
