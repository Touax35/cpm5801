/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   memory.c - the memory of the story, and the files. */

#include <string.h>
#include <cpm.h>
#include "zm.h"

#define MAXBUF 64

byte *dyn;
byte pagehi[256];
byte *pc;
byte pcpage;

static byte fixed;              /* pages that are always in memory */
static FCB story;

static byte nbuf;               /* the buffers of the other pages */
static byte bufhi[MAXBUF];      /* high byte of the address */
static byte bufpage[MAXBUF];    /* the page it holds, 0: none */
static word bufage[MAXBUF];     /* when it was last used */
static word now;
static byte last;               /* the buffer used last */

/* Read record n of the story. Past the end, the buffer is not changed. */
static void record (word n, byte *to)
{
    cpm_set_dma (to);
    story.r[0] = n;
    story.r[1] = n >> 8;
    story.r[2] = 0;
    cpm_read_random (&story);
}

static void readpage (byte n, byte *to)
{
    word r = (word) n << 2;
    byte i;

    for (i = 0; i < 4; i++) {
        record (r, to);
        r++;
        to += 128;
    }
}

byte *page (byte n)
{
    byte h = pagehi[n];
    byte i, best;
    word age, oldest;

    if (n < fixed)
        return (byte *) ((word) h << 8);
    if (h) {
        if (bufpage[last] != n)
            for (last = 0; bufpage[last] != n; last++)
                ;
    } else {
        oldest = 0;
        best = 0;
        for (i = 0; i < nbuf; i++) {
            if (!bufpage[i]) {
                best = i;
                break;
            }
            if (bufpage[i] == pcpage)
                continue;       /* the program runs there */
            age = now - bufage[i];
            if (age >= oldest) {
                oldest = age;
                best = i;
            }
        }
        last = best;
        if (bufpage[last])
            pagehi[bufpage[last]] = 0;
        bufpage[last] = n;
        h = bufhi[last];
        pagehi[n] = h;
        readpage (n, (byte *) ((word) h << 8));
    }
    bufage[last] = ++now;
    return (byte *) ((word) h << 8);
}

byte getb (word a)
{
    return page (a >> 9)[a & 0x1FF];
}

word getw (word a)
{
    return (word) getb (a) << 8 | getb (a + 1);
}

void setpc (byte n, word offset)
{
    while (offset >= 512) {
        n++;
        offset -= 512;
    }
    if (n != pcpage || !pc) {
        pcpage = n;
        pc = page (n) + offset;
    } else
        pc = (byte *) (((word) pagehi[n] << 8) + offset);
}

void nextpage (void)
{
    byte n = pcpage + 1;

    pcpage = n;
    pc = page (n);
}

word pcoffset (void)
{
    return (word) pc & 0x1FF;
}

/* The offset counts from the instruction + 2. */
void jump (int offset)
{
    offset += (int) pcoffset () - 2;
    setpc (pcpage + (offset >> 9), offset & 0x1FF);
}

byte load_story (char *name)
{
    byte *end;
    byte n, i;
    word left;

    if (!cpm_parse_filename (&story, name))
        return 0;
    if (story.f[8] == ' ')
        memcpy (story.f + 8, "Z3 ", 3);
    if (cpm_open_file (&story) == 0xFF)
        return 0;
    dyn = (byte *) (((word) cpm_ram + 511) & 0xFE00);
    record (0, dyn);
    if (dyn[0] != 3)
        fatal ("This is not a version 3 story.");
    fixed = (WORD (H_HIMEM) + 511) >> 9;
    left = ((word) cpm_ramtop - (word) dyn) >> 9;  /* can be over 32 KB */
    if (left < fixed + 3)
        fatal ("The story is too big for the memory.");
    left -= fixed;
    nbuf = left > MAXBUF ? MAXBUF : left;
    end = dyn;
    for (n = 0; n < fixed; n++) {
        pagehi[n] = (word) end >> 8;
        readpage (n, end);
        end += 512;
    }
    for (i = 0; i < nbuf; i++) {
        bufhi[i] = (word) end >> 8;
        end += 512;
    }
    return 1;
}

