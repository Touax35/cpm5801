/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   stdio.h - the stdio.h of SDCC, and files for CP/M-5801.

   A text file ends at the first 1AH, and its CR LF is read as '\n'. With
   "b" in the mode, the bytes stay as they are, and the length is a
   multiple of 128 bytes, because CP/M keeps no other length. */

#ifndef CPM_STDIO_H
#define CPM_STDIO_H

#include_next <stdio.h>

#define SEEK_SET 0
#define SEEK_CUR 1
#define SEEK_END 2
#define BUFSIZ 128
#define FOPEN_MAX 4

typedef struct cpm_file FILE;
extern FILE cpm_con;            /* the console */
#define stdin  (&cpm_con)
#define stdout (&cpm_con)
#define stderr (&cpm_con)

FILE *fopen (const char *name, const char *mode);
int fclose (FILE *f);
int fflush (FILE *f);
int fgetc (FILE *f);
int fputc (int c, FILE *f);
#define getc(f) fgetc (f)
#define putc(c, f) fputc (c, f)
char *fgets (char *s, int n, FILE *f);
int fputs (const char *s, FILE *f);
unsigned int fread (void *p, unsigned int size, unsigned int n, FILE *f);
unsigned int fwrite (const void *p, unsigned int size, unsigned int n, FILE *f);
int fseek (FILE *f, long offset, int whence);
long ftell (FILE *f);
int feof (FILE *f);
int ferror (FILE *f);
int fprintf (FILE *f, const char *format, ...);
int remove (const char *name);
int rename (const char *from, const char *to);

#endif
