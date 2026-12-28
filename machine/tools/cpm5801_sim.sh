#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
# Builds and runs the RTL testbench of the board (machine/tb/tb_cpm5801.vhd) with GHDL:
#   1. assembles the boot ROM and the test payload (tools/mksw.sh), makes bootrom_pkg and the card contents;
#   2. compiles the cpu5801 core, the LH5801 and LH5810 of the pc1500 repository, and machine/rtl;
#   3. runs the testbench. Exit status: 0 = PASS, 1 = a check failed, 2 = a build error.
# environment: GHDL, CPU5801_DIR (../../cpu5801), PC1500_DIR (../../pc1500), BUILD (build/rtl),
#   STOP (GHDL --stop-time, default 500ms), VCD=file to write a waveform.
set -u
M=$(cd "$(dirname "$0")/.." && pwd)
ROOT=$(cd "$M/.." && pwd)
GHDL=${GHDL:-$(command -v ghdl || echo /Users/lionel/ghdl/bin/ghdl)}
CPU5801_DIR=${CPU5801_DIR:-$ROOT/../cpu5801}
PC1500_DIR=${PC1500_DIR:-$ROOT/../pc1500}
B=${BUILD:-$ROOT/build/rtl}
rm -rf "$B"; mkdir -p "$B/cpu5801" "$B/work" "$B/sw"

"$M/tools/mksw.sh" "$B/sw" sim > /dev/null || { echo "assembly failed"; exit 2; }
python3 "$M/tools/mkbootrom.py" "$B/sw/boot.hex" "$B/bootrom_pkg.vhd" > /dev/null || exit 2
python3 "$M/tools/mksdhex.py" "$B/sw/payload_sim.hex" 0xD800 "$B/sd.hex" > /dev/null || exit 2

an() {  # an LIB WORKDIR FILE...
  local lib=$1 dir=$2; shift 2
  for f in "$@"; do
    [ -f "$f" ] || { echo "not found: $f"; exit 2; }
    $GHDL -a --std=08 -frelaxed --work="$lib" --workdir="$dir" -P"$B/cpu5801" "$f" 2>&1 | grep -v 'ld: warning' && { echo "analyse failed: $f"; exit 2; }
  done
}
an cpu5801 "$B/cpu5801" $(for f in lh5801_Pack lh5801_ISA_pkg lh5801_Reg lh5801_ALU lh5801_MCode lh5801; do echo "$CPU5801_DIR/src/$f.vhd"; done)
C=$PC1500_DIR/components/rtl
an work "$B/work" "$C/LH5801_core.vhd" "$C/LH5801.vhd" "$C/LH5810.vhd" \
   "$M/rtl/cpm5801_pkg.vhd" "$B/bootrom_pkg.vhd" "$M/rtl/bootrom.vhd" "$M/rtl/sram128k.vhd" \
   "$M/rtl/cpm5801_decode.vhd" "$M/rtl/cpm5801_core.vhd" "$M/tb/sd_card_model.vhd" "$M/tb/tb_cpm5801.vhd"
$GHDL -e --std=08 -frelaxed --workdir="$B/work" -P"$B/cpu5801" -o "$B/tb_cpm5801" tb_cpm5801 2>&1 | grep -v 'ld: warning'
[ -x "$B/tb_cpm5801" ] || { echo "elaboration failed"; exit 2; }

opts=(--stop-time="${STOP:-500ms}")
[ -n "${VCD:-}" ] && opts+=(--vcd="$VCD")
out=$("$B/tb_cpm5801" -gSD_FILE="$B/sd.hex" -gTRACE="${TRACE:-false}" "${opts[@]}" 2>&1 | grep -v 'ld: warning')
echo "$out" | grep -E "sd:|console:|PASS|FAILED|error|failure" | sed -E 's/^.*\(report [a-z]*\): //'
echo "$out" | grep -q "PASS:" && ! echo "$out" | grep -q "FAILED" && exit 0
exit 1
