/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   file.c - files for C programs. All transfers are random reads and
   writes of one record, so a program can seek, read and write in any
   order. fopen() sets cpm_exit_hook, so exit() closes the files. */

#include <stdio.h>
#include <string.h>
#include "cpmfile.h"

static FILE files[FOPEN_MAX];

static void setrec (FILE *f)
{
    f->fcb.r[0] = f->rec;
    f->fcb.r[1] = f->rec >> 8;
    f->fcb.r[2] = 0;
    cpm_set_dma (f->buf);
}

/* Write the record in buf. */
static unsigned char clean (FILE *f)
{
    if (f->flags & F_DIRTY) {
        f->flags &= ~F_DIRTY;
        setrec (f);
        if (cpm_write_random (&f->fcb)) {
            f->flags |= F_ERR;
            return 0;
        }
        if (f->rec >= f->nrec)
            f->nrec = f->rec + 1;
    }
    return 1;
}

/* Put record rec in buf. Past the end, buf is all 1AH. */
static void load (FILE *f)
{
    if (f->flags & F_LOADED)
        return;
    f->flags |= F_LOADED;
    if (f->rec < f->nrec) {
        setrec (f);
        /* a hole in the file is not an error */
        if (!cpm_read_random (&f->fcb))
            return;
    }
    memset (f->buf, 0x1A, 128);
}

/* After byte 127: the next record. */
static void next (FILE *f)
{
    if (++f->pos & 0x80) {
        clean (f);
        f->pos = 0;
        f->rec++;
        f->flags &= ~F_LOADED;
    }
}

int fgetc (FILE *f)
{
    unsigned char c;

    if (f->flags & F_CON)
        return getchar ();
    for (;;) {
        if (f->rec >= f->nrec && !(f->flags & F_DIRTY)) {
            f->flags |= F_EOF;
            return EOF;
        }
        load (f);
        c = f->buf[f->pos];
        if (f->flags & F_TEXT) {
            if (c == 0x1A) {
                f->flags |= F_EOF;
                return EOF;
            }
            if (c == '\r') {
                next (f);
                continue;
            }
        }
        next (f);
        return c;
    }
}

static void put (FILE *f, unsigned char c)
{
    load (f);
    f->buf[f->pos] = c;
    f->flags |= F_DIRTY;
    next (f);
}

int fputc (int c, FILE *f)
{
    if (f->flags & F_CON)
        return putchar (c);
    if (!(f->flags & F_WRITE))
        return EOF;
    if (c == '\n' && f->flags & F_TEXT)
        put (f, '\r');
    put (f, c);
    return f->flags & F_ERR ? EOF : (unsigned char) c;
}

int fflush (FILE *f)
{
    return f->flags & F_CON || clean (f) ? 0 : EOF;
}

int fclose (FILE *f)
{
    unsigned char ok;

    if (!(f->flags & F_OPEN))
        return EOF;
    ok = clean (f);
    if (f->flags & F_WRITE && cpm_close_file (&f->fcb) == 0xFF)
        ok = 0;
    f->flags = 0;
    return ok ? 0 : EOF;
}

static void closeall (void)
{
    unsigned char i;

    for (i = 0; i < FOPEN_MAX; i++)
        fclose (&files[i]);
}

FILE *fopen (const char *name, const char *mode)
{
    FILE *f;
    unsigned char i, flags = F_OPEN | F_TEXT;
    char how = *mode;

    for (i = 0; files[i].flags; )
        if (++i == FOPEN_MAX)
            return 0;
    f = &files[i];
    while (*++mode) {
        if (*mode == 'b')
            flags &= ~F_TEXT;
        else if (*mode == '+')
            flags |= F_WRITE;
    }
    if (how != 'r')
        flags |= F_WRITE;
    if (!cpm_parse_filename (&f->fcb, name))
        return 0;
    f->pos = 0;
    f->rec = f->nrec = 0;
    if (how == 'w')
        cpm_delete_file (&f->fcb);
    if (how == 'w' || cpm_open_file (&f->fcb) == 0xFF) {
        if (how == 'r')
            return 0;
        if (cpm_make_file (&f->fcb) == 0xFF)
            return 0;
    } else {
        cpm_file_size (&f->fcb);
        f->nrec = f->fcb.r[0] | (unsigned int) f->fcb.r[1] << 8;
    }
    f->flags = flags;
    if (how == 'a')
        fseek (f, 0, SEEK_END);
    cpm_exit_hook = closeall;
    return f;
}

long ftell (FILE *f)
{
    return ((long) f->rec << 7) + f->pos;
}

int fseek (FILE *f, long offset, int whence)
{
    unsigned int rec;

    if (!clean (f))
        return -1;
    if (whence == SEEK_CUR)
        offset += ftell (f);
    else if (whence == SEEK_END) {
        /* a text file ends at the 1AH in its last record */
        offset += (long) f->nrec << 7;
        if (f->flags & F_TEXT && f->nrec) {
            f->rec = f->nrec - 1;
            f->flags &= ~F_LOADED;
            load (f);
            for (rec = 0; rec < 128 && f->buf[rec] != 0x1A; rec++)
                ;
            offset -= 128 - rec;
        }
    }
    if (offset < 0)
        return -1;
    rec = offset >> 7;
    if (rec != f->rec) {
        f->rec = rec;
        f->flags &= ~F_LOADED;
    }
    f->pos = offset & 127;
    f->flags &= ~F_EOF;
    return 0;
}

int feof (FILE *f)
{
    return f->flags & F_EOF;
}

int ferror (FILE *f)
{
    return f->flags & F_ERR;
}
