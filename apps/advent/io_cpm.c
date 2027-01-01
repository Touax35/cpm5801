/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   io_cpm.c - Colossal Cave Adventure for CP/M-5801: the text, the
   commands and the saved game. It takes the place of io.c and savegame.c
   of the PC-1500 game (sdcc-pc1500, device/examples/lh5801/banked/advent),
   whose other files are used as they are.

   The text is in ADVENT.DAT (apps/advent/mkdat.py), not in memory: a
   table with the place of each message (4 bytes, high byte first), then
   the messages, each with a 0 at the end. The saved game is ADVENT.SAV.

   "ADVENT n" starts the random numbers at n. The same number and the same
   commands give the same game. */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <conio.h>
#include <cpm.h>
#include "advent.h"

#define WIDTH 78
#define SAVE_MAGIC 0xAD35u

bool savable;

static FILE *dat;
static bool seeded;
static unsigned long seed;
static char out[WIDTH + 1];             /* the line being filled */
static unsigned char nout;
static unsigned char lines;             /* since the last command */

void hostInit (int argc, char **argv)
{
    if (argc > 1) {
        seed = atol (argv[1]);
        seeded = true;
    }
    dat = fopen ("ADVENT.DAT", "rb");
    if (!dat) {
        puts ("ADVENT.DAT is not on this disk");
        exit (1);
    }
}

/* The title. The time until the first key starts the random numbers. */
void startSeed (void)
{
    puts ("\nCOLOSSAL CAVE ADVENTURE\n");
    if (!seeded) {
        puts ("Press a key to start\n");
        while (!kbhit ())
            seed++;
        getch ();
        seed = seed * 18 + 5;
    }
    seedRan (seed & 0xFFFFFUL);
}

static void emit (unsigned char n)
{
    unsigned char i;

    if (++lines == SCR_HEIGHT - 1) {
        cpm_printstring0 ("[more]");
        getch ();
        cpm_printstring0 ("\r      \r");
        lines = 1;
    }
    for (i = 0; i < n; i++)
        putchar (out[i]);
    putchar ('\n');
}

void endpara (void)
{
    if (nout) {
        emit (nout);
        nout = 0;
    }
}

/* One character, with word wrap. */
void outc (char c)
{
    unsigned char i, j;

    if (c == '\n') {
        endpara ();
        return;
    }
    if (nout == WIDTH) {
        if (c == ' ') {
            endpara ();
            return;
        }
        for (i = WIDTH; i && out[i - 1] != ' '; i--)
            ;
        if (i == 0)
            endpara ();
        else {
            emit (i - 1);
            for (j = 0; i < WIDTH; )
                out[j++] = out[i++];
            nout = j;
        }
    }
    out[nout++] = c;
}

void outs (const char *s)
{
    while (*s)
        outc (*s++);
}

void outn (int n)
{
    static char b[8];

    sprintf (b, "%d", n);
    outs (b);
}

void sayc (unsigned int n)
{
    unsigned char b[4];
    int c;

    if (n == M_SAVED) {
        outs ("Your adventure is saved in ADVENT.SAV. Start ADVENT again to resume it.");
        return;
    }
    fseek (dat, (long) n * 4, SEEK_SET);
    if (fread (b, 1, 4, dat) != 4 || b[0] == 0xFF)
        return;
    fseek (dat, (long) b[1] << 16 | (unsigned int) (b[2] << 8 | b[3]), SEEK_SET);
    while ((c = fgetc (dat)) > 0)
        outc (c);
}

void sayb (unsigned int n)
{
    endpara ();
    sayc (n);
}

void say (unsigned int n)
{
    sayb (n);
    endpara ();
}

void rspeak (int msg)
{
    if (msg != 0)
        say (T_RMSG + msg);
}

void pspeak (int item, int state)
{
    say (T_ITEM + item * 7 + state + 1);
}

void finish (void)
{
    endpara ();
    exit (0);
}

/* Copy the next word of *p: all of it to r, the first 5 characters in
   upper case to w. */
static void word (char **p, char *w, char *r)
{
    unsigned char n = 0;
    char c;

    while (**p == ' ')
        (*p)++;
    while ((c = **p) != 0 && c != ' ') {
        if (r)
            r[n] = c;
        if (w && n < 5)
            w[n] = c >= 'a' && c <= 'z' ? c - 32 : c;
        n++;
        (*p)++;
    }
    if (r)
        r[n] = 0;
    if (w)
        w[n < 5 ? n : 5] = 0;
}

/* A command: two words. It asks again after an empty line if blklin is
   set. */
void getin (char *w1, char *r1, char *w2, char *r2)
{
    static char line[130];
    char *p;

    endpara ();
    do {
        cpm_printstring0 ("> ");
        lines = 0;
        if (!fgets (line, sizeof line, stdin))
            finish ();
        line[strlen (line) - 1] = 0;
        line[INLEN] = 0;
        for (p = line; *p == ' '; p++)
            ;
    } while (!*p && blklin);
    word (&p, w1, r1);
    if (w2 || r2)
        word (&p, w2, r2);
}

bool yes (int x, int y, int z)
{
    char reply[6];

    for (;;) {
        rspeak (x);
        getin (reply, NULL, NULL, NULL);
        if (strcmp (reply, "YES") == 0 || strcmp (reply, "Y") == 0) {
            rspeak (y);
            return true;
        }
        if (strcmp (reply, "NO") == 0 || strcmp (reply, "N") == 0) {
            rspeak (z);
            return false;
        }
        say (M_ANSWER);
    }
}

/* ADVENT.SAV: a magic number, the sum of the game, and the game. */
static unsigned int sum (void)
{
    const unsigned char *p = (const unsigned char *) &game;
    unsigned int n = sizeof game, s = SAVE_MAGIC;

    while (n--)
        s = (s << 1 | s >> 15) + *p++;
    return s;
}

void saveGame (void)
{
    FILE *f = fopen ("ADVENT.SAV", "wb");
    unsigned int head[2];

    head[0] = SAVE_MAGIC;
    head[1] = sum ();
    if (!f || fwrite (head, 1, sizeof head, f) != sizeof head
        || fwrite (&game, 1, sizeof game, f) != sizeof game || fclose (f))
        puts ("The game could not be saved.");
}

bool loadGame (void)
{
    FILE *f = fopen ("ADVENT.SAV", "rb");
    unsigned int head[2];
    bool ok;

    if (!f)
        return false;
    ok = fread (head, 1, sizeof head, f) == sizeof head && head[0] == SAVE_MAGIC
         && fread (&game, 1, sizeof game, f) == sizeof game && head[1] == sum ();
    fclose (f);
    if (!ok) {
        puts ("ADVENT.SAV is damaged.");
        exit (1);
    }
    return true;
}

bool haveSave (void)
{
    FILE *f = fopen ("ADVENT.SAV", "rb");

    if (!f)
        return false;
    fclose (f);
    return true;
}
