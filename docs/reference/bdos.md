# BDOS function reference

This chapter gives each function of the BDOS (basic disk operating system) in detail. Read the [programming guide](programming.md) first. It gives the memory map, page zero and the FCB (file control block).

## Call conventions

A program puts the function number in UL and the argument in Y or YL. Then it executes `SJP 5`. The BDOS returns an 8-bit result in A and a 16-bit result in X. XL is equal to A.

The BDOS does not keep A, X, Y, U or the flags. It uses a stack of its own, so a call needs only the 2 bytes of the return address on the stack of the program.

A function number above 40 does nothing and returns 0.

## Console and device functions

### Function 0: system reset

Goes to the warm boot entry of the BIOS. It does not return.

### Function 1: console input

Waits for a key, returns it in A and echoes it. A graphic character, a carriage return, a line feed, a backspace and a tab are echoed. A tab moves to the next column that is a multiple of 8.

### Function 2: console output

Sends the character in YL to the console, with the same tab expansion. While it prints, the BDOS looks at the keyboard. Ctrl-S stops the output until the next key. If that key is Ctrl-C, the BDOS does a warm boot. If Ctrl-P is active, the character also goes to the printer.

### Functions 3, 4 and 5: reader, punch and list

Function 3 returns the next character of the reader in A. Function 4 sends YL to the punch. Function 5 sends YL to the printer.

### Function 6: direct console input and output

The BDOS does not look for control keys and does not echo.

| YL | Action |
|---|---|
| FFH | A = the key, or 0 if no key is ready |
| FEH | A = the status of the console: FFH if a key is ready, else 0 |
| Other | Sends the character YL |

### Functions 7 and 8: I/O byte

Function 7 returns the byte at 0003H. Function 8 sets it from YL. The BIOS of CP/M-5801 does not use the byte, so it connects no device to another one.

### Function 9: print a string

Y gives the address of a string that ends with `$`. The BDOS sends the characters before the `$`, with tab expansion.

### Function 10: read a console line

Y gives the address of a buffer:

| Offset | Contents | Set by |
|---|---|---|
| 0 | The maximum number of characters, 1 to 255 | The program |
| 1 | The number of characters read | The BDOS |
| 2 | The characters, without the carriage return | The BDOS |

The line ends at Enter or when the buffer is full. The editing keys are the keys of the command line: Backspace, DEL, Ctrl-U, Ctrl-X, Ctrl-R, Ctrl-E and Ctrl-P. Ctrl-C does a warm boot if it is the first character.

### Function 11: console status

Returns A = 01H if a key is ready, else 0. If the ready key is Ctrl-S, the BDOS stops and waits for one more key.

### Function 12: version number

Returns X = 0022H, the number of CP/M 2.2.

## Disk functions

### Function 13: reset the disk system

Selects A:, sets the DMA address to 0080H and removes the read-only state of all drives. The next access to a drive reads its directory again.

### Function 14: select a drive

YL gives the drive, 0 for A:. If the drive does not exist, the BDOS shows `Bdos Err On d: Select` and, after a key, does a warm boot.

### Function 15: open a file

Y gives the FCB. Set ex and s2 to 0 before the call, and cr to 0 before the first read. The BDOS searches the current user area and copies the directory entry into the FCB. It returns the directory code 0 to 3, or FFH if the file does not exist.

### Function 16: close a file

Writes the data of the FCB into the directory. It returns 0 to 3, or FFH if the directory has no entry with this name. Close each file that you write. A file that you only read needs no close.

### Functions 17 and 18: search

Function 17 searches for the first entry that matches the FCB. A `?` matches any character. Function 18 gives the next entry. It must follow function 17 or 18, with no other disk call between them.

The result 0 to 3 selects one of 4 entries of 32 bytes in the DMA buffer. The entry starts at the DMA address plus 32 times A. FFH means that no entry is left.

### Function 19: delete files

