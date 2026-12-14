#!/usr/bin/env bash
# test_fiwmasm_bar.sh - A barra de workspaces deve ter so a largura dos numeros e ficar centralizada.
set -uo pipefail
DISP=":91"
cd "$(dirname "${BASH_SOURCE[0]}")/.."
cleanup() {
    [ -n "${WM_PID:-}" ] && kill "$WM_PID" 2>/dev/null
    [ -n "${XE_PID:-}" ] && kill "$XE_PID" 2>/dev/null
    rm -f "/tmp/.X11-unix/X${DISP#:}" "/tmp/.X${DISP#:}-lock"
}
trap cleanup EXIT INT TERM
make fiwmasm >/dev/null || exit 1
Xephyr "$DISP" -screen 800x600 -ac -noreset >/dev/null 2>&1 &
XE_PID=$!; sleep 0.7
DISPLAY="$DISP" ./fiwmasm >/dev/null 2>&1 &
WM_PID=$!; sleep 0.6
INFO=$(DISPLAY="$DISP" xwininfo -root -children | grep -E '[0-9]+x18\+' | head -n1)
W=$(echo "$INFO" | sed -E 's/.* ([0-9]+)x18\+([0-9]+)\+.*/\1/')
X=$(echo "$INFO" | sed -E 's/.* ([0-9]+)x18\+([0-9]+)\+.*/\2/')
if [ -n "$W" ] && [ "$W" -lt 400 ] && [ $(( X + W/2 )) -eq 400 ]; then
    echo "  [PASS] Barra com ${W}px de largura, centralizada (x=$X) em monitor de 800px"
else
    echo "  [FAIL] Barra fora do esperado: '$INFO'"; exit 1
fi
