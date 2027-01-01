/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   text.c - the text of the story, the screen and the input line.

   The text scrolls at the bottom of the screen. The status line is drawn
   again on the top row before each input, because the screen scrolls as a
   whole. */

#include <string.h>
#include <cpm.h>
#include <conio.h>
#include "zm.h"

#define WIDTH (SCR_WIDTH - 1)   /* never print in the last column */

byte screen_on, table_on;
byte *table;

static char wordbuf[WIDTH + 1];
static byte wordlen;
static byte column;
static byte rows;               /* printed since the last input */

void text_init (void)
{
    screen_on = 1;
    table_on = 0;
    wordlen = column = rows = 0;
    scr_clear ();
    scr_goto (0, SCR_HEIGHT - 1);
}

static void newline (void)
{
    scr_puts ("\r\n");
    column = 0;
    if (++rows >= SCR_HEIGHT - 2) {
        scr_puts ("[more]");
        getch ();
        scr_puts ("\r      \r");
        rows = 0;
    }
}

void flush (void)
{
    byte i;

    if (column + wordlen > WIDTH)
        newline ();
    for (i = 0; i < wordlen; i++)
        scr_putc (wordbuf[i]);
    column += wordlen;
    wordlen = 0;
}

void out (char c)
{
    if (table_on) {             /* to the memory: a count, then the text */
        word n = *(word *) table;
        table[n + 2] = c;
        *(word *) table = n + 1;
        return;
    }
    if (!screen_on)
        return;
    if (c == '\n' || c == '\r') {
        flush ();
        newline ();
    } else if (c == ' ') {
        flush ();
        if (column < WIDTH) {
            scr_putc (' ');
            column++;
        }
    } else if (c >= ' ') {
        if (wordlen == WIDTH)
            flush ();
        wordbuf[wordlen++] = c;
    }
}

void outs (const char *s)
{
    while (*s)
        out (*s++);
}

static char *number (int n)
{
    static char digits[8];
    char *p = digits + 7;
    word u = n < 0 ? -n : n;

    *p = 0;
    do {
        *--p = '0' + u % 10;
        u /= 10;
    } while (u);
    if (n < 0)
        *--p = '-';
    return p;
}

void outnum (int n)
{
    outs (number (n));
}

/* ------------------------------------------------- the strings of a story */

static const char alphabet[3][27] = {
    "abcdefghijklmnopqrstuvwxyz",
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
    " \n0123456789.,!?_#'\"/\\-:()"
};

static byte *zp;                /* the next word of the string */
static byte zpage;
static byte shift;              /* the alphabet of the next character */
static byte state;              /* 1-3: an abbreviation, 4: ZSCII high, 5: low */
static byte zscii;

static void zwords (void);

static void abbreviation (byte n) __reentrant
{
    byte p = zpage;
    word offset = (word) zp & 0x1FF;
    word a = WORD (WORD (H_ABBREV) + ((word) n << 1));

    zpage = a >> 8;
    zp = page (zpage) + ((a & 0xFF) << 1);
    zwords ();
    zpage = p;                  /* its page can have moved */
    zp = page (zpage) + offset;
    shift = 0;
    state = 0;
}

static void zchar (byte c) __reentrant
{
    if (state) {
        if (state < 4) {
            byte n = ((state - 1) << 5) + c;
            state = 0;
            abbreviation (n);
        } else if (state == 4) {
            zscii = c << 5;
            state = 5;
        } else {
            state = 0;
            out (zscii | c);
        }
    } else if (c >= 6) {
        if (shift == 2 && c == 6)
            state = 4;
        else
            out (alphabet[shift][c - 6]);
        shift = 0;
    } else if (c >= 4)
        shift = c - 3;
    else if (c)
        state = c;
    else
        out (' ');
}

static void zwords (void) __reentrant
{
    byte h, l;

    shift = state = 0;
    do {
        h = *zp++;              /* a string in the code can start at an */
        if (!((word) zp & 0x1FF))       /* odd address, so look twice */
            zp = page (++zpage);
        l = *zp++;
        if (!((word) zp & 0x1FF))
            zp = page (++zpage);
        zchar ((h >> 2) & 31);
        zchar ((h & 3) << 3 | l >> 5);
        zchar (l & 31);
    } while (!(h & 0x80));
}

void print_page (byte n, word offset)
{
    zpage = n;
    zp = page (n) + offset;
    zwords ();
}

void print_pc (void)
{
    print_page (pcpage, pcoffset ());
    setpc (zpage, (word) zp & 0x1FF);
}