Deletes all files that match the FCB. The name can contain `?`. It returns 0 to 3, or FFH if no file matches.

### Function 20: read sequential

Reads the next record of 128 bytes into the DMA buffer and adds 1 to cr. It goes to the next extent when necessary. It returns 0, or a value that is not 0 at the end of the file.

### Function 21: write sequential

Writes the DMA buffer as the next record. It returns 0, or a value that is not 0 if the disk or the directory is full.

### Function 22: make a file

Creates a directory entry for the name in the FCB and opens it. The BDOS does not look for a file with the same name, so delete the old file first. It returns 0 to 3, or FFH if the directory is full.

### Function 23: rename

The first 16 bytes of the FCB give the old name. The bytes from offset 16 give the new name. It returns 0 to 3, or FFH if the old file does not exist.

## Disk system functions

### Function 24: login vector

Returns in X one bit for each drive that the BDOS used since the last reset. Bit 0 is A:.

### Function 25: current drive

Returns A = 0 for A:, 1 for B:, and so on.

### Function 26: set the DMA address

Y gives the address of the buffer of 128 bytes for the disk functions. A warm boot and function 13 set it back to 0080H.

### Function 27: address of the allocation vector

Returns in X the address of the allocation vector of the current drive. Each bit is one block, with block 0 in bit 7 of the first byte. A set bit means that the block is in use.

### Functions 28 and 29: write protection

Function 28 makes the current drive read-only until the next warm boot. Function 29 returns in X one bit for each read-only drive.

### Function 30: set file attributes

The FCB names the file. Bit 7 of t1 sets read-only, and bit 7 of t2 sets the system attribute. The BDOS writes these bits into the directory.

### Function 31: address of the DPB

Returns in X the address of the disk parameter block of the current drive. The [alteration guide](alteration.md#the-disk-parameter-block) gives its format.

### Function 32: user area

If YL is FFH, the BDOS returns the current user area in A. Other values set the user area.

## Random access

A random record number is in r0, r1 and r2, with r0 as the low byte. r2 must be 0, so a file has at most 65536 records, or 8 MB.

### Function 33: read random

Reads the record with the number in r0 to r2 into the DMA buffer. The open of the file must come first. The function does not add 1 to the record number. A following sequential read gives the same record again.

### Function 34: write random

Writes the DMA buffer to the record with the number in r0 to r2. The BDOS creates a new extent if necessary.

### Result codes of functions 33, 34 and 40

| A | Meaning |
|---|---|
| 0 | No error |
| 1 | The block of the record was never written (read) |
| 2 | The disk is full (write) |
| 3 | The BDOS cannot close the current extent |
| 4 | The extent was never written (read) |
| 5 | The directory is full (write) |
| 6 | The record number is above the range: r2 is not 0 |

The BDOS knows which blocks a file has, not which records. A record that was never written, in a block that the file has, gives 0 and the old contents of the disk.

### Function 35: file size

Sets r0 to r2 to the number of the record after the last one. A write at this record adds to the end of the file.

### Function 36: set random record

Sets r0 to r2 to the record that sequential access uses next.

### Function 37: reset drives

Y gives one bit for each drive. The BDOS forgets the state of these drives. It returns 0.

### Function 40: write random with zero fill

As function 34. If the BDOS gets a new block for the record, it first fills the block with zeros.

## Errors of the BDOS

For a disk error, the BDOS shows a message and waits for a key. The function does not return a code for these errors.

| Message | Cause | After a key |
|---|---|---|
| `Bdos Err On d: Bad Sector` | The BIOS reports a read or write error | Ctrl-C does a warm boot. Another key ignores the error. |
| `Bdos Err On d: Select` | The drive does not exist | Warm boot |
| `Bdos Err On d: R/O` | A write to a read-only drive | Warm boot |
| `Bdos Err On d: File R/O` | A write, delete or rename of a read-only file | Warm boot |