void reload (void)
{
    static byte rec[128];
    word size = WORD (H_STATIC);
    word a;
    byte part;

    for (a = 0; a < size; a += 128) {
        record (a >> 7, rec);
        part = size - a < 128 ? size - a : 128;
        memcpy (dyn + a, rec, part);
    }
}

byte checksum_ok (void)
{
    static byte rec[128];
    word sum = 0;
    word records = WORD (H_LENGTH) >> 6;
    byte rest = (WORD (H_LENGTH) & 63) << 1;
    word n;
    byte i;

    for (n = 0; n <= records; n++) {
        record (n, rec);
        for (i = n ? 0 : 64; i < (n == records ? rest : 128); i++)
            sum += rec[i];
    }
    return sum == WORD (H_CHECKSUM);
}

/* A saved game: one record with the numbers below, the dynamic memory,
   the stack. */
static struct {
    byte magic[4];
    word release;
    byte serial[6];
    word size;
    word depth, frame;
    word offset;
    byte page;
    byte fill[107];
} head;
static FCB file;

static byte ask_file (void)
{
    static char line[20];
    byte i;

    outs ("File name (ENTER for STORY.SAV): ");
    flush ();
    line[0] = 16;
    cpm_readline (line);
    line[(byte) line[1] + 2] = 0;
    outs ("\n");
    if (line[1]) {
        if (!cpm_parse_filename (&file, line + 2))
            return 0;
        if (file.f[8] == ' ')
            memcpy (file.f + 8, "SAV", 3);
    } else {
        memset (&file, 0, sizeof file);
        file.dr = story.dr;
        memcpy (file.f, story.f, 8);
        memcpy (file.f + 8, "SAV", 3);
    }
    for (i = 0; i < 11; i++)
        if (file.f[i] == '?')
            return 0;
    return 1;
}

static byte transfer (byte function, byte *p, word size)
{
    word done;

    for (done = 0; done < size; done += 128) {
        cpm_set_dma (p + done);
        if (bdos (function, (word) &file))
            return 0;
    }
    return 1;
}

byte save_game (word *stack, word *top, word *frame)
{
    byte ok;

    if (!ask_file ())
        return 0;
    memcpy (head.magic, "ZM01", 4);
    head.release = WORD (H_RELEASE);
    memcpy (head.serial, dyn + H_SERIAL, 6);
    head.size = WORD (H_STATIC);
    head.depth = top - stack;
    head.frame = frame - stack;
    head.offset = pcoffset ();
    head.page = pcpage;
    cpm_delete_file (&file);
    file.ex = file.cr = 0;
    if (cpm_make_file (&file) == 0xFF)
        return 0;
    ok = transfer (21, (byte *) &head, 128)
         && transfer (21, dyn, head.size)
         && transfer (21, (byte *) stack, head.depth << 1);
    if (cpm_close_file (&file) == 0xFF)
        ok = 0;
    if (!ok)
        cpm_delete_file (&file);
    return ok;
}

byte restore_game (word *stack, word **top, word **frame)
{
    if (!ask_file ())
        return 0;
    file.ex = file.s2 = file.cr = 0;
    if (cpm_open_file (&file) == 0xFF
        || !transfer (20, (byte *) &head, 128))
        return 0;
    if (memcmp (head.magic, "ZM01", 4)
        || head.release != WORD (H_RELEASE)
        || memcmp (head.serial, dyn + H_SERIAL, 6)
        || head.size != WORD (H_STATIC)) {
        outs ("This is not a saved game of this story.\n");
        return 0;
    }
    /* The last record also covers bytes after the dynamic memory. They
       are static, so they hold the same. */
    if (!transfer (20, dyn, head.size)
        || !transfer (20, (byte *) stack, head.depth << 1))
        fatal ("The saved game is damaged.");
    *top = stack + head.depth;
    *frame = stack + head.frame;
    setpc (head.page, head.offset);
    return 1;
}
