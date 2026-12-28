/*
SPDX-License-Identifier: GPL-3.0-or-later

Copyright (C) 2026 Lionel Tchernatinsky mailto:lionel@tchernatins.ky
*/

/* CP/M-5801: a CP/M machine built around the flat-bus LH5801 model.

   ME0  0000H-FFFFH  64 KB of RAM. At reset a boot ROM covers F800H-FFFFH
                     for reads; writes always go to RAM. Writing ROM_OFF
                     removes the ROM.
   ME1  F000H-F0FFH  I/O registers (see cpm_io.h).
        the rest     64 KB of RAM, free for later use.

   Disks are image files in the IBM 3740 layout (77 tracks of 26 sectors
   of 128 bytes), the reference format of CP/M 2.2 (cpmtools: ibm-3740). */

#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <termios.h>
#include <unistd.h>

#include "lh5801_model.h"
#include "cpm_io.h"

#define NDRIVES 16

struct drive {
  FILE *f;
  const char *path;
  int tracks, sectors, secsize;
  int readonly;
};

static uint8_t me0[0x10000];
static uint8_t me1[0x10000];
static uint8_t rom[ROM_SIZE];
static int rom_on;

static struct drive drives[NDRIVES];
static int dsk_drive;
static uint16_t dsk_track, dsk_sector, dsk_dma;
static uint8_t dsk_status;

static FILE *lst_file, *pun_file, *rdr_file;
static int rdr_tried;

static volatile sig_atomic_t exit_request = -1;
static int trace;

/* ------------------------------------------------------------ console */

static struct termios saved_tio;
static int tio_saved;
static int peek_char = -1;
static int stdin_eof;

static void console_restore(void)
{
  if (tio_saved)
    tcsetattr(STDIN_FILENO, TCSANOW, &saved_tio);
}

/* ^\ : end the run loop, so that the terminal is restored. */
static void console_quit(int sig)
{
  (void)sig;
  exit_request = 0;
}

static void console_init(void)
{
  struct termios t;

  if (!isatty(STDIN_FILENO))
    return;
  if (tcgetattr(STDIN_FILENO, &saved_tio) != 0)
    return;
  tio_saved = 1;
  atexit(console_restore);
  t = saved_tio;
  /* Raw input: CP/M does its own echo and line editing. ^C reaches the
     program (CP/M uses it for warm boot); ^\ still quits the emulator.
     So signals stay on for SIGQUIT only. Without IEXTEN the terminal
     does not take ^O and ^V for itself. */
  t.c_lflag &= ~(ICANON | ECHO | IEXTEN);
  t.c_lflag |= ISIG;
  t.c_cc[VINTR] = _POSIX_VDISABLE;
  t.c_cc[VSUSP] = _POSIX_VDISABLE;
  t.c_iflag &= ~(ICRNL | IXON);
  t.c_cc[VMIN] = 1;
  t.c_cc[VTIME] = 0;
  tcsetattr(STDIN_FILENO, TCSANOW, &t);
  signal(SIGQUIT, console_quit);
}

static int console_ready(void)
{
  struct pollfd p;
  unsigned char c;

  if (peek_char >= 0)
    return 1;
  if (stdin_eof)
    return 0;
  p.fd = STDIN_FILENO;
  p.events = POLLIN;
  if (poll(&p, 1, 0) <= 0)
    return 0;
  if (read(STDIN_FILENO, &c, 1) != 1) {
    stdin_eof = 1;
    return 0;
  }
  /* A piped script ends its lines with LF; CP/M expects CR. */
  peek_char = (c == '\n') ? '\r' : c;
  return 1;
}

/* A piped script holds the whole input at once, unlike a person typing.
 * CP/M checks the keyboard while it prints (the BDOS for ^S, DIR and
 * TYPE to stop on a key), and would eat the next command as typeahead.
 * So with a piped input the status shows a waiting key only to a program
 * that polls it again and again without printing: one that waits for a
 * key. */
#define SCRIPT_POLLS 1000
static int script_polls;

