/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   zm.c - ZM, an interpreter of the Z-machine, version 3, for CP/M-5801.

   ZM plays the stories of the Infocom games, such as Zork I. It follows
   "The Z-Machine Standards Document", version 1.1.

   usage: ZM STORY [N]  (the file STORY.Z3, N starts the random numbers)

   core.asm has the parts that run for each instruction. */

#include <stdlib.h>
#include <cpm.h>
#include <conio.h>
#include "zm.h"

#define STACKSIZE 1000          /* words */

static word stack[STACKSIZE + 64]; /* a saved game is read in records */

/* A call puts 4 words on the stack, then the local variables:
   the page of the return address, and the variable for the result
   the offset in the page
   the locals of the caller, as an index in stack
   the number of arguments (not used in version 3) */

static word arg[8];
static byte args;
static byte opcode;

static word seed = 1;

void fatal (const char *message)
{
    flush ();
    cpm_printstring0 ("\r\n");
    cpm_printstring0 (message);
    cpm_printstring0 ("\r\n");
    exit (1);
}

static void start (void)
{
    sp = stack;
    locals = stack;
    globals = dyn + WORD (H_GLOBALS);
    dyn[1] &= 0x0F;             /* a status line, no split screen */
    setpc (WORD (H_PC) >> 9, WORD (H_PC) & 0x1FF);
}

static void store (word value)
{
    setvar (fetch (), value);
}

static void leave (word value)
{
    byte p, to;

    if (locals == stack)
        fatal ("Return without a call.");
    sp = locals - 4;
    to = sp[0] & 0xFF;
    p = sp[0] >> 8;
    locals = stack + sp[2];
    setpc (p, sp[1]);
    setvar (to, value);
}

static void branch (byte condition)
{
    byte b = fetch ();
    int offset = b & 0x3F;

    if (!(b & 0x40)) {
        offset = (word) offset << 8 | fetch ();
        if (offset & 0x2000)
            offset |= 0xC000;
    }
    if (!(b & 0x80) == !condition) {
        if (offset == 0 || offset == 1)
            leave (offset);
        else
            jump (offset);
    }
}

static void call (void)
{
    byte to, n, i;

    if (!arg[0]) {
        store (0);
        return;
    }
    if (sp > stack + STACKSIZE - 20)
        fatal ("The stack is full.");
    to = fetch ();
    sp[0] = (word) pcpage << 8 | to;
    sp[1] = pcoffset ();
    sp[2] = locals - stack;
    sp += 4;
    locals = sp;
    setpc (arg[0] >> 8, (arg[0] & 0xFF) << 1);
    n = fetch ();
    for (i = 1; i <= n; i++) {
        *sp = fetchw ();
        if (i < args)
            *sp = arg[i];
        sp++;
    }
}

static word random_number (int range)
{
    if (range <= 0) {
        seed = range ? -range : 1;
        return 0;
    }
    seed = seed * 25173 + 13849;
    return ((seed >> 8 | seed << 8) & 0x7FFF) % range + 1;
}

static void two (void)
{
    word a = arg[0], b = arg[1];
    byte i;

    switch (opcode & 31) {
    case 1:
        for (i = 1; i < args; i++)
            if (a == arg[i]) {
                branch (1);
                return;
            }
        branch (0);
        break;
    case 2: branch ((int) a < (int) b); break;
    case 3: branch ((int) a > (int) b); break;
    case 4:
        a = getvar (arg[0]) - 1;
        setvar (arg[0], a);
        branch ((int) a < (int) b);
        break;
    case 5:
        a = getvar (arg[0]) + 1;
        setvar (arg[0], a);
        branch ((int) a > (int) b);
        break;
    case 6: branch (a && object (a)[PARENT] == b); break;
    case 7: branch ((a & b) == b); break;
    case 8: store (a | b); break;
    case 9: store (a & b); break;
    case 10: branch (test_attr (a, b)); break;
    case 11: set_attr (a, b, 1); break;
    case 12: set_attr (a, b, 0); break;
    case 13:                    /* variable 0: the top of the stack */
        if (!a)
            sp--;
        setvar (a, b);
        break;
    case 14: insert_object (a, b); break;
    case 15: store (getw (a + (b << 1))); break;
    case 16: store (getb (a + b)); break;
    case 17: store (get_prop (a, b)); break;
    case 18: {
        byte *p = find_prop (a, b);
        store (p ? p - dyn : 0);
        break;
    }
    case 19: store (next_prop (a, b)); break;
    case 20: store (a + b); break;
    case 21: store (a - b); break;
    case 22: store (a * b); break;
    case 23:
    case 24:
        if (!b)
            fatal ("Division by zero.");
        store ((opcode & 31) == 23 ? (int) a / (int) b : (int) a % (int) b);
        break;
    default:
        fatal ("Unknown instruction.");
    }
}

