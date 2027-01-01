# C programs for CP/M-5801

`tools/ccpm.py` builds a CP/M program from C. It uses the SDCC compiler of `../sdcc-pc1500` and the library in this directory.

```bash
python3 tools/ccpm.py -o HELLO.COM hello.c
```

```c
#include <stdio.h>

int main (int argc, char **argv)
{
    printf ("Hello, %s\n", argc > 1 ? argv[1] : "CP/M");
    return 0;
}
```

| Option | Meaning |
|---|---|
| `-o FILE` | The program to make |
| `-b DIR` | The directory for the objects and the listings. The default is `build/c/NAME` |
| `-I DIR`, `-D NAME` | As for other C compilers |
| `-X OPTION` | Another option for SDCC |
| `--lib-only` | Build only the library, in `build/c/lib` |

A file can also be assembly, with the type `.asm`. It must have the syntax of the SDCC assembler. The environment variable `SDCC` gives another place for the compiler.

## The library

The library has the standard functions of SDCC and these headers:

| Header | Contents |
|---|---|
| `stdio.h` | `printf`, `puts`, `getchar` and so on, and files: `fopen`, `fread`, `fwrite`, `fseek`, `fgets`, `fprintf`, `remove`, `rename` |
| `stdlib.h` | The functions of SDCC, `exit` and `itoa` |
| `conio.h` | Keys without echo (`getch`, `kbhit`, `getk`) and the screen (`scr_clear`, `scr_goto`, `scr_putc`, `scr_puts`, `scr_reverse`) |
| `cpm.h` | The BDOS, the BIOS, the FCB. The names are those of the Amsterdam Compiler Kit |

The end of `main` and `exit` close the files. Then CP/M starts again with a warm boot.

## Limits

- The locals of a function are static. A function that calls itself must have the word `__reentrant`.
- An `int` has 16 bits, high byte first. The FCB and the other CP/M structures have the low byte first.
- The stack has 768 bytes.
- `malloc` uses the memory from the end of the program to the stack. So do `cpm_ram` and `cpm_ramtop` of `cpm.h`. A program must use only one of the two ways.
- The difference of two pointers is an `int`. If it can be more than 32767, convert the pointers to `unsigned int` first.
- A character in the last column of the screen moves the cursor to the next line. Do not send a new line after a full line.

[LH5801.md](../../sdcc-pc1500/LH5801.md) in `sdcc-pc1500` explains the compiler and how to call assembly.

`test/clib.c` tests the library. `make test-apps` runs it.