static int console_status(void)
{
  if (!isatty(STDIN_FILENO) && script_polls < SCRIPT_POLLS) {
    script_polls++;
    return 0;
  }
  return console_ready();
}

static int console_get(void)
{
  int c;

  while (!console_ready()) {
    if (exit_request >= 0)
      return 0x1A;
    if (stdin_eof) {
      /* End of a piped script: leave like the user would. */
      exit_request = 0;
      return 0x1A;
    }
    usleep(1000);
  }
  c = peek_char;
  peek_char = -1;
  script_polls = 0;     /* the next key waits for the next wait */
  return c;
}

static void console_put(int c)
{
  unsigned char b = (unsigned char)c;

  script_polls = 0;
  if (write(STDOUT_FILENO, &b, 1) < 0)
    exit_request = 1;
}

/* --------------------------------------------------------------- disks */

static int disk_rw(int write_op)
{
  struct drive *d;
  long off;
  int i;

  if (dsk_drive < 0 || dsk_drive >= NDRIVES || !drives[dsk_drive].f)
    return DSK_ERR_NODRIVE;
  d = &drives[dsk_drive];
  if (dsk_track >= d->tracks || dsk_sector < 1 || dsk_sector > d->sectors)
    return DSK_ERR_SEEK;
  if (write_op && d->readonly)
    return DSK_ERR_WPROT;
  off = ((long)dsk_track * d->sectors + (dsk_sector - 1)) * d->secsize;
  if (fseek(d->f, off, SEEK_SET) != 0)
    return DSK_ERR_IO;
  if (write_op) {
    for (i = 0; i < d->secsize; i++)
      fputc(me0[(uint16_t)(dsk_dma + i)], d->f);
    fflush(d->f);
  } else {
    for (i = 0; i < d->secsize; i++) {
      int c = fgetc(d->f);
      me0[(uint16_t)(dsk_dma + i)] = (c == EOF) ? 0xE5 : (uint8_t)c;
    }
  }
  return DSK_OK;
}

/* Attach an image. Its size gives its geometry: an 8 MB image is a
   hard disk, anything else an 8" floppy. A missing image is created,
   formatted (E5): a hard disk if hd is set. */
static int attach_drive(int n, const char *path, int readonly, int hd)
{
  struct drive *d = &drives[n];
  long size, need;

  d->f = fopen(path, readonly ? "rb" : "r+b");
  if (!d->f && !readonly) {
    d->f = fopen(path, "w+b");
    if (d->f) {
      need = hd ? (long)HD_TRACKS * HD_SECTORS * SECTOR_SIZE
                : (long)FD_TRACKS * FD_SECTORS * SECTOR_SIZE;
      while (need-- > 0)
        fputc(0xE5, d->f);
      fflush(d->f);
    }
  }
  if (!d->f) {
    fprintf(stderr, "cpm5801: %s: %s\n", path, strerror(errno));
    return -1;
  }
  fseek(d->f, 0, SEEK_END);
  size = ftell(d->f);
  d->path = path;
  d->secsize = SECTOR_SIZE;
  if (size == (long)HD_TRACKS * HD_SECTORS * SECTOR_SIZE) {
    d->tracks = HD_TRACKS;
    d->sectors = HD_SECTORS;
  } else {
    if (hd) {
      fprintf(stderr, "cpm5801: %s: not a hard disk image (8 MB)\n", path);
      return -1;
    }
    d->tracks = FD_TRACKS;
    d->sectors = FD_SECTORS;
  }
  d->readonly = readonly;
  return 0;
}

/* ----------------------------------------------------------- I/O space */