static void one (void)
{
    word a = arg[0];
    byte i;

    switch (opcode & 15) {
    case 0: branch (!a); break;
    case 1:
    case 2:
        i = a ? object (a)[(opcode & 15) == 1 ? SIBLING : CHILD] : 0;
        store (i);
        branch (i);
        break;
    case 3: store (a ? object (a)[PARENT] : 0); break;
    case 4: store (a ? prop_len (dyn + a) : 0); break;
    case 5: setvar (a, getvar (a) + 1); break;
    case 6: setvar (a, getvar (a) - 1); break;
    case 7: print_page (a >> 9, a & 0x1FF); break;
    case 9: remove_object (a); break;
    case 10: print_object (a); break;
    case 11: leave (a); break;
    case 12: jump (a); break;
    case 13: print_page (a >> 8, (a & 0xFF) << 1); break;
    case 14: store (a ? getvar (a) : sp[-1]); break;
    case 15: store (~a); break;
    default:
        fatal ("Unknown instruction.");
    }
}

static void zero (void)
{
    switch (opcode & 15) {
    case 0: leave (1); break;
    case 1: leave (0); break;
    case 2: print_pc (); break;
    case 3:
        print_pc ();
        out ('\n');
        leave (1);
        break;
    case 4: break;
    case 5: branch (save_game (stack, sp, locals)); break;
    case 6: branch (restore_game (stack, &sp, &locals)); break;
    case 7:
        reload ();
        text_init ();
        start ();
        break;
    case 8: leave (*--sp); break;
    case 9: sp--; break;
    case 10:
        flush ();
        scr_puts ("\r\n");
        exit (0);
    case 11: out ('\n'); break;
    case 12: status_line (); break;
    case 13: branch (checksum_ok ()); break;
    default:
        fatal ("Unknown instruction.");
    }
}

static void var (void)
{
    word a = arg[0], b = arg[1];

    switch (opcode & 31) {
    case 0: call (); break;
    case 1: *(word *) (dyn + a + (b << 1)) = arg[2]; break;
    case 2: dyn[a + b] = arg[2]; break;
    case 3: put_prop (a, b, arg[2]); break;
    case 4:
        read_line (dyn + a, dyn + b);
        break;
    case 5: out (a); break;
    case 6: outnum (a); break;
    case 7: store (random_number (a)); break;
    case 8: *sp++ = a; break;
    case 9:
        b = *--sp;
        if (!a)
            sp--;
        setvar (a, b);
        break;
    case 10:                    /* the windows: there is only one */
    case 11:
    case 20:                    /* the input stream */
    case 21:                    /* the sounds */
        break;
    case 19:
        if ((int) a == 1)
            screen_on = 1;
        else if ((int) a == -1)
            screen_on = 0;
        else if ((int) a == 3) {
            table = dyn + b;
            *(word *) table = 0;
            table_on = 1;
        } else if ((int) a == -3)
            table_on = 0;
        break;
    default:
        fatal ("Unknown instruction.");
    }
}

static void run (void)
{
    for (;;) {
        opcode = fetch ();
        args = 0;
        if (opcode < 0x80) {
            arg[0] = opcode & 0x40 ? getvar (fetch ()) : fetch ();
            arg[1] = opcode & 0x20 ? getvar (fetch ()) : fetch ();
            args = 2;
            two ();
        } else if (opcode < 0xB0) {
            byte t = opcode & 0x30;
            arg[0] = t == 0 ? fetchw () : t == 0x10 ? fetch ()
                     : getvar (fetch ());
            args = 1;
            one ();
        } else if (opcode < 0xC0)
            zero ();
        else {
            byte types = fetch ();
            while (args < 4 && types < 0xC0) {
                byte t = types & 0xC0;
                arg[args++] = t == 0 ? fetchw () : t == 0x40 ? fetch ()
                              : getvar (fetch ());
                types = types << 2 | 3;
            }
            if (opcode < 0xE0)
                two ();
            else
                var ();
        }
    }
}

int main (int argc, char **argv)
{
    if (argc != 2 && argc != 3) {
        cpm_printstring0 ("Usage: ZM STORY   (the file STORY.Z3)\r\n");
        return 1;
    }
    cpm_printstring0 ("Loading the story...\r\n");
    if (!load_story (argv[1])) {
        cpm_printstring0 ("No such story.\r\n");
        return 1;
    }
    if (argc == 3)
        seed = atoi (argv[2]);
    else {
        cpm_printstring0 ("Press a key to start.\r\n");
        while (!kbhit ())
            seed++;
        getch ();
    }
    text_init ();
    start ();
    run ();
    return 0;
}
