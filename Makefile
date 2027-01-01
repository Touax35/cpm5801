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

.PHONY: all os utils apps test test-apps sysgen run clean help rtl-sim manual

all: $(EMU)

help:
	@echo "make            build $(EMU)"
	@echo "make os         assemble the boot ROM, CCP, BDOS and BIOS ($(B)/os)"
	@echo "make utils      assemble the utilities (utils/*.asm -> $(B)/utils/*.com)"
	@echo "make apps       build the programs of apps/ and the floppy $(B)/apps.img (needs ../sdcc-pc1500)"
	@echo "make test       run the machine tests (test/*.asm)"
	@echo "make test-apps  play the programs of apps/ and check the screen (needs cpmtools)"
	@echo "make nano       the boot ROM of the nano board and the disk images for its FAT32 card ($(B)/nano/card)"
	@echo "make test-nano  boot these images from FAT32 cards in the emulator (needs cpmtools)"
	@echo "make run        boot CP/M from $(B)/a.img (made if missing), B: is $(B)/b.img, C: the 8 MB hard disk $(B)/c.img,"
	@echo "                D: is $(B)/apps.img if 'make apps' made it. MHZ=3.375 gives the speed of the nano board"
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

# The programs of apps/ (see apps/README.md): build/apps/NAME.com and a floppy
# with all of them. The C programs are built by tools/ccpm.py with the SDCC of
# ../sdcc-pc1500. It has the source of Colossal Cave too, which is used there.
SDCC ?= $(abspath ../sdcc-pc1500/sdcc)
export SDCC
ADVENT := $(SDCC)/device/examples/lh5801/banked/advent
CLIB := tools/ccpm.py $(wildcard c/*.asm c/lib/* c/include/*)
APPS_COM := $(foreach a,2048 cpmtris mazezam qe advent zm,$(B)/apps/$(a).com)
APPS_DATA := $(B)/apps/advent.dat apps/zm/zork1.z3

define asm_app
$(B)/apps/$(1).com: apps/$(1)/$(1).asm apps/scr.inc $(INCS) utils/util.inc \
		tools/hex2com.py $(AS) $(LINK)
	@mkdir -p $(B)/apps/$(1)
	@cp apps/$(1)/$(1).asm apps/scr.inc utils/util.inc os/cpm.inc $(B)/apps/$(1)/
	@cd $(B)/apps/$(1) && $(abspath $(AS)) -gloaxf $(1).asm \
		&& $(abspath $(LINK)) -n -i -u $(1) $(1).rel
	python3 tools/hex2com.py $(B)/apps/$(1)/$(1).hex $$@
endef
$(eval $(call asm_app,2048))
$(eval $(call asm_app,cpmtris))

# The library of tools/ccpm.py is made once, before the programs, so that
# "make -j" does not make it twice.
$(B)/c/lib.stamp: $(CLIB)
	@test -x "$(SDCC)/bin/sdcc" || { echo "Error: no SDCC in $(SDCC). Build ../sdcc-pc1500, or pass SDCC="; exit 1; }
	@mkdir -p $(B)/apps $(B)/test
	python3 tools/ccpm.py --lib-only
	@touch $@

$(B)/apps/mazezam.com: apps/mazezam/mazezam.c $(B)/c/lib.stamp
	python3 tools/ccpm.py -o $@ $<
$(B)/apps/qe.com: apps/qe/qe.c apps/qe/libcuss.c apps/qe/libcuss.h $(B)/c/lib.stamp
	python3 tools/ccpm.py -o $@ $(filter %.c,$^)
$(B)/apps/zm.com: $(wildcard apps/zm/*.c apps/zm/*.h apps/zm/*.asm) $(B)/c/lib.stamp
	python3 tools/ccpm.py -o $@ $(filter %.c %.asm,$^)
$(B)/apps/advent.com: apps/advent/io_cpm.c $(B)/advent/advent.dat $(B)/c/lib.stamp
	python3 tools/ccpm.py -o $@ -D HOST -I $(ADVENT) $< \
		$(foreach m,start main turn motion verbs vocab advdata,$(ADVENT)/$(m).c) \
		$(B)/advent/travel_data.asm $(B)/advent/vocab_data.asm
# The texts, and two tables in assembly for advent.com
$(B)/advent/advent.dat: apps/advent/mkdat.py $(wildcard $(ADVENT)/*.*)
	@mkdir -p $(B)/advent
	python3 apps/advent/mkdat.py $(ADVENT) $(B)/advent
$(B)/apps/advent.dat: $(B)/advent/advent.dat
	@mkdir -p $(B)/apps
	cp $< $@
$(B)/test/clib.com: test/clib.c $(B)/c/lib.stamp
	python3 tools/ccpm.py -o $@ $<

apps: $(B)/apps.img

$(B)/apps.img: $(APPS_COM) $(APPS_DATA) os/diskdefs
	@command -v cpmcp >/dev/null || { echo "Error: cpmtools not found"; exit 1; }
	@cp os/diskdefs $(B)/diskdefs
	python3 tools/blankimg.py 256256 $@
	@for f in $(APPS_COM) $(APPS_DATA); do \
	  (cd $(B) && cpmcp -f cpm5801 apps.img $(CURDIR)/$$f 0:$$(basename $$f)) || exit 1; \
	done

test-apps: $(EMU) $(OS_HEX) $(APPS_COM) $(APPS_DATA) $(B)/test/clib.com
	python3 test/apps.py

OS_HEX := $(B)/os/boot.hex $(B)/os/bios.hex $(B)/os/bdos.hex $(B)/os/ccp.hex

os: $(OS_HEX)

# The nano board (nano1500/rtl/cpm): its boot ROM, its BIOS, a system disk and
# the disk images for the microSD card. Copy the files of build/nano/card to
# the root folder of a FAT32 card.
# D: has the programs of apps/ if "make apps" made them before.
APPS_IMG := $(wildcard $(B)/apps.img)
.PHONY: nano test-nano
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

nano: $(B)/nano/card/a.img $(B)/os/boot_nano.hex

$(B)/nano/card/a.img: $(EMU) $(B)/os/ccp.hex $(B)/os/bdos.hex $(B)/os/bios_nano.hex \
		$(UTILS_COM) machine/tools/mknano.py $(APPS_IMG)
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
	python3 machine/tools/mknano.py $(B)/nano/card $(B)/nano/a.img $(if $(APPS_IMG),- - $(APPS_IMG))

# The disks of the nano board on FAT32 cards, in the emulator
test-nano: nano
	python3 test/nano.py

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
	  --hd C=$(B)/c.img $(if $(wildcard $(B)/apps.img),--drive D=$(B)/apps.img) \
	  --adm3a $(if $(MHZ),--mhz $(MHZ))

clean:
	rm -rf $(B)
