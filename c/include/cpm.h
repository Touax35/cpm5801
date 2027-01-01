/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   cpm.h - the BDOS, the BIOS and page zero of CP/M-5801 for C programs.
   The cpm_ names are those of the cpm.h of the Amsterdam Compiler Kit, so
   its programs need few changes. */

#ifndef CPM_H
#define CPM_H

/* A = the result. bdosx() gives the 16-bit result in X. */
unsigned char bdos (unsigned char function, unsigned int arg);
unsigned int bdosx (unsigned char function, unsigned int arg);
/* entry 1 is the warm boot, 2 CONST, 3 CONIN, 4 CONOUT */
unsigned char bios (unsigned char entry, unsigned int arg);

typedef struct {
    unsigned char dr;           /* 0: current drive, 1: A: */
    unsigned char f[11];        /* name and type */
    unsigned char ex, s1, s2, rc;
    unsigned char al[16];
    unsigned char cr;
    unsigned char r[3];         /* random record, low byte first */
} FCB;

typedef struct {                /* for cpm_rename_file() */
    FCB src;
} RCB;

#define cpm_fcb         (*(FCB *) 0x005C)
#define cpm_default_dma ((unsigned char *) 0x0080)

/* The memory from the end of the program to the stack. malloc() uses it
   too, so a program uses one or the other. */
extern unsigned char *cpm_ram, *cpm_ramtop;

#define cpm_conout(c)           bdos (2, (unsigned char) (c))
#define cpm_readline(b)         bdos (10, (unsigned int) (b))
#define cpm_open_file(f)        bdos (15, (unsigned int) (f))
#define cpm_close_file(f)       bdos (16, (unsigned int) (f))
#define cpm_delete_file(f)      bdos (19, (unsigned int) (f))
#define cpm_read_sequential(f)  bdos (20, (unsigned int) (f))
#define cpm_write_sequential(f) bdos (21, (unsigned int) (f))
#define cpm_make_file(f)        bdos (22, (unsigned int) (f))
#define cpm_rename_file(f)      bdos (23, (unsigned int) (f))
#define cpm_set_dma(p)          bdos (26, (unsigned int) (p))
#define cpm_read_random(f)      bdos (33, (unsigned int) (f))
#define cpm_write_random(f)     bdos (34, (unsigned int) (f))
#define cpm_file_size(f)        bdos (35, (unsigned int) (f))

#define cpm_bios_const()        bios (2, 0)
#define cpm_bios_conin()        bios (3, 0)
#define cpm_bios_conout(c)      bios (4, (unsigned char) (c))

void cpm_exit (void);                   /* a warm boot, files not closed */
void cpm_printstring0 (const char *s);  /* no translation */
/* "B:NAME.TXT" to an FCB. Returns 0 if the name is not valid. */
unsigned char cpm_parse_filename (FCB *fcb, const char *name);

#define cpm_overwrite_ccp()             /* the stack is there already */

extern void (*cpm_exit_hook) (void);

#endif
