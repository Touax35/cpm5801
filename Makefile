#
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Copyright (C) 2026 Lionel Tchernatinsky mailto:lionel@tchernatins.ky
#

# CP/M-5801: the CP/M machine around the sail5801 model, and its OS.
#
# The CPU is the flat-bus model of the sibling repository sail5801 (strict
# LH5801, the same model as uCsim and the sail5801 tests). This Makefile
# compiles it with Sail, then links the machine (host/) around it.
# The repositories are side by side: ../sail5801 and ../as5801. Give M= or
# ASX= to use others.

M ?= $(abspath ../sail5801)
include $(M)/model.mk

SAIL_DIR ?= $(shell opam var sail:share 2>/dev/null)
SAIL ?= $(shell opam var sail:bin 2>/dev/null)/sail
SAIL_FLAGS := -c -O --c-no-main --c-include cpu_rts.h
SAIL_SOURCES := $(wildcard $(M)/src/sail/*.sail)
SAIL_LIB_SRC := $(wildcard $(SAIL_DIR)/lib/*.c)

GMP_CFLAGS := $(shell pkg-config --cflags gmp 2>/dev/null || echo "-I$$(brew --prefix 2>/dev/null)/include")
GMP_LIBS := $(shell pkg-config --libs gmp 2>/dev/null || echo "-L$$(brew --prefix 2>/dev/null)/lib -lgmp")

CC ?= cc
CFLAGS ?= -O2

B := build
EMU := $(B)/cpm5801

# The assembler and linker: ASxxxx 6 with the LH5801 port (the sibling
# repository as5801), built in place by its own makefile. The scripts of
# test/ read ASX from the environment.
ASX ?= $(abspath ../as5801)
export ASX
ASX_EXE := $(ASX)/asxmak/linux/exe
AS := $(ASX_EXE)/as5801
LINK := $(ASX_EXE)/aslink
ASX_CSV := $(ASX)/as5801/lh5801.csv

INCLUDES := $(GMP_CFLAGS) -I$(SAIL_DIR)/lib -I$(M)/src/c -I$(M)/src/ucsim -Ihost -I$(B)/model
MODEL_C := $(M)/src/ucsim/lh5801_model.c $(M)/src/ucsim/rts_stub.c $(M)/src/c/cpu_mem.c
HOST_C := $(wildcard host/*.c)
HOST_H := $(wildcard host/*.h)

.PHONY: all os utils test sysgen run clean help rtl-sim manual

all: $(EMU)

help:
	@echo "make            build $(EMU)"
	@echo "make os         assemble the boot ROM, CCP, BDOS and BIOS ($(B)/os)"
	@echo "make utils      assemble the utilities (utils/*.asm -> $(B)/utils/*.com)"
	@echo "make test       run the machine tests (test/*.asm)"
	@echo "make run        boot CP/M from $(B)/a.img (made if missing), B: is $(B)/b.img, C: the 8 MB hard disk $(B)/c.img"
	@echo "make sysgen     put the new CCP, BDOS and BIOS on $(B)/a.img, keeping its files"
	@echo "make manual     build the PDF books, $(B)/cpm5801-*.pdf (needs XeLaTeX)"
	@echo "make clean      remove $(B)/"
	@echo "Variables: SAIL, SAIL_DIR (default: from opam), M (../sail5801), ASX (../as5801), CC, CFLAGS"

define check_sail
	@test -x "$(SAIL)" || { echo "Error: Sail compiler not found. Run: opam install sail, or pass SAIL= and SAIL_DIR="; exit 1; }
	@test -d "$(M)/src/sail" || { echo "Error: the sail5801 repository is not at $(M). Clone it there, or pass M="; exit 1; }
endef

$(B)/model/cpu_sail.c: $(SAIL_SOURCES) $(M)/model.mk
	$(check_sail)
	@mkdir -p $(B)/model
	@echo "SAIL  $(LH5801_SAIL_TOP)"
	@SAIL_DIR=$(SAIL_DIR) $(SAIL) $(SAIL_FLAGS) $(LH5801_SAIL_PRESERVE_FLAGS) --c-prefix lh_ \
		-o $(B)/model/cpu_sail $(M)/$(LH5801_SAIL_TOP) 2> $(B)/model/sail.log \
		|| { cat $(B)/model/sail.log; exit 1; }

$(EMU): $(B)/model/cpu_sail.c $(HOST_C) $(HOST_H) $(MODEL_C)
	@echo "CC    $@"
	@$(CC) $(CFLAGS) -w $(INCLUDES) $(B)/model/cpu_sail.c $(MODEL_C) $(HOST_C) \
		$(SAIL_LIB_SRC) $(GMP_LIBS) -o $@

$(AS) $(LINK):
	@test -d "$(ASX)/as5801" || { echo "Error: the as5801 repository is not at $(ASX). Clone it there, or pass ASX="; exit 1; }
	@echo "MAKE  as5801 aslink"
	@$(MAKE) --no-print-directory -C $(ASX)/asxmak/linux/build as5801 aslink > /dev/null

# DIR/NAME.asm -> $(B)/DIR/NAME.hex (Intel HEX), with the listing
# NAME.lst and the linked listing NAME.rst. Each source is assembled in
# $(B)/DIR, next to a copy of the include files it may use.
INCS := $(wildcard os/*.inc test/*.inc)

$(B)/os/%.hex: os/%.asm $(INCS) $(AS) $(LINK)
	@mkdir -p $(B)/os
	@cp os/$*.asm os/*.inc $(B)/os/
	@cd $(B)/os && $(abspath $(AS)) -gloaxf $*.asm \
		&& $(abspath $(LINK)) -n -i -u $* $*.rel

$(B)/test/%.hex: test/%.asm $(INCS) $(AS) $(LINK)
	@mkdir -p $(B)/test
	@cp test/$*.asm test/*.inc os/*.inc $(B)/test/
	@cd $(B)/test && $(abspath $(AS)) -gloaxf $*.asm \
		&& $(abspath $(LINK)) -n -i -u $* $*.rel

$(B)/utils/%.hex: utils/%.asm $(INCS) $(wildcard utils/*.inc) $(AS) $(LINK)
	@mkdir -p $(B)/utils
	@cp utils/$*.asm utils/*.inc os/*.inc $(B)/utils/
	@cd $(B)/utils && $(abspath $(AS)) -gloaxf $*.asm \
		&& $(abspath $(LINK)) -n -i -u $* $*.rel

$(B)/utils/%.com: $(B)/utils/%.hex tools/hex2com.py
	python3 tools/hex2com.py $< $@

# The disassembler tables of DDT, from the instruction list of AS5801
utils/distab.inc: tools/mkdistab.py $(ASX_CSV)
	python3 tools/mkdistab.py $(ASX_CSV) $@

# The utilities: utils/NAME.asm -> build/utils/NAME.com
UTILS := $(basename $(notdir $(wildcard utils/*.asm)))
UTILS_COM := $(foreach u,$(UTILS),$(B)/utils/$(u).com)

.PRECIOUS: $(B)/utils/%.hex

utils: $(UTILS_COM)

OS_HEX := $(B)/os/boot.hex $(B)/os/bios.hex $(B)/os/bdos.hex $(B)/os/ccp.hex

os: $(OS_HEX)

# The nano board (nano1500/rtl/cpm): its boot ROM, its BIOS, a system disk and
# the image of the microSD card. Write build/nano/card.img to a card with dd.
.PHONY: nano
$(B)/os/bios_nano.hex: os/bios_nano.asm os/bios.asm $(INCS) $(AS) $(LINK)
	@mkdir -p $(B)/os
	@cp os/bios_nano.asm os/bios.asm os/*.inc $(B)/os/
	@cd $(B)/os && $(abspath $(AS)) -gloaxf bios_nano.asm \
		&& $(abspath $(LINK)) -n -i -u bios_nano bios_nano.rel
$(B)/os/boot_nano.hex: machine/sw/boot_nano.asm $(INCS) $(AS) $(LINK)
	@mkdir -p $(B)/os
	@cp machine/sw/boot_nano.asm os/*.inc $(B)/os/
	@cd $(B)/os && $(abspath $(AS)) -gloaxf boot_nano.asm \
		&& $(abspath $(LINK)) -n -i -u boot_nano boot_nano.rel

nano: $(B)/nano/card.img $(B)/os/boot_nano.hex

$(B)/nano/card.img: $(EMU) $(B)/os/ccp.hex $(B)/os/bdos.hex $(B)/os/bios_nano.hex \
		$(UTILS_COM) machine/tools/mknano.py
	@mkdir -p $(B)/nano
	@rm -f $(B)/nano/a.img
	$(EMU) --drive A=$(B)/nano/a.img --hex $(B)/os/ccp.hex --hex $(B)/os/bdos.hex \
		--hex $(B)/os/bios_nano.hex --sysgen A
	@if command -v cpmcp >/dev/null; then \
	  cp os/diskdefs $(B)/nano/diskdefs; \
	  for u in $(UTILS); do \
	    (cd $(B)/nano && cpmcp -f cpm5801 a.img ../utils/$$u.com 0:$$u.com) || exit 1; \
	  done; \
	else echo "cpmtools not found: no utilities on a.img"; fi
	python3 machine/tools/mknano.py $@ $(B)/nano/a.img

# The tests: see test/README.md and tools/runtest.sh.
# A test is a test/NAME.asm with an expected test/NAME.out; the other
# .asm files are helpers, such as the CCP stub.
TESTS := $(basename $(notdir $(wildcard test/*.out)))

# The PDF books, from the pages of docs/
manual:
	@mkdir -p $(B)
	python3 tools/mkmanual.py $(B)

# RTL simulation of the board (machine/): needs GHDL, ../cpu5801 and ../pc1500
rtl-sim:
	@machine/tools/cpm5801_sim.sh

test: $(EMU) $(OS_HEX) $(UTILS_COM) $(B)/test/ccpstub.hex \
	$(foreach t,$(TESTS),$(if $(wildcard test/$(t).asm),$(B)/test/$(t).hex))
	@fail=0; for t in $(TESTS); do \
	  sh tools/runtest.sh $(EMU) $(B) $$t || fail=1; \
	done; exit $$fail

# A system disk: the CCP, the BDOS and the BIOS on the system tracks,
# and the utilities (copied with cpmtools, when it is installed). It is
# made once; "make sysgen" puts a new system and new utilities on it and
# keeps its other files.
SYSGEN = $(EMU) --drive A=$(B)/a.img \
	$(foreach h,ccp bdos bios,--hex $(B)/os/$(h).hex) --sysgen A \
	&& if command -v cpmcp >/dev/null; then \
	  cp os/diskdefs $(B)/diskdefs; \
	  for u in $(UTILS); do \
	    (cd $(B) && cpmrm -f cpm5801 a.img 0:$$u.com 2>/dev/null; \
	     cpmcp -f cpm5801 a.img utils/$$u.com 0:$$u.com) || exit 1; \
	  done; \
	else echo "cpmtools not found: no utilities on a.img"; fi

$(B)/a.img: | $(EMU) $(OS_HEX) $(UTILS_COM)
	$(SYSGEN)

sysgen: $(EMU) $(OS_HEX) $(UTILS_COM)
	$(SYSGEN)

run: $(EMU) $(OS_HEX) | $(B)/a.img
	$(EMU) --rom $(B)/os/boot.hex --drive A=$(B)/a.img --drive B=$(B)/b.img \
	  --hd C=$(B)/c.img

clean:
	rm -rf $(B)
