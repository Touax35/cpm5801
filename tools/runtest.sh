#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky
#
# runtest.sh EMU BUILD NAME: run the machine test test/NAME.asm, already
# assembled to BUILD/test/NAME.hex. See test/README.md.

t=$3
emu=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
b=$(cd "$2" && pwd)
d=$b/test
in=/dev/null
[ -f test/$t.in ] && in=$(pwd)/test/$t.in
rm -f $d/$t.img $d/$t-b.img $d/printer.txt $d/punch.txt

if [ -f test/$t.boot ]; then
  # A boot test: NAME.hex stands in for the CCP. SYSGEN it with the
  # BIOS onto A:, then start from the boot ROM.
  $emu --drive A=$d/$t.img --hex $d/$t.hex --hex $b/os/bios.hex \
    --sysgen A || { echo "FAIL  $t (sysgen)"; exit 1; }
  set -- --rom $b/os/boot.hex
else
  set -- --hex $d/$t.hex --pc 0x0100
  [ -f test/$t.bios ] && set -- --hex $b/os/bios.hex "$@"
fi

# The emulator runs in the test directory, so that printer.txt and
# punch.txt land there.
(cd $d && "$emu" --drive A=$t.img --drive B=$t-b.img "$@" \
   --max-steps 20000000) < $in > $d/$t.got
rc=$?

if [ $rc -eq 0 ] && cmp -s $d/$t.got test/$t.out; then
  if [ -f test/$t.lst-out ] && ! cmp -s $d/printer.txt test/$t.lst-out; then
    echo "FAIL  $t (printer output)"
    exit 1
  fi
  echo "PASS  $t"
else
  echo "FAIL  $t (exit $rc)"
  diff test/$t.out $d/$t.got | head -20
  exit 1
fi
