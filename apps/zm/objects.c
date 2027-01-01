/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   objects.c - the object table of a version 3 story. */

#include "zm.h"

/* An object: 4 bytes of attributes, parent, sibling, child, the address of
   its properties. The table starts with the 31 default properties. */
byte *object (byte n)
{
    return dyn + WORD (H_OBJECTS) + 62 - 9 + ((word) n << 3) + n;
}

byte test_attr (byte n, byte attr)
{
    return object (n)[attr >> 3] & (0x80 >> (attr & 7)) ? 1 : 0;
}

void set_attr (byte n, byte attr, byte on)
{
    byte *p = object (n) + (attr >> 3);
    byte mask = 0x80 >> (attr & 7);

    if (on)
        *p |= mask;
    else
        *p &= ~mask;
}

void remove_object (byte n)
{
    byte *o = object (n);
    byte *p;
    byte i;

    if (!o[PARENT])
        return;
    p = object (o[PARENT]);
    if (p[CHILD] == n)
        p[CHILD] = o[SIBLING];
    else {
        for (i = p[CHILD]; i; i = p[SIBLING]) {
            p = object (i);
            if (p[SIBLING] == n) {
                p[SIBLING] = o[SIBLING];
                break;
            }
        }
    }
    o[PARENT] = 0;
    o[SIBLING] = 0;
}

void insert_object (byte n, byte to)
{
    byte *o = object (n);
    byte *p = object (to);

    remove_object (n);
    o[PARENT] = to;
    o[SIBLING] = p[CHILD];
    p[CHILD] = n;
}

/* The first property of an object: its size byte, after the name. */
static byte *first_prop (byte n)
{
    byte *p = dyn + *(word *) (object (n) + 7);

    return p + 1 + ((word) *p << 1);
}

byte *find_prop (byte n, byte prop)
{
    byte *p = first_prop (n);
    byte size, number;

    for (;;) {                  /* the numbers go down */
        size = *p++;
        number = size & 31;
        if (number == prop)
            return p;
        if (number < prop)
            return 0;
        p += (size >> 5) + 1;
    }
}

word get_prop (byte n, byte prop)
{
    byte *p = find_prop (n, prop);

    if (!p)
        return *(word *) (dyn + WORD (H_OBJECTS) + (prop << 1) - 2);
    return prop_len (p) == 1 ? *p : *(word *) p;
}

word next_prop (byte n, byte prop)
{
    byte *p;

    if (!prop)
        p = first_prop (n);
    else {
        p = find_prop (n, prop);
        if (!p)
            fatal ("Property not found.");
        p += prop_len (p);
    }
    return *p & 31;
}

void put_prop (byte n, byte prop, word value)
{
    byte *p = find_prop (n, prop);

    if (!p)
        fatal ("Property not found.");
    if (prop_len (p) == 1)
        *p = value;
    else
        *(word *) p = value;
}
