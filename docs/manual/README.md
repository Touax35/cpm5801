# The CP/M-5801 manual

This directory holds chapters of the printed books.

The command `make manual` builds all the books as `build/cpm5801-NAME.pdf`. It needs Python 3 and XeLaTeX. With the KiCad command line tool, it also puts the board schematic into the manual. The program `tools/mkmanual.py` puts the pages of `docs/` in order. A page can be in several books, so each subject has one source. The list of the books is at the start of that program.

The books follow the plans of the classic CP/M documents. The text is new.

| Book | Plan of |
|---|---|
| `manual` | The manual of the Microsoft SoftCard |
| `system` | The CP/M Operating System Manual of Digital Research |
| `interface` | The CP/M 2.0 Interface Guide |
| `alteration` | The CP/M 2.0 System Alteration Guide |
| `reference` | The CP/M reference manual of the SoftCard |
| `users22` | The CP/M 2.0 User's Guide for owners of CP/M 1.4 |
| `programmer` | The Programmer's Guide to CP/M, edited by Sol Libes |
| `card` | The CP/M Programmer's Reference Guide of *Microsystems* |

These pages are used by the books only, or first of all:

| Page | Contents |
|---|---|
| [Introduction](introduction.md) | The system and its differences |
| [Software details](software-details.md) | Conventions for programmers |
| [The hardware board](hardware.md) | The board design |
| [Work with disk images](host-tools.md) | Disk tasks on the host |
| [For users of CP/M 2.2](cpm22-users.md) | What changes from the 8080 system |
| [First programs](programmers-guide.md) | A programming course |
| [Quick reference](quick-reference.md) | The reference card |
| [ASCII character codes](ascii.md) | A table |

The directory `examples/` holds the programs that these pages show.
