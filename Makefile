#
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Copyright (C) 2026 Lionel Tchernatinsky mailto:lionel@tchernatins.ky
#

# CP/M-5801: the CP/M machine around the sail-lh5801 model, and its OS.
#
# The CPU is the flat-bus model of the sail-lh5801 submodule (strict LH5801,
# the same model as uCsim and the sail-lh5801 tests). This Makefile compiles
# it with Sail, then links the machine (host/) around it.

M := sail-lh5801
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

# The assembler and linker: ASxxxx 6 with the LH5801 port (submodule
# tools/aslh5801), built in place by its own makefile.
ASX := tools/aslh5801
ASX_EXE := $(ASX)/asxmak/linux/exe
AS := $(ASX_EXE)/aslh5801
LINK := $(ASX_EXE)/aslink

INCLUDES := $(GMP_CFLAGS) -I$(SAIL_DIR)/lib -I$(M)/src/c -I$(M)/src/ucsim -Ihost -I$(B)/model
MODEL_C := $(M)/src/ucsim/lh5801_model.c $(M)/src/ucsim/rts_stub.c $(M)/src/c/cpu_mem.c
HOST_C := $(wildcard host/*.c)
HOST_H := $(wildcard host/*.h)

.PHONY: all test clean help

all: $(EMU)

help:
	@echo "make            build $(EMU)"
	@echo "make test       run the machine tests (test/*.asm)"
	@echo "make clean      remove $(B)/"
	@echo "Variables: SAIL, SAIL_DIR (default: from opam), CC, CFLAGS"

define check_sail
	@test -x "$(SAIL)" || { echo "Error: Sail compiler not found. Run: opam install sail, or pass SAIL= and SAIL_DIR="; exit 1; }
	@test -d "$(M)/src/sail" || { echo "Error: the sail-lh5801 submodule is empty. Run: git submodule update --init"; exit 1; }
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
	@test -d "$(ASX)/aslh5801" || { echo "Error: the aslh5801 submodule is empty. Run: git submodule update --init"; exit 1; }
	@echo "MAKE  aslh5801 aslink"
	@$(MAKE) --no-print-directory -C $(ASX)/asxmak/linux/build aslh5801 aslink > /dev/null

# NAME.asm -> NAME.hex (Intel HEX), with the listing NAME.lst and the
# linked listing NAME.rst. The sources are assembled in $(B), next to a
# copy of the include files (os/*.inc, test/*.inc).
$(B)/%.hex: test/%.asm test/lib.inc os/io.inc $(AS) $(LINK)
	@mkdir -p $(B)
	@cp test/$*.asm test/*.inc os/*.inc $(B)/
	@cd $(B) && $(abspath $(AS)) -gloaxf $*.asm \
		&& $(abspath $(LINK)) -n -i -u $* $*.rel

# Each test/NAME.asm is assembled at 0100H and run with the PC there.
# test/NAME.in (optional) is fed to the console, and the console output
# must equal test/NAME.out. The program ends by a write to EMU_EXIT.
TESTS := $(basename $(notdir $(wildcard test/*.asm)))

test: $(EMU) $(foreach t,$(TESTS),$(B)/$(t).hex)
	@fail=0; for t in $(TESTS); do \
	  rm -f $(B)/$$t.img; \
	  in=/dev/null; [ -f test/$$t.in ] && in=test/$$t.in; \
	  $(EMU) --drive A=$(B)/$$t.img --hex $(B)/$$t.hex --pc 0x0100 \
	    --max-steps 10000000 < $$in > $(B)/$$t.got; rc=$$?; \
	  if [ $$rc -eq 0 ] && cmp -s $(B)/$$t.got test/$$t.out; then echo "PASS  $$t"; \
	  else echo "FAIL  $$t (exit $$rc)"; diff test/$$t.out $(B)/$$t.got | head -20; fail=1; fi; \
	done; exit $$fail

clean:
	rm -rf $(B)