void print_object (byte n)
{
    word a = *(word *) (object (n) + 7) + 1;

    if (n)
        print_page (a >> 9, a & 0x1FF);
}

/* -------------------------------------------------------------- the input */

/* A word of the input as the dictionary has it: 6 characters, 4 bytes. */
static void encode (byte *from, byte length, word *to)
{
    static byte z[10];
    byte n = 0;
    byte c, i;

    memset (z, 5, sizeof z);
    while (length-- && n < 6) {
        c = *from++;
        if (c >= 'a' && c <= 'z') {
            z[n++] = c - 'a' + 6;
            continue;
        }
        z[n++] = 5;
        for (i = 2; i < 26; i++)
            if (alphabet[2][i] == c)
                break;
        if (i < 26)
            z[n++] = i + 6;
        else {
            z[n++] = 6;
            z[n++] = c >> 5;
            z[n++] = c & 31;
        }
    }
    to[0] = (word) z[0] << 10 | (word) z[1] << 5 | z[2];
    to[1] = (word) z[3] << 10 | (word) z[4] << 5 | z[5] | 0x8000;
}

static word lookup (byte *from, byte length)
{
    static word key[2];
    word a = WORD (H_DICT);
    byte size;
    word low, high, middle;
    word *entry;

    encode (from, length, key);
    a += dyn[a] + 1;            /* after the separators */
    size = dyn[a];
    low = 0;
    high = WORD (a + 1);
    a += 3;
    while (low < high) {
        middle = (low + high) >> 1;
        entry = (word *) (dyn + a + middle * size);
        if (entry[0] == key[0] && entry[1] == key[1])
            return (byte *) entry - dyn;
        if (entry[0] < key[0] || (entry[0] == key[0] && entry[1] < key[1]))
            low = middle + 1;
        else
            high = middle;
    }
    return 0;
}

static byte separator (byte c)
{
    byte *p = dyn + WORD (H_DICT);
    byte n;

    for (n = *p; n; n--)
        if (*++p == c)
            return 1;
    return 0;
}

void tokenise (byte *text, byte *parse)
{
    byte start, i = 1;
    byte count = 0;
    byte *to = parse + 2;

    while (count < parse[0]) {
        while (text[i] == ' ')
            i++;
        if (!text[i])
            break;
        start = i;
        if (separator (text[i]))
            i++;
        else
            while (text[i] && text[i] != ' ' && !separator (text[i]))
                i++;
        *(word *) to = lookup (text + start, i - start);
        to[2] = i - start;
        to[3] = start;
        to += 4;
        count++;
    }
    parse[1] = count;
}

void read_line (byte *text, byte *parse)
{
    static byte line[WIDTH + 3];
    byte i, c;

    flush ();
    status_line ();
    line[0] = text[0] > WIDTH - column ? WIDTH - column : text[0];
    line[0]--;
    cpm_readline (line);
    scr_puts ("\r\n");
    column = rows = 0;
    for (i = 0; i < line[1]; i++) {
        c = line[i + 2];
        text[i + 1] = c >= 'A' && c <= 'Z' ? c + 32 : c;
    }
    text[i + 1] = 0;
    tokenise (text, parse);
}

static byte titlecol;

static void title (const char *s)
{
    while (*s && titlecol < SCR_WIDTH) {
        scr_putc (*s++);
        titlecol++;
    }
}

/* The room at the left, the score and the moves, or the time, at the
   right. The name of the room goes through a buffer in the memory. */
void status_line (void)
{
    static byte name[64];
    byte *old = table;
    byte old_on = table_on;
    word score = *(word *) (globals + 2);
    word moves = *(word *) (globals + 4);

    table = name;
    table_on = 1;
    *(word *) name = 0;
    print_object (*(word *) globals);
    name[2 + name[1]] = 0;
    table = old;
    table_on = old_on;

    scr_goto (0, 0);
    scr_reverse (1);
    titlecol = 0;
    title (" ");
    title ((char *) name + 2);
    while (titlecol < 50)
        title (" ");
    if (dyn[1] & 2) {
        title ("Time: ");
        title (number (score % 12 ? score % 12 : 12));
        title (moves < 10 ? ":0" : ":");
        title (number (moves));
        title (score < 12 ? " am" : " pm");
    } else {
        title ("Score: ");
        title (number (score));
        title ("  Moves: ");
        title (number (moves));
    }
    while (titlecol < SCR_WIDTH)
        title (" ");
    scr_reverse (0);
    scr_goto (column, SCR_HEIGHT - 1);
}
