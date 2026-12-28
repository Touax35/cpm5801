#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
#
# runtest.sh EMU BUILD NAME: run the machine test test/NAME.asm, already
# assembled to BUILD/test/NAME.hex. See test/README.md.

t=$3
emu=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
b=$(cd "$2" && pwd)
d=$b/test
in=/dev/null
[ -f test/$t.in ] && in=$(pwd)/test/$t.in
rm -f $d/$t.img $d/$t-b.img $d/$t-c.img $d/printer.txt $d/punch.txt

# Optional hooks, run in the test directory with the test name as $1:
# NAME.pre before the run (e.g. to put files on B: with cpmtools), and
# NAME.post after it (e.g. to check B:). Both need cpmtools, and so do
# the NAME.sys tests.
src=$(pwd)/test
if [ -f test/$t.pre ] || [ -f test/$t.post ] || [ -f test/$t.sys ]; then
  if ! command -v cpmcp >/dev/null; then
    echo "SKIP  $t (needs cpmtools)"
    exit 0
  fi
  cp os/diskdefs $d/diskdefs
fi
if [ -f test/$t.boot ]; then
  # A boot test: NAME.hex stands in for the CCP. SYSGEN it with the
  # BIOS onto A:, then start from the boot ROM.
  $emu --drive A=$d/$t.img --hex $d/$t.hex --hex $b/os/bios.hex \
    --sysgen A || { echo "FAIL  $t (sysgen)"; exit 1; }
  set -- --rom $b/os/boot.hex
elif [ -f test/$t.sys ]; then
  # A system test: SYSGEN the CCP, the BDOS and the BIOS onto A:, put
  # NAME.hex there as NAME.COM, and start from the boot ROM. NAME.in
  # holds the commands.
  $emu --drive A=$d/$t.img --hex $b/os/ccp.hex --hex $b/os/bdos.hex \
    --hex $b/os/bios.hex --sysgen A || { echo "FAIL  $t (sysgen)"; exit 1; }
  if [ -f $d/$t.hex ]; then
    python3 tools/hex2com.py $d/$t.hex $d/$t.com &&
      (cd $d && cpmcp -f cpm5801 $t.img $t.com 0:$t.com) ||
      { echo "FAIL  $t (copy $t.com)"; exit 1; }
  fi
  # and the utilities that NAME.sys names
  for u in $(cat test/$t.sys); do
    (cd $d && cpmcp -f cpm5801 $t.img $b/utils/$u.com 0:$u.com) ||
      { echo "FAIL  $t (copy $u.com)"; exit 1; }
  done
  set -- --rom $b/os/boot.hex
elif [ -f test/$t.bdos ]; then
  # A BDOS test: load the BIOS, the BDOS and the CCP stub, and start
  # with the BIOS cold boot. It sets up page zero and goes through the
  # stub to the test program at 0100H.
  set -- --hex $d/$t.hex --hex $b/os/bios.hex --hex $b/os/bdos.hex \
    --hex $d/ccpstub.hex --pc 0x$(sed -n 's/^BIOS *= *0x\([0-9A-Fa-f]*\).*/\1/p' os/cpm.inc)
else
  set -- --hex $d/$t.hex --pc 0x0100
  [ -f test/$t.bios ] && set -- --hex $b/os/bios.hex "$@"
fi

if [ -f test/$t.pre ]; then
  (cd $d && sh $src/$t.pre $t) || { echo "FAIL  $t (pre)"; exit 1; }
fi

# The emulator runs in the test directory, so that printer.txt and
# punch.txt land there.
# NAME.hd: the hard disk C: too, NAME-c.img (made by NAME.pre, or new).
[ -f test/$t.hd ] && set -- --hd C=$t-c.img "$@"
(cd $d && "$emu" --drive A=$t.img --drive B=$t-b.img "$@" \
   --max-steps 20000000) < $in > $d/$t.got
rc=$?

if [ $rc -eq 0 ] && cmp -s $d/$t.got test/$t.out; then
  if [ -f test/$t.lst-out ] && ! cmp -s $d/printer.txt test/$t.lst-out; then
    echo "FAIL  $t (printer output)"
    exit 1
  fi
  if [ -f test/$t.post ] && ! (cd $d && sh $src/$t.post $t); then
    echo "FAIL  $t (post)"
    exit 1
  fi
  echo "PASS  $t"
else
  echo "FAIL  $t (exit $rc)"
  diff test/$t.out $d/$t.got | head -20
  exit 1
fi
