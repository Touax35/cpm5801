# ASM language reference

This page gives the source language of ASM, the assembler that runs on CP/M-5801. The [utility reference](utilities.md#asm) tells you how to start ASM.

The language follows ASLH5801, the LH5801 assembler of the build. The instructions have the same syntax. The directives also accept the names of the CP/M 2.2 ASM (`ORG`, `EQU`, `DB`, `DW`, `DS`, `END`). An ASM source that uses only the common parts gives the same code with both assemblers. The test `asm` makes sure that this is true for all instruction forms.

## Lines

Each line has up to four fields:

```
label:  operation  operands  ; comment
```

- A label starts in column 1. It can end with `:`. A label that does not start in column 1 must end with `:`.
- The operation is an instruction or a directive. It comes after the label, or after a space or a tab.
- The operands follow the operation. Spaces between the operands are allowed.
- A comment starts with `;` and continues to the end of the line.

A line can be empty or contain only a comment. ASM keeps the first 127 characters of a line.

Uppercase and lowercase letters are the same in labels, operations, registers and numbers. Text in quotes keeps its case.

## Symbols

A symbol starts with a letter or `_`. The other characters are letters, digits and `_`. ASM uses the first 13 characters. A symbol gets its value in one of these ways:

| Line | Value |
|---|---|
| `name:` | The address of the line |
| `name EQU expr` | The value of the expression |
| `name = expr` | The same as `EQU` |

A label must have one definition only. An `EQU` can refer to a later symbol, but ASM finds its value in the second pass only. So define a constant before its first use.

## Numbers and expressions

| Form | Value |
|---|---|
| `123` | A decimal number |
| `0x7F` or `7FH` | A hexadecimal number. With `H`, the number must start with a digit: `0FFH`. |
| `'c` or `'c'` | The code of the character c |
| `.` or `$` | The address of the current line |
| `name` | The value of a symbol |
| `(expr)` | The value of the expression |

The operators:

| Operator | Meaning |
|---|---|
| `-x` `+x` | Negative, positive |
| `<x` | The low byte of x |
| `>x` | The high byte of x |
| `x*y` `x/y` | Multiply, divide |
| `x+y` `x-y` | Add, subtract |
| `x&y` `x\|y` | Bitwise AND, OR |

The unary operators come first. Then `*` and `/`. Then `+`, `-`, `&` and `|`. Operators of the same level work from left to right. All values are 16 bits.

The unary operators apply to the next number only. `>msg+1` is `(>msg)+1`. To get the high byte of `msg+1`, write `>(msg+1)`.

## Directives

A directive can start with a dot, as in ASLH5801: `.org` is the same as `ORG`.

| Directive | Action |
|---|---|
| `ORG expr` | Sets the address of the next line. Without `ORG`, the code starts at 0100H. |
| `name EQU expr` | Gives the value to the symbol |
| `DB item,item,...` | Puts bytes. An item is an expression (its low byte) or a text in quotes. |
| `DW expr,expr,...` | Puts 16-bit words, high byte first |
| `DS expr` | Reserves bytes. ASM puts nothing in them. |
| `ASCII /text/` | Puts the text. The first character after `ASCII` is the delimiter. |
| `END` | Ends the source. ASM ignores the lines after `END`. |
| `BYTE`, `WORD`, `BLKB` | The same as `DB`, `DW`, `DS` |
| `AREA`, `TITLE`, `MODULE`, `SBTTL` | Ignored, for sources from ASLH5801 |

In `DB`, a text is in single or double quotes: `'Hello'` or `"Hello"`. For a single quote, ASM looks at the character after the closing quote. If it is a comma or the end of the line, the quotes contain a text. In other cases, `'c` is a character value: `DB 'A+1` gives 42H.

`DW` puts the high byte first, as the LH5801 reads code addresses. The CP/M data structures (FCB, DPB) use the low byte first. For such data, use `DB <value,>value`.

## Instructions

The operands follow the syntax of the Sharp manual and of ASLH5801:

| Operand | Meaning |
|---|---|
| `A`, `XL`, `XH`, `YL`, `YH`, `UL`, `UH` | 8-bit registers |
| `X`, `Y`, `U`, `S`, `P` | 16-bit registers |
| `#n` | An immediate byte |
| `(X)`, `(Y)`, `(U)` | The byte at the address in the register, in memory space ME0 |
| `(ab)` | The byte at the address ab, in ME0 |
| `#(X)`, `#(ab)` | The same, in memory space ME1 (the I/O registers) |
| `label` | A target address |

Branches (`BCH`, `BZS`, and the others) use a 1-byte distance. Give a label, and ASM selects the forward or the backward form. The target must be within 255 bytes. You can also give a raw distance: `BCH +5` or `BCH -5`.

`LOP` takes the raw distance back, as in ASLH5801. Write `LOP .+2-label` to loop back to `label`.

`VEJ` takes its vector, an even number from C0H to F6H: `VEJ 0C0H`.

The table gives all instructions and forms. In the forms, `ab` is a 16-bit address, `n` is a byte, `v` is a vector and `d` is a distance.

| Mnemonic | Operation | Forms |
|---|---|---|
| ADC | Add to A, with the carry | `ADC (ab)` `ADC (U)` `ADC (X)` `ADC (Y)` `ADC #(ab)` `ADC #(U)` `ADC #(X)` `ADC #(Y)` `ADC #n` `ADC UH` `ADC UL` `ADC XH` `ADC XL` `ADC YH` `ADC YL` |
| ADI | Add a byte to A (with C) or to memory | `ADI (ab),#n` `ADI (U),#n` `ADI (X),#n` `ADI (Y),#n` `ADI #(ab),#n` `ADI #(U),#n` `ADI #(X),#n` `ADI #(Y),#n` `ADI A,#n` |
| ADR | Add A to a 16-bit register | `ADR U` `ADR X` `ADR Y` |
| AEX | Exchange the two 4-bit halves of A | `AEX` |
| AM0 | A to the timer, bit 8 = 0 | `AM0` |
| AM1 | A to the timer, bit 8 = 1 | `AM1` |
| AND | AND with A | `AND (ab)` `AND (U)` `AND (X)` `AND (Y)` `AND #(ab)` `AND #(U)` `AND #(X)` `AND #(Y)` `AND #n` |
| ANI | AND a byte with A or with memory | `ANI (ab),#n` `ANI (U),#n` `ANI (X),#n` `ANI (Y),#n` `ANI #(ab),#n` `ANI #(U),#n` `ANI #(X),#n` `ANI #(Y),#n` `ANI A,#n` |
| ATP | A to the data bus port | `ATP` |
| ATT | A to T (the flags) | `ATT` |
| BCH | Branch | `BCH label` |
| BCR | Branch on C clear | `BCR label` |
| BCS | Branch on C set | `BCS label` |
| BHR | Branch on H clear | `BHR label` |
| BHS | Branch on H set | `BHS label` |
| BII | Test the bits of A or of memory with a byte (AND, no store) | `BII (ab),#n` `BII (U),#n` `BII (X),#n` `BII (Y),#n` `BII #(ab),#n` `BII #(U),#n` `BII #(X),#n` `BII #(Y),#n` `BII A,#n` |
| BIT | Test the bits of A with memory or a byte (AND, no store) | `BIT (ab)` `BIT (U)` `BIT (X)` `BIT (Y)` `BIT #(ab)` `BIT #(U)` `BIT #(X)` `BIT #(Y)` `BIT #n` |
| BVR | Branch on V clear | `BVR label` |
| BVS | Branch on V set | `BVS label` |
| BZR | Branch on Z clear | `BZR label` |
| BZS | Branch on Z set | `BZS label` |
| CDV | Clear the divider of the clock | `CDV` |
| CIN | Compare A with (X), then X+1 | `CIN` |
| CPA | Compare A | `CPA (ab)` `CPA (U)` `CPA (X)` `CPA (Y)` `CPA #(ab)` `CPA #(U)` `CPA #(X)` `CPA #(Y)` `CPA UH` `CPA UL` `CPA XH` `CPA XL` `CPA YH` `CPA YL` `CPA #n` |
| CPI | Compare a register with a byte | `CPI A,#n` `CPI UH,#n` `CPI UL,#n` `CPI XH,#n` `CPI XL,#n` `CPI YH,#n` `CPI YL,#n` |
| DCA | Decimal add to A | `DCA (U)` `DCA (X)` `DCA (Y)` `DCA #(U)` `DCA #(X)` `DCA #(Y)` |
| DCS | Decimal subtract from A | `DCS (U)` `DCS (X)` `DCS (Y)` `DCS #(U)` `DCS #(X)` `DCS #(Y)` |
| DEC | Decrement | `DEC A` `DEC U` `DEC UH` `DEC UL` `DEC X` `DEC XH` `DEC XL` `DEC Y` `DEC YH` `DEC YL` |
| DRL | Rotate the 4-bit digits of A and (X) left | `DRL (X)` `DRL #(X)` |
| DRR | Rotate the 4-bit digits of A and (X) right | `DRR (X)` `DRR #(X)` |
| EAI | Exclusive OR of A with a byte | `EAI #n` |
| EOR | Exclusive OR with A | `EOR (ab)` `EOR (U)` `EOR (X)` `EOR (Y)` `EOR #(ab)` `EOR #(U)` `EOR #(X)` `EOR #(Y)` `EOR #n` |
| HLT | Halt until an interrupt | `HLT` |
| INC | Increment | `INC A` `INC U` `INC UH` `INC UL` `INC X` `INC XH` `INC XL` `INC Y` `INC YH` `INC YL` |
| ITA | Input port to A | `ITA` |
| JMP | Jump | `JMP ab` |
| LDA | Load A | `LDA (ab)` `LDA (U)` `LDA (X)` `LDA (Y)` `LDA #(ab)` `LDA #(U)` `LDA #(X)` `LDA #(Y)` `LDA UH` `LDA UL` `LDA XH` `LDA XL` `LDA YH` `LDA YL` `LDA #n` |
| LDE | Load A from (r), then r-1 | `LDE U` `LDE X` `LDE Y` |
| LDI | Load a byte (or S) with a value | `LDI A,#n` `LDI S,#ab` `LDI UH,#n` `LDI UL,#n` `LDI XH,#n` `LDI XL,#n` `LDI YH,#n` `LDI YL,#n` |
| LDX | Load X from a 16-bit register | `LDX P` `LDX S` `LDX U` `LDX X` `LDX Y` |
| LIN | Load A from (r), then r+1 | `LIN U` `LIN X` `LIN Y` |
| LOP | UL-1, branch back while UL was not 0 | `LOP d` |
| NOP | No operation | `NOP` |
| OFF | Turn off the BF flip-flop | `OFF` |
| ORA | OR with A | `ORA (ab)` `ORA (U)` `ORA (X)` `ORA (Y)` `ORA #(ab)` `ORA #(U)` `ORA #(X)` `ORA #(Y)` `ORA #n` |
| ORI | OR a byte with A or with memory | `ORI (ab),#n` `ORI (U),#n` `ORI (X),#n` `ORI (Y),#n` `ORI #(ab),#n` `ORI #(U),#n` `ORI #(X),#n` `ORI #(Y),#n` `ORI A,#n` |
| POP | Pop from the stack | `POP A` `POP U` `POP X` `POP Y` |
| PSH | Push to the stack | `PSH A` `PSH U` `PSH X` `PSH Y` |
| RDP | Reset the display flip-flop | `RDP` |
| REC | Clear C | `REC` |
| RIE | Disable the interrupts | `RIE` |
| ROL | Rotate A left through C | `ROL` |
| ROR | Rotate A right through C | `ROR` |
| RPU | Reset the PU flip-flop | `RPU` |
| RPV | Reset the PV flip-flop | `RPV` |
| RTI | Return from an interrupt | `RTI` |
| RTN | Return from a subroutine | `RTN` |
| SBC | Subtract from A, with the borrow | `SBC (ab)` `SBC (U)` `SBC (X)` `SBC (Y)` `SBC #(ab)` `SBC #(U)` `SBC #(X)` `SBC #(Y)` `SBC UH` `SBC UL` `SBC XH` `SBC XL` `SBC YH` `SBC YL` `SBC #n` |
| SBI | Subtract a byte from A, with the borrow | `SBI A,#n` |
| SDE | Store A at (r), then r-1 | `SDE U` `SDE X` `SDE Y` |
| SDP | Set the display flip-flop | `SDP` |
| SEC | Set C | `SEC` |
| SHL | Shift A left | `SHL` |
| SHR | Shift A right | `SHR` |
| SIE | Enable the interrupts | `SIE` |
| SIN | Store A at (r), then r+1 | `SIN U` `SIN X` `SIN Y` |
| SJP | Call a subroutine | `SJP ab` |
| SPU | Set the PU flip-flop | `SPU` |
| SPV | Set the PV flip-flop | `SPV` |
| STA | Store A | `STA (ab)` `STA (U)` `STA (X)` `STA (Y)` `STA #(ab)` `STA #(U)` `STA #(X)` `STA #(Y)` `STA UH` `STA UL` `STA XH` `STA XL` `STA YH` `STA YL` |
| STX | Copy X to a 16-bit register (STX P jumps) | `STX P` `STX S` `STX U` `STX X` `STX Y` |
| TIN | Copy (X) to (Y), then X+1 and Y+1 | `TIN` |
| TTA | T (the flags) to A | `TTA` |
| VCR | Vector call on C clear | `VCR n` |
| VCS | Vector call on C set | `VCS n` |
| VEJ | Vector call through FFvv | `VEJ v` |
| VHR | Vector call on H clear | `VHR n` |
| VHS | Vector call on H set | `VHS n` |
| VMJ | Vector call through FFnn | `VMJ n` |
| VVS | Vector call on V set | `VVS n` |
| VZR | Vector call on Z clear | `VZR n` |
| VZS | Vector call on Z set | `VZS n` |

## Listing

The listing (`NAME.PRN`) has one line for each source line:

```
E AAAA BBBBBBBB+source line
```

- `E` is the error letter, or a space.
- `AAAA` is the address in hexadecimal. For `EQU`, it is the value.
- `BBBBBBBB` is up to 4 bytes of code. A `+` shows that the line has more bytes.

## Errors

ASM gives each line with an error a letter. The letter is in column 1 of the listing. ASM also types these lines on the console. A line with an error gives no code, except for `U`, `M`, `P` and `R`.

| Letter | Error |
|---|---|
| `O` | The operation is not an instruction or a directive |
| `S` | Syntax: the operands do not match a form of the instruction, or an expression has an error |
| `U` | A symbol has no definition. Its value is 0. |
| `M` | A label has more than one definition |
| `P` | Phase: a label has a different address in the second pass. A forward `EQU` in an `ORG` or a `DS` usually causes it. |
| `R` | Range: the branch target is more than 255 bytes away |

## Differences from ASLH5801

| Feature | ASLH5801 | ASM |
|---|---|---|
| Macros, `.include`, conditional assembly | Yes | No |
| Areas and relocation, the linker | Yes | No: one absolute program |
| Symbols | Case-sensitive, long | Case-insensitive, 13 characters |
| `EQU`, `DB`, `DW`, `DS` | No (`=`, `.db`, `.dw`, `.ds`) | Yes, and the ASLH5801 names too |
| Numbers with `H` | No | Yes |
| Text in `DB` | No (`.ascii`) | Yes |
| The V register (`.lh5801v`) | Yes | No |
| Output | Object file, then `aslink` | Intel HEX file, then LOAD |
