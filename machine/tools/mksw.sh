#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Assemble the boot ROM of the board and the simulation payload.
# usage: tools/mksw.sh OUTDIR [sim|real]
#   sim  (default) boot with bootcfg_sim.inc, and the test payload
#   real           boot with bootcfg.inc (20 blocks to CCP, jump to the BIOS)
# Writes OUTDIR/boot.hex, and OUTDIR/payload.hex for sim. Needs ../../as5801 built (make -C ..  as5801).
set -eu
M=$(cd "$(dirname "$0")/.." && pwd)
R=$(cd "$M/.." && pwd)
OUT=$(mkdir -p "$1" && cd "$1" && pwd)
MODE=${2:-sim}
ASX=${ASX:-$R/../as5801}
AS=$ASX/asxmak/linux/exe/as5801
LK=$ASX/asxmak/linux/exe/aslink
[ -x "$AS" ] || make -s -C "$ASX/asxmak/linux/build" as5801 aslink >/dev/null
cp "$M"/sw/hw.inc "$M"/sw/boot.asm "$R"/os/cpm.inc "$OUT"/
if [ "$MODE" = sim ]; then cp "$M/sw/bootcfg_sim.inc" "$OUT/bootcfg.inc"; else cp "$M/sw/bootcfg.inc" "$OUT/bootcfg.inc"; fi
cd "$OUT"
"$AS" -gloaxf boot.asm && "$LK" -n -i -u boot boot.rel
if [ "$MODE" = sim ]; then
  cp "$M/sw/payload_sim.asm" .
  "$AS" -gloaxf payload_sim.asm && "$LK" -n -i -u payload_sim payload_sim.rel
fi
