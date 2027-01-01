/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   zm.h - the parts of ZM, the Z-machine interpreter. */

#ifndef ZM_H
#define ZM_H

typedef unsigned char byte;
typedef unsigned int word;

/* memory.c: the story in pages of 512 bytes. The pages below `fixed' are
   always in memory, one after the other, from `dyn' on. The others come
   from the disk into buffers when they are needed. Buffers start at a
   multiple of 512. */
extern byte *dyn;               /* the start of the story */
extern byte pagehi[256];        /* high byte of the buffer of a page, or 0 */
extern byte *pc;                /* the next byte of the program, in memory */
extern byte pcpage;             /* and its page */

/* The header of the story */
#define H_RELEASE  0x02
#define H_HIMEM    0x04
#define H_PC       0x06
#define H_DICT     0x08
#define H_OBJECTS  0x0A
#define H_GLOBALS  0x0C
#define H_STATIC   0x0E
#define H_SERIAL   0x12
#define H_ABBREV   0x18
#define H_LENGTH   0x1A
#define H_CHECKSUM 0x1C

/* A word of the story below `fixed'. The LH5801 and the Z-machine both
   have the high byte first. */
#define WORD(a) (*(word *) (dyn + (a)))

void fatal (const char *message);

byte load_story (char *name);
void reload (void);             /* the dynamic memory, for restart */
byte checksum_ok (void);
byte *page (byte n);            /* the buffer of page n */
byte getb (word a);
word getw (word a);
void setpc (byte n, word offset);
word pcoffset (void);
void jump (int offset);
byte save_game (word *stack, word *sp, word *frame);
byte restore_game (word *stack, word **sp, word **frame);

/* core.asm: what runs for each instruction */
byte fetch (void);              /* the next byte of the program */
word fetchw (void);
void nextpage (void);           /* in memory.c: pc is at the end of a page */
word getvar (byte n);
void setvar (byte n, word value);
extern word *sp;                /* the stack: the next free word */
extern word *locals;            /* local variable 1 */
extern byte *globals;           /* global variable 16 */

/* text.c: the output and the input */
void text_init (void);
void out (char c);
void outs (const char *s);
void flush (void);              /* print the word that waits */
void outnum (int n);
void print_page (byte n, word offset);
void print_pc (void);           /* the string at pc */
void tokenise (byte *text, byte *parse);
void read_line (byte *text, byte *parse);
void status_line (void);
void print_object (byte n);
extern byte screen_on, table_on;
extern byte *table;

/* objects.c */
byte *object (byte n);
#define PARENT 4
#define SIBLING 5
#define CHILD 6
byte test_attr (byte n, byte attr);
void set_attr (byte n, byte attr, byte on);
void remove_object (byte n);
void insert_object (byte n, byte to);
byte *find_prop (byte n, byte prop);    /* its data, or 0 */
#define prop_len(p) (((p)[-1] >> 5) + 1)
word get_prop (byte n, byte prop);
word next_prop (byte n, byte prop);
void put_prop (byte n, byte prop, word value);

#endif