static uint8_t io_read(uint16_t a)
{
  switch (a) {
  case IO_CON_STAT:
    return (console_status() ? CON_RX_READY : 0) | CON_TX_READY;
  case IO_CON_DATA:
    return (uint8_t)console_get();
  case IO_AUX_DATA: {
    int c;
    if (!rdr_file && !rdr_tried) {
      rdr_file = fopen("reader.txt", "rb");   /* the paper tape reader */
      rdr_tried = 1;
    }
    c = rdr_file ? fgetc(rdr_file) : EOF;
    return c == EOF ? 0x1A : (uint8_t)c;
  }
  case IO_DSK_DRIVE: return (uint8_t)dsk_drive;
  case IO_DSK_TRACK_H: return dsk_track >> 8;
  case IO_DSK_TRACK_L: return dsk_track & 0xFF;
  case IO_DSK_SECTOR_H: return dsk_sector >> 8;
  case IO_DSK_SECTOR_L: return dsk_sector & 0xFF;
  case IO_DSK_DMA_H: return dsk_dma >> 8;
  case IO_DSK_DMA_L: return dsk_dma & 0xFF;
  case IO_DSK_STATUS: return dsk_status;
  default:
    return 0xFF;
  }
}

static void io_write(uint16_t a, uint8_t v)
{
  switch (a) {
  case IO_CON_DATA:
    console_put(v);
    break;
  case IO_LST_DATA:
    if (!lst_file)
      lst_file = fopen("printer.txt", "ab");
    if (lst_file) {
      fputc(v, lst_file);
      fflush(lst_file);
    }
    break;
  case IO_AUX_DATA:
    if (!pun_file)
      pun_file = fopen("punch.txt", "ab");
    if (pun_file) {
      fputc(v, pun_file);
      fflush(pun_file);
    }
    break;
  case IO_DSK_DRIVE: dsk_drive = v; break;
  case IO_DSK_TRACK_H: dsk_track = (dsk_track & 0x00FF) | (v << 8); break;
  case IO_DSK_TRACK_L: dsk_track = (dsk_track & 0xFF00) | v; break;
  case IO_DSK_SECTOR_H: dsk_sector = (dsk_sector & 0x00FF) | (v << 8); break;
  case IO_DSK_SECTOR_L: dsk_sector = (dsk_sector & 0xFF00) | v; break;
  case IO_DSK_DMA_H: dsk_dma = (dsk_dma & 0x00FF) | (v << 8); break;
  case IO_DSK_DMA_L: dsk_dma = (dsk_dma & 0xFF00) | v; break;
  case IO_DSK_CMD:
    if (v == DSK_CMD_READ || v == DSK_CMD_WRITE)
      dsk_status = (uint8_t)disk_rw(v == DSK_CMD_WRITE);
    else
      dsk_status = DSK_ERR_CMD;
    break;
  case IO_ROM_OFF:
    rom_on = 0;
    break;
  case IO_EXIT:
    exit_request = v;
    break;
  default:
    break;
  }
}

/* --------------------------------------------------------- memory hooks */

static uint64_t mem_read(uint64_t me, uint64_t addr)
{
  uint16_t a = (uint16_t)addr;

  if (me & 1) {
    if ((a & 0xFF00) == IO_BASE)
      return io_read(a);
    return me1[a];
  }
  if (rom_on && a >= ROM_BASE)
    return rom[a - ROM_BASE];
  return me0[a];
}

static void mem_write(uint64_t me, uint64_t addr, uint64_t byte)
{
  uint16_t a = (uint16_t)addr;

  if (me & 1) {
    if ((a & 0xFF00) == IO_BASE)
      io_write(a, (uint8_t)byte);
    else
      me1[a] = (uint8_t)byte;
    return;
  }
  me0[a] = (uint8_t)byte;
}

/* ----------------------------------------------------------------- main */

static int load_file(uint8_t *dst, size_t room, const char *path)
{
  FILE *f = fopen(path, "rb");
  size_t n;

  if (!f) {
    fprintf(stderr, "cpm5801: %s: %s\n", path, strerror(errno));
    return -1;
  }
  n = fread(dst, 1, room, f);
  if (!feof(f) && fgetc(f) != EOF)
    fprintf(stderr, "cpm5801: %s: truncated to %zu bytes\n", path, n);
  fclose(f);
  return 0;
}

