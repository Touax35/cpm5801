# Your first programs

This part takes you from a first program to a program that reads records of a file. Each program is complete. You need the tools of the system disk only: ED, ASM, LOAD and DDT.

## The cycle

```
A>ED HELLO.ASM
A>ASM HELLO
A>LOAD HELLO
A>HELLO
```

ED writes the source. ASM makes `HELLO.HEX` and the listing `HELLO.PRN`. LOAD makes `HELLO.COM`. If the program does not work, `DDT HELLO.COM` shows what it does.

## Print a message

<!-- include: ../examples/hello.asm -->

Three points matter. `ORG 100H` puts the program where CP/M loads it. UL gets the function number and Y the address of the text. `RTN` goes back to the CCP.

## Read a line

This program asks for a line with function 10 and prints it in uppercase.

<!-- include: ../examples/upcase.asm -->

The BDOS keeps no register. So the loop saves what it still needs before each call.

## Read the command line

The CCP puts the rest of the command line at 0080H, and the first file name in the FCB at 005CH.

<!-- include: ../examples/tail.asm -->

## Read a file

This program counts the lines and the characters of a text file. It opens the file, then reads one record after the other until function 20 gives a value that is not 0.

<!-- include: ../examples/wc.asm -->

## Read one record

With random access, a program reads a record by its number, without the records before it. REC asks for a number from 0 to 9 and types that record of the file.

<!-- include: examples/rec.asm -->

```
A>REC NUMS.TXT
Record (0-9): 2
This is record 2
A>REC NUMS.TXT
Record (0-9): 7
NO DATA
```

`NUMS.TXT` is a text file in which each line is 128 characters long, with the carriage return and the line feed. So each line is one record.

## When a program does not work

1. Look for error letters in the listing. A line with an error gives no code.
2. Load the program into [DDT](../reference/ddt.md) and set a breakpoint before the first wrong action.
3. Look at the registers with X.
4. Examine the usual causes: a missing `REC` or `SEC`, a `BCS` that must be `BCR`, a register that a BDOS call changed, and a 16-bit value with the bytes in the wrong order.

If the program makes the emulator stop with `illegal opcode`, it jumped into data, or it used the stack wrongly.
