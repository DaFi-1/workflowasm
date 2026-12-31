#!/usr/bin/env bash
# test_fiwmasm_menu_size.sh - Regressao: o menu flutuante (Alt+d) deve informar ao
# cliente a geometria correta (ConfigureNotify sintetico com aboveSibling no offset certo).
# Bug original: width=1/height=0 -> st criava grade 0x0 e o fzf aparecia sem texto.
set -uo pipefail

DISP=":96"
TMP="$(mktemp -d)"
OUT="$TMP/size.txt"
cd "$(dirname "${BASH_SOURCE[0]}")/.."

cleanup() {
    pkill -f "(st|fiftasm).*" -P $$ 2>/dev/null || true
    [ -n "${WM_PID:-}" ] && kill "$WM_PID" 2>/dev/null
    [ -n "${XE_PID:-}" ] && kill "$XE_PID" 2>/dev/null
    rm -rf "$TMP" "/tmp/.X11-unix/X${DISP#:}" "/tmp/.X${DISP#:}-lock"
}
trap cleanup EXIT INT TERM

rm -f "/tmp/.X11-unix/X${DISP#:}" "/tmp/.X${DISP#:}-lock"
make fiftasm fiwmasm >/dev/null || exit 1

# HOME falso: o launcher do WM executa $HOME/dotfiles/scripts/nviciod.sh
mkdir -p "$TMP/dotfiles/scripts"
cat > "$TMP/dotfiles/scripts/nviciod.sh" <<SCRIPT
#!/bin/bash
exec "$PWD/fiftasm" -c Nviciod -e bash -c 'sleep 0.3; stty size > "$OUT"'
SCRIPT
chmod +x "$TMP/dotfiles/scripts/nviciod.sh"

Xephyr "$DISP" -screen 800x600 -ac -noreset >/dev/null 2>&1 &
XE_PID=$!
sleep 0.7
PATH="/usr/bin:/bin" HOME="$TMP" DISPLAY="$DISP" ./fiwmasm >/dev/null 2>&1 &
WM_PID=$!
sleep 0.9

DISPLAY="$DISP" xdotool key alt+d
for _ in $(seq 1 30); do [ -s "$OUT" ] && break; sleep 0.1; done

read -r ROWS COLS < "$OUT" 2>/dev/null || { echo "  [FAIL] st nao reportou tamanho"; exit 1; }
if [ "${ROWS:-0}" -ge 5 ] && [ "${COLS:-0}" -ge 20 ]; then
    echo "  [PASS] Menu Alt+d: st com grade ${ROWS}x${COLS} (geometria 400x300 recebida)"
else
    echo "  [FAIL] Menu Alt+d: grade ${ROWS}x${COLS} (ConfigureNotify sintetico malformado?)"
    exit 1
fi