/* Intel HEX, as aslink -i writes it: data records (00) and the end
   record (01). The bytes at addresses base..base+size-1 go to dst;
   any other address is an error. */
static int load_hex(uint8_t *dst, uint32_t base, uint32_t size,
                    const char *path)
{
  FILE *f = fopen(path, "r");
  char line[600];
  int lineno = 0;

  if (!f) {
    fprintf(stderr, "cpm5801: %s: %s\n", path, strerror(errno));
    return -1;
  }
  while (fgets(line, sizeof line, f)) {
    unsigned n, addr, type, b, sum, i;
    lineno++;
    if (line[0] != ':')
      continue;
    if (sscanf(line + 1, "%2x%4x%2x", &n, &addr, &type) != 3)
      goto bad;
    sum = n + (addr >> 8) + (addr & 0xFF) + type;
    for (i = 0; i <= n; i++) {
      if (sscanf(line + 9 + 2 * i, "%2x", &b) != 1)
        goto bad;
      sum += b;
      if (i < n && type == 0) {
        uint32_t a = (addr + i) & 0xFFFF;
        if (a < base || a - base >= size) {
          fprintf(stderr, "cpm5801: %s:%d: address %04X outside %04X-%04X\n",
                  path, lineno, a, base, base + size - 1);
          fclose(f);
          return -1;
        }
        dst[a - base] = (uint8_t)b;
      }
    }
    if (sum & 0xFF)
      goto bad;
    if (type == 1)
      break;
  }
  fclose(f);
  return 0;
bad:
  fprintf(stderr, "cpm5801: %s:%d: bad Intel HEX record\n", path, lineno);
  fclose(f);
  return -1;
}

static int has_suffix(const char *s, const char *suf)
{
  size_t n = strlen(s), m = strlen(suf);
  return n >= m && !strcmp(s + n - m, suf);
}

/* SYSGEN: write SYSGEN_BASE..SYSGEN_BASE+SYSGEN_TRACKS tracks of ME0 to
   the system tracks of a drive, sector after sector (no skew). */
static int sysgen(int n)
{
  int t, s;
  uint16_t a = SYSGEN_BASE;

  if (!drives[n].f) {
    fprintf(stderr, "cpm5801: --sysgen: no disk in drive %c:\n", 'A' + n);
    return -1;
  }
  dsk_drive = n;
  for (t = 0; t < SYSGEN_TRACKS; t++)
    for (s = 1; s <= drives[n].sectors; s++) {
      dsk_track = t;
      dsk_sector = s;
      dsk_dma = a;
      if (disk_rw(1) != DSK_OK) {
        fprintf(stderr, "cpm5801: --sysgen: write error\n");
        return -1;
      }
      a += drives[n].secsize;
    }
  return 0;
}

static void usage(void)
{
  fprintf(stderr,
    "usage: cpm5801 [options]\n"
    "  --rom FILE          boot ROM, mapped at F800H-FFFFH until ROM_OFF\n"
    "                      (binary, or Intel HEX if FILE ends in .hex)\n"
    "  --drive X=IMAGE     attach a disk image to drive X (A to P);\n"
    "                      a missing file is created, formatted\n"
    "  --ro X=IMAGE        the same, read-only\n"
    "  --hd X=IMAGE        attach an 8 MB hard disk image (512 tracks of\n"
    "                      128 sectors); a missing file is created.\n"
    "                      CP/M-5801 has its hard disk in C:\n"
    "  --load ADDR,FILE    write the binary FILE into ME0 at ADDR\n"
    "  --hex FILE          write the Intel HEX FILE into ME0 (aslink -i)\n"
    "  --pc ADDR           start at ADDR instead of the reset vector\n"
    "  --sysgen X          write D800H-FEFFH of ME0 to the 3 system tracks\n"
    "                      of drive X, then exit (after --hex/--load)\n"
    "  --max-steps N       stop after N instructions (tests)\n"
    "  --trace             print PC and registers before each instruction\n");
}

