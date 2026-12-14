# workflowasm

Pure x86_64 Assembly desktop environment core: a terminal emulator (`fiftasm`) and an independent tiling window manager (`fiwmasm`).

## Components

- **`fiftasm`** ([`fiftasm.s`](fiftasm.s)) — Terminal emulator in x86_64 Assembly with X11/Xft font rendering, UTF-8, box-drawing, and Kitty graphics protocol support.
- **`fiwmasm`** ([`fiwmasm.s`](fiwmasm.s)) — Minimal tiling window manager in pure x86_64 Assembly speaking the X11 wire protocol directly (zero C, zero libc). Features:
  - 9 workspaces with independent BSP trees (`Alt+1..9`, `Alt+Shift+1..9`)
  - Dual-monitor autodetection via Xinerama (`Monitor 0`: WS 1–8, `Monitor 1`: WS 9)
  - Vertical (`Alt+b`) and horizontal (`Alt+v`) splits, fullscreen (`Alt+f`), floating menu (`Alt+d`), terminal spawn (`Alt+w` / `Alt+Return`), kill (`Alt+q`), and clean exit (`Alt+Shift+q`)
  - Built-in workspace bar and configurable gaps/colors via constants in `fiwmasm.s`

## Dependencies

Build tools (`as`, `ld`, `c99`, `objcopy`, `make`, `pkg-config`) and X11/font development headers for `fiftasm`:

```sh
# Void Linux
sudo xbps-install -Sy base-devel pkg-config \
    libX11-devel libXft-devel fontconfig-devel freetype-devel libpng-devel
```

`fiwmasm` has no external library dependencies at build or runtime (raw Linux syscalls + X11 Unix socket).

## Build & Install

```sh
git clone https://github.com/DaFi-1/workflowasm.git
cd workflowasm
make
```

`make` compiles both `fiftasm` and `fiwmasm` and installs them into `~/.local/bin` (`PREFIX` defaults to `$(HOME)/.local`).

Available `Makefile` targets:

| Target | Description |
| :--- | :--- |
| `make` / `make all` | Build `fiftasm` and `fiwmasm`, then install to `$(PREFIX)/bin` |
| `make fiftasm` | Build only the `fiftasm` terminal binary |
| `make fiwmasm` | Build only the `fiwmasm` window manager binary |
| `make install` | Install binaries into `$(DESTDIR)$(PREFIX)/bin` |
| `make uninstall` | Remove installed binaries from `$(DESTDIR)$(PREFIX)/bin` |
| `make clean` | Remove compiled binaries and object files |

## Tests

```sh
make test-term   # Run fiftasm terminal tests (batch mode)
make test-wm     # Run fiwmasm Xephyr test suite
make test        # Run both test suites
```

## Structure

```text
.
├── Makefile
├── fiftasm.s    # Terminal emulator (x86_64 Assembly)
├── fiwmasm.s    # Tiling window manager (x86_64 Assembly)
└── tests/       # Terminal & Xephyr WM test suites
```
