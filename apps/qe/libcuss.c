/* libcuss © 2019 David Given
 * This library is distributable under the terms of the 2-clause BSD license.
 * See COPYING for more information.
 */

#include <cpm.h>
#include <conio.h>
#include "libcuss.h"

void con_goto(uint16_t x, uint16_t y)
{
    scr_goto(x, y);
    screenx = x;
    screeny = y;
}

void con_clear(void)
{
    scr_clear();
    screenx = screeny = 0;
}

void con_putc(uint16_t c)
{
    if (screeny >= SCREENHEIGHT)
        return;

    if (c < 32)
    {
        scr_putc('^');
        if (++screenx == SCREENWIDTH)
        {
            screenx = 0;
            screeny++;
        }
        c += '@';
    }

    scr_putc(c);
    if (++screenx == SCREENWIDTH)
    {
        screenx = 0;
        screeny++;
    }
}

void con_puts(const char* s)
{
    while (*s)
        con_putc(*s++);
}

uint8_t con_getc(void)
{
    return cpm_bios_conin();
}

void con_newline(void)
{
    if (screeny >= SCREENHEIGHT)
        return;

    cpm_printstring0("\r\n");
    screenx = 0;
    screeny++;
}

void con_clear_to_eol(void)
{
    uint8_t i;

    if (screeny >= SCREENHEIGHT)
        return;

    i = SCREENWIDTH - screenx;
    if (screeny == SCREENHEIGHT - 1)
        i--;
    while (i--)
        cpm_bios_conout(' ');
    con_goto(screenx, screeny);
}

void con_revon(void)
{
    scr_reverse(1);
}

void con_revoff(void)
{
    scr_reverse(0);
}
