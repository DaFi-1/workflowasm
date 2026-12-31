# workflowasm - Pure x86_64 Assembly Terminal + Window Manager
# fiftasm.s -> fiftasm (Terminal Emulator with Kitty Graphics)
# fiwmasm.s -> fiwmasm (Independent Tiling Window Manager)

.POSIX:

PREFIX  ?= $(HOME)/.local
BINDIR   = $(PREFIX)/bin

CC      ?= c99
AS      ?= as
LD      ?= ld

TERM_SRC = fiftasm.s
WM_SRC   = fiwmasm.s
MENU_SRC = fimenuasm.asm

TERM_LDFLAGS = -L/usr/X11R6/lib -Wl,--gc-sections -Wl,--build-id=none -Wl,-O1 -Wl,--as-needed \
               -Wl,--no-eh-frame-hdr -Wl,-z,norelro -Wl,-z,stack-size=65536 -s \
               -lm -lrt -lX11 -lutil -lXft \
               `pkg-config --libs fontconfig freetype2 libpng`

all: fiftasm fiwmasm fimenuasm install

fiftasm: $(TERM_SRC)
	$(AS) -64 -mx86-used-note=no $(TERM_SRC) -o fiftasm.o
	$(CC) -no-pie -s -Wl,--build-id=none -Wl,-O1 -Wl,--as-needed -Wl,--no-eh-frame-hdr -Wl,-z,norelro -Wl,-z,stack-size=65536 fiftasm.o -o fiftasm $(TERM_LDFLAGS)
	objcopy -R .comment -R .note.gnu.property fiftasm
	rm -f fiftasm.o

fiwmasm: $(WM_SRC)
	$(AS) -64 -mx86-used-note=no $(WM_SRC) -o fiwmasm.o
	$(LD) -s --build-id=none -z max-page-size=0x1000 -z noseparate-code fiwmasm.o -o fiwmasm
	rm -f fiwmasm.o

fimenuasm: $(MENU_SRC)
	$(AS) -64 -mx86-used-note=no $(MENU_SRC) -o fimenuasm.o
	$(LD) -s --build-id=none -z max-page-size=0x1000 -z noseparate-code fimenuasm.o -o fimenuasm
	rm -f fimenuasm.o

install: fiftasm fiwmasm fimenuasm
	mkdir -p $(DESTDIR)$(BINDIR)
	cp -f fiftasm $(DESTDIR)$(BINDIR)/fiftasm
	cp -f fiwmasm $(DESTDIR)$(BINDIR)/fiwmasm
	cp -f fimenuasm $(DESTDIR)$(BINDIR)/fimenuasm
	chmod 755 $(DESTDIR)$(BINDIR)/fiftasm $(DESTDIR)$(BINDIR)/fiwmasm $(DESTDIR)$(BINDIR)/fimenuasm

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/fiftasm $(DESTDIR)$(BINDIR)/fiwmasm $(DESTDIR)$(BINDIR)/fimenuasm

clean:
	rm -f fiftasm fiwmasm fimenuasm *.o

test-term: fiftasm
	@chmod +x tests/*.sh
	./tests/run_tests.sh --batch

test-wm: fiwmasm fimenuasm
	@chmod +x tests/*.sh
	./tests/test_fiwmasm_shortcuts.sh
	./tests/test_fiwmasm_dual_monitor.sh
	./tests/test_fimenuasm_position.sh
	./tests/test_fiwmasm_menu_size.sh
	./tests/test_fiwmasm_float_persist.sh
	./tests/test_fiwmasm_configure_request.sh
	./tests/test_fiwmasm_bar.sh
	./tests/test_fiwmasm_move_focus.sh
	./tests/test_fiwmasm_gaps.sh

test: test-term test-wm

.PHONY: all clean install uninstall test test-term test-wm
