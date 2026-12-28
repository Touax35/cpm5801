# Work with disk images

A disk of CP/M-5801 is a file on your computer. So you prepare, copy and fill disks on your computer, with the emulator stopped. Run the commands of this chapter in the top directory of the repository.

## Disk tasks in other CP/M systems

A CP/M system for real floppy disks has programs that format, copy and configure. CP/M-5801 does these tasks on the host, or does not need them. This table compares it with the utilities of the SoftCard:

| SoftCard utility | Task | In CP/M-5801 |
|---|---|---|
| `FORMAT` | Format a disk | The emulator makes a formatted image |
| `COPY` | Copy a disk | Copy the image file |
| `COPY` with `/S` | Copy the system only | `--sysgen` |
| `CPM56` | Make a larger system | Not necessary: the system has 64 KB |
| `RW13` | Read disks of an older format | cpmtools, see below |
| `APDOS` | Get files from another operating system | `cpmcp` |
| `CONFIGIO` | Set up the terminal and the drivers | Configure your terminal, or [replace a driver](software-details.md#replace-a-device-driver) |
| `DOWNLOAD`, `UPLOAD` | Move files to and from another computer | `cpmcp`, or the reader and the punch |

## Format notation

In the commands, replace a word in capitals, such as `DISK`, with your own file name.

## Make a new disk

The emulator makes a disk image that does not exist. The new disk is formatted and empty. To give drive B: a new disk, start the emulator with a new file name:

```bash
build/cpm5801 --rom build/os/boot.hex --drive A=build/a.img --drive B=DISK.img
```

`make run` does not attach drive D:. Add `--drive D=DISK.img` to a command of this kind to use it.

## Copy a disk

Copy the image file:

```bash
cp build/a.img backup.img
```

The copy of a system disk is also a system disk.

## Protect a disk

To attach an image as read-only, use `--ro` in place of `--drive`. CP/M then gives an error if a program writes to the disk.

## Make a system disk

A system disk has the CCP, the BDOS and the BIOS on its system tracks. This command makes `build/a.img` if it does not exist, or puts the new system and the new utilities on it:

```bash
make sysgen
```

It keeps your other files. To put the system on another image, without the utilities, load the three parts and use `--sysgen`:

```bash
build/cpm5801 --drive A=DISK.img --hex build/os/ccp.hex \
  --hex build/os/bdos.hex --hex build/os/bios.hex --sysgen A
```

This command writes to the first 3 tracks of the image. Use a new image or a system disk. On a disk with files that another system made with 2 system tracks, the command destroys data.

## Move files between the host and a disk

cpmtools lists and copies the files of an image. It reads the disk formats from a file named `diskdefs` in the current directory. Copy that file first:

```bash
cp os/diskdefs build/
cd build
cpmls -f cpm5801 a.img
cpmcp -f cpm5801 a.img NOTES.TXT 0:notes.txt
cpmcp -f cpm5801 a.img 0:notes.txt NOTES.TXT
```

The first `cpmcp` command copies a file from the host to user area 0 of the disk. The second one copies it back. For the hard disk image `c.img`, use `-T raw -f cpm5801-hd`. Without `-T raw`, cpmtools cannot open a new hard disk image.

A text file of CP/M ends each line with a carriage return and a line feed. Change the line ends of a file from Linux or macOS before you copy it:

```bash
sed 's/$/\r/' NOTES.TXT > NOTES.CRLF
```

## Move text through the reader and the punch

PIP can move a text file between the host and CP/M without cpmtools. These commands run in CP/M:

```
A>PIP NOTES.TXT=RDR:
A>PIP PUN:=NOTES.TXT
```

The first command reads the file `reader.txt` of the host up to its end. The second command adds `NOTES.TXT` to the file `punch.txt`. Both files are in the directory where the emulator runs. The method is for text only, because it stops at the first Ctrl-Z (1AH).

## Get files from a disk of another CP/M system

An 8-inch disk image of 8080 CP/M usually has 2 system tracks, so CP/M-5801 cannot read it. cpmtools knows this format as `ibm-3740`. Run these commands in a directory that has no file `diskdefs`, so that cpmtools uses its own list of formats:

```bash
mkdir files
cpmcp -T raw -f ibm-3740 OLD.img '0:*.*' files/
```

`-T raw` tells cpmtools to read the file as a plain image. Then copy the files to a CP/M-5801 disk. Text and data files work. A program for the 8080 or the Z80 does not run.

## Messages of the emulator

| Message | Cause |
|---|---|
| `cpm5801: FILE: not a hard disk image (8 MB)` | The image after `--hd` has another size |
| `cpm5801: --sysgen: no disk in drive X:` | No `--drive` option names the drive of `--sysgen` |
| `cpm5801: --sysgen: write error` | The image is read-only, or the host disk is full |
| `cpm5801: FILE:N: bad Intel HEX record` | Line N of the HEX file has an error |
| `cpm5801: illegal opcode at PC=XXXX` | A program jumped to bytes that are not LH5801 code |
| `cpm5801: stopped after N instructions` | The limit of `--max-steps` stopped the program |

Other messages give the file name and the reason from your operating system.

## Start the emulator with other options

The [machine reference](../reference/machine.md#command-line) lists all the options of `build/cpm5801` and its exit codes.
