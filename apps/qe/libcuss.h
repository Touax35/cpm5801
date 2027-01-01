/* libcuss © 2019 David Given
 * This library is distributable under the terms of the 2-clause BSD license.
 * See COPYING for more information.
 *
 * The part of libcuss that qe uses, for CP/M-5801: the codes that both
 * screens of the nano board have. They have no code to clear the rest of a
 * line, and bit 7 of a character is reverse video.
 */

#ifndef LIBCUSS_H
#define LIBCUSS_H

#include <stdint.h>

#define SCREENWIDTH 80
#define SCREENHEIGHT 24

extern uint16_t screenx;
extern uint16_t screeny;

extern void con_goto(uint16_t x, uint16_t y);
extern void con_clear(void);
extern void con_putc(uint16_t c);
extern void con_puts(const char* s);
extern uint8_t con_getc(void);
extern void con_newline(void);
extern void con_clear_to_eol(void);
extern void con_revon(void);
extern void con_revoff(void);

#define LIBCUSS_KEY_LEFT "\010"
#define LIBCUSS_KEY_DOWN "\012"
#define LIBCUSS_KEY_UP "\013"
#define LIBCUSS_KEY_RIGHT "\014"

#endif
