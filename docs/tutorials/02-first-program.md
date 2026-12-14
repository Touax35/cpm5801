# Tutorial 2: Your first program

In this tutorial, you write a small LH5801 program on CP/M-5801 itself. You use three utilities:

1. ED, the text editor, to write the source file `HI.ASM`.
2. ASM, the assembler, to change the source into machine code in `HI.HEX`.
3. LOAD, to change `HI.HEX` into the program `HI.COM`.

Start CP/M with `make run` before you start.

## The program

The program prints `Hi!` and goes back to CP/M:

```
; HI.ASM: my first program
        ORG     100H
        LDI     UL,#9
        LDI     YH,#>msg
        LDI     YL,#<msg
        SJP     5
        RTN
msg:    DB      'Hi!',13,10,'$'
        END
```

Each line has up to four fields: a label, an operation, the operands and a comment. A comment starts with `;`.

- `ORG 100H` tells ASM that the program starts at address 0100H. CP/M loads all programs there.
- `LDI UL,#9` puts 9 into register UL. A program gives the number of a BDOS function in UL. The BDOS (basic disk operating system) is the part of CP/M that programs call. Function 9 prints a string.
- `LDI YH,#>msg` and `LDI YL,#<msg` put the address of the string into register Y. `>` gives the high byte of an address, and `<` gives the low byte.
- `SJP 5` calls the BDOS. Address 0005H always contains a jump to the BDOS.
- `RTN` returns to the command processor of CP/M.
- `DB` puts bytes into the program: the text `Hi!`, a carriage return (13), a line feed (10), and `$`. Function 9 stops at `$`.
- `END` ends the source.

## Write the source with ED

ED keeps the text in memory, in a buffer. You give commands after its prompt `*`. The command `i` inserts text. Ctrl-Z ends the text. ED shows Ctrl-Z as `^Z`.

```
A>ED HI.ASM
NEW FILE
*i
; HI.ASM: my first program
        ORG     100H
        LDI     UL,#9
        LDI     YH,#>msg
        LDI     YL,#<msg
        SJP     5
        RTN
msg:    DB      'Hi!',13,10,'$'
        END
^Z

*b#t
; HI.ASM: my first program
        ORG     100H
...
*e
```

Use the Tab key or spaces between the fields. The command `b#t` moves to the start of the buffer (`b`) and types all lines (`#t`). Read the text again. The command `e` writes the file and ends ED.

## Assemble the program

```
A>ASM HI
CP/M-5801 ASSEMBLER VERS 1.0
0110H
0 ERROR(S)
END OF ASSEMBLY
```

ASM reads `HI.ASM`. It writes `HI.HEX`, the code, and `HI.PRN`, the listing. `0110H` is the first address after the program.

If ASM finds errors, it shows each wrong line with a letter in front. For example, `U` tells you that a symbol has no definition. The [ASM reference](../reference/asm-language.md#errors) gives all the letters. Correct the source with ED and assemble it again.

## Read the listing

The listing shows the address and the code of each line:

```
A>TYPE HI.PRN
                ; HI.ASM: my first program
  0100                  ORG     100H
  0100 6A09             LDI     UL,#9
  0102 5801             LDI     YH,#>msg
  0104 5A0A             LDI     YL,#<msg
  0106 BE0005           SJP     5
  0109 9A               RTN
  010A 4869210D+msg:    DB      'Hi!',13,10,'$'
                        END
```

The label `msg` has the value 010AH. A `+` after the code tells you that the line has more bytes than the listing shows.

## Make the program and run it

```
A>LOAD HI
FIRST ADDRESS 0100
LAST  ADDRESS 010F
BYTES READ    0010
RECORDS WRITTEN 01

A>HI
Hi!

A>
```

LOAD writes `HI.COM`. Now `HI` is a command, like `STAT` or `PIP`.

## Change the program

Change the message to `Hello!`. In ED, the command `#a` reads the full file into the buffer. The command `F` finds text, and the command `S` substitutes new text for old text. Ctrl-Z ends each text.

```
A>ED HI.ASM

*#a

*FHi!^Z0LT
msg:    DB      'Hi!',13,10,'$'

*BSHi!^ZHello!^Z0LT
msg:    DB      'Hello!',13,10,'$'

*e
```

`0LT` moves to the start of the line and types it. After `F`, the pointer is after the text that ED found. So `B` goes back to the start of the buffer before the substitution. The command letters can be uppercase or lowercase. ED keeps the text as you type it.

ED keeps the old file as `HI.BAK`. Assemble, load and run the program again:

```
A>ASM HI.AAZ
CP/M-5801 ASSEMBLER VERS 1.0
0113H
0 ERROR(S)
END OF ASSEMBLY

A>LOAD HI
...
A>HI
Hello!
```

In `ASM HI.AAZ`, the three letters after the dot are drives. ASM reads the source from A: and writes the HEX file to A:. `Z` tells ASM to write no listing. The [utility reference](../reference/utilities.md#asm) describes these letters.

## Do it in one command

Put the three commands in a SUBMIT file. [Tutorial 4](04-files-and-disks.md) shows how.

## Next

- [Tutorial 3](03-debugging.md): run the program in the debugger DDT.
- [Example programs](../examples/README.md): programs that read the console and files.
- [Programming guide](../reference/programming.md): the BDOS functions and the registers.
