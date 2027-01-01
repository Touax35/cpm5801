/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   clib.c - the test of the C library (c/lib): arguments, printf, files. */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <cpm.h>

static char s[80];
static int zero;
static int seven = 7;

static void check (const char *what, int ok)
{
    printf ("%s: %s\n", what, ok ? "ok" : "FAILED");
}

int main (int argc, char **argv)
{
    FILE *f, *g;
    int i, bad;
    long n;
    char *p, *q;

    printf ("argc %d", argc);
    for (i = 1; i < argc; i++)
        printf (" [%s]", argv[i]);
    printf ("\n%d %u %lx %c %-4s| %04x\n", -5, 50000u, 0x12345678L, 'x', "ab", 0x2f);
    check ("data", zero == 0 && seven == 7);

    p = malloc (20000);
    q = malloc (1000);
    check ("malloc", p && q && q >= p + 20000);
    free (p);
    check ("malloc too large", malloc (60000u) == 0);
    check ("free", malloc (20000) == p);

    check ("missing file", fopen ("NONE.TXT", "r") == 0);
    check ("bad name", fopen ("A*B.TXT", "w") == 0);

    f = fopen ("b:test.txt", "w");
    for (i = 0; i < 100; i++)
        fprintf (f, "line %d\n", i);
    check ("close", fclose (f) == 0);
    f = fopen ("b:test.txt", "a");
    fputs ("the end\n", f);
    fclose (f);
    f = fopen ("B:TEST.TXT", "r");
    for (bad = i = 0; fgets (s, sizeof s, f) && s[0] == 'l'; i++)
        bad |= atoi (s + 5) != i;
    check ("text", !bad && i == 100 && strcmp (s, "the end\n") == 0);
    check ("end of file", fgets (s, sizeof s, f) == 0 && feof (f));
    fclose (f);

    /* more than one extent, two files at once */
    f = fopen ("B:TEST.BIN", "wb");
    g = fopen ("B:COPY.BIN", "wb");
    for (i = 0; i < 20000; i++) {
        fputc (i ^ i >> 8, f);
        if ((i & 7) == 0)
            fputc (i >> 3, g);
    }
    fclose (f);
    fclose (g);
    f = fopen ("B:TEST.BIN", "r+b");
    fseek (f, 0, SEEK_END);
    n = ftell (f);
    check ("size", n == 20096);
    for (bad = 0, i = 19999; i >= 0; i -= 777) {
        fseek (f, i, SEEK_SET);
        bad |= fgetc (f) != ((i ^ i >> 8) & 255);
    }
    check ("seek", !bad);
    fseek (f, 300, SEEK_SET);
    fwrite ("HELLO", 1, 5, f);
    fseek (f, 298, SEEK_SET);
    check ("update", fread (s, 1, 9, f) == 9 && memcmp (s + 2, "HELLO", 5) == 0
           && (unsigned char) s[1] == ((299 ^ 1) & 255) && (unsigned char) s[7] == ((305 ^ 1) & 255));
    fclose (f);

    check ("rename", rename ("B:COPY.BIN", "NEW.BIN") == 0 && fopen ("B:COPY.BIN", "r") == 0);
    check ("remove", remove ("B:NEW.BIN") == 0 && remove ("B:NEW.BIN") != 0);

    printf ("name? ");
    fgets (s, sizeof s, stdin);
    printf ("hello, %s", s);

    f = fopen ("B:OPEN.TXT", "w");      /* exit() closes it */
    fputs ("closed by exit\n", f);
    exit (0);
    return 0;
}