int main(int argc, char **argv)
{
  const char *rom_path = NULL;
  long start_pc = -1;
  unsigned long long max_steps = 0, steps = 0;
  int i, sysgen_drive = -1;

  for (i = 1; i < argc; i++) {
    const char *o = argv[i];
    const char *v = (i + 1 < argc) ? argv[i + 1] : NULL;

    if (!strcmp(o, "--rom") && v) {
      rom_path = v; i++;
    } else if ((!strcmp(o, "--drive") || !strcmp(o, "--ro") ||
                !strcmp(o, "--hd")) && v) {
      int n = (v[0] | 0x20) - 'a';
      if (n < 0 || n >= NDRIVES || v[1] != '=') {
        usage();
        return 2;
      }
      if (attach_drive(n, v + 2, !strcmp(o, "--ro"),
                       !strcmp(o, "--hd")) != 0)
        return 1;
      i++;
    } else if (!strcmp(o, "--load") && v) {
      char *comma;
      unsigned long addr = strtoul(v, &comma, 0);
      if (*comma != ',' || addr > 0xFFFF) {
        usage();
        return 2;
      }
      if (load_file(me0 + addr, 0x10000 - addr, comma + 1) != 0)
        return 1;
      i++;
    } else if (!strcmp(o, "--hex") && v) {
      if (load_hex(me0, 0, sizeof me0, v) != 0)
        return 1;
      i++;
    } else if (!strcmp(o, "--sysgen") && v) {
      sysgen_drive = (v[0] | 0x20) - 'a';
      if (sysgen_drive < 0 || sysgen_drive >= NDRIVES || v[1]) {
        usage();
        return 2;
      }
      i++;
    } else if (!strcmp(o, "--pc") && v) {
      start_pc = strtol(v, NULL, 0) & 0xFFFF; i++;
    } else if (!strcmp(o, "--max-steps") && v) {
      max_steps = strtoull(v, NULL, 0); i++;
    } else if (!strcmp(o, "--trace")) {
      trace = 1;
    } else {
      usage();
      return 2;
    }
  }

  if (sysgen_drive >= 0)
    return sysgen(sysgen_drive) == 0 ? 0 : 1;

  /* The model writes the PC-1500 start image through the hooks during its
     init: install the hooks after it, so that our RAM stays clean. */
  lh5801_model_init();
  lh5801_set_mem_hooks(mem_read, mem_write);

  if (rom_path) {
    memset(rom, 0xFF, sizeof rom);
    if (has_suffix(rom_path, ".hex") || has_suffix(rom_path, ".ihx")) {
      if (load_hex(rom, ROM_BASE, ROM_SIZE, rom_path) != 0)
        return 1;
    } else if (load_file(rom, sizeof rom, rom_path) != 0)
      return 1;
    rom_on = 1;
  }
  if (start_pc < 0)
    start_pc = (mem_read(0, 0xFFFE) << 8) | mem_read(0, 0xFFFF);
  lh5801_reset((uint16_t)start_pc);

  console_init();

  while (exit_request < 0) {
    int c;

    if (trace) {
      struct lh5801_regs r;
      lh5801_get_regs(&r);
      fprintf(stderr, "%04X A=%02X X=%04X Y=%04X U=%04X S=%04X T=%02X  %02X\n",
              r.pc, r.a, r.x, r.y, r.u, r.s, r.t, (unsigned)mem_read(0, r.pc));
    }
    c = lh5801_step();
    if (c <= 0) {
      struct lh5801_regs r;
      lh5801_get_regs(&r);
      console_restore();
      fprintf(stderr, "\ncpm5801: %s at PC=%04X\n",
              c == 0 ? "illegal opcode" : "model exception", r.pc);
      return 3;
    }
    steps++;
    if (max_steps && steps >= max_steps) {
      console_restore();
      fprintf(stderr, "\ncpm5801: stopped after %llu instructions\n", steps);
      return 4;
    }
  }
  console_restore();
  return exit_request;
}
