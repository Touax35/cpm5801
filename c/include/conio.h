/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   conio.h - keys without echo, and the screen. The screen uses only the
   codes that the two screens of the nano board and the ADM-3A terminal
   have: clear, home and cursor position. Reverse video is bit 7 of a
   character. A plain ADM-3A ignores it. */

#ifndef CONIO_H
#define CONIO_H

int getch (void);               /* waits for a key */
int kbhit (void);               /* not 0 if a key is ready */
int getk (void);                /* a key, or 0 if there is none */

#define SCR_WIDTH  80
#define SCR_HEIGHT 24

void scr_clear (void);
void scr_goto (unsigned char x, unsigned char y);       /* from 0, 0 */
void scr_putc (char c);         /* in reverse after scr_reverse(1) */
void scr_puts (const char *s);
void scr_reverse (unsigned char on);

#endif
