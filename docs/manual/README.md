# The CP/M-5801 manual

This directory holds the chapters that exist only in the printed manual. The plan of the manual follows the plan of the manual that Microsoft supplied with its SoftCard, a Z80 card that runs CP/M on the Apple II. The text is new, and it describes CP/M-5801.

The command `make manual` builds the manual as `build/cpm5801-manual.pdf`. It needs Python 3 and XeLaTeX. With the KiCad command line tool, it also puts the board schematic into the manual. The program `tools/mkmanual.py` puts the chapters of this directory and the other pages of `docs/` in order. So each subject has one source. The list of the chapters is at the start of that program.

| Page | Part of the manual |
|---|---|
| [Introduction](introduction.md) | Introduction |
| [Software details](software-details.md) | Part 2 |
| [The hardware board](hardware.md) | Part 2 |
| [Work with disk images](host-tools.md) | Part 5 |
| [ASCII character codes](ascii.md) | Appendices |

The directory `examples/` holds the programs that the chapters show.
