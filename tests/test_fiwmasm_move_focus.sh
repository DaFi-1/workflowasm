#!/usr/bin/env bash
# test_fiwmasm_move_focus.sh - Regressao: Alt+Shift+hjkl deve levar o foco junto com a janela
# movida, mesmo com o ponteiro parado (focus-follows-mouse nao pode devolver o foco).
set -uo pipefail
DISP=":90"
cd "$(dirname "${BASH_SOURCE[0]}")/.."
cleanup() {
    pkill -P $$ 2>/dev/null
    [ -n "${WM_PID:-}" ] && kill "$WM_PID" 2>/dev/null
    [ -n "${XE_PID:-}" ] && kill "$XE_PID" 2>/dev/null
    rm -f "/tmp/.X11-unix/X${DISP#:}" "/tmp/.X${DISP#:}-lock"
}
trap cleanup EXIT INT TERM
make fiwmasm >/dev/null || exit 1
Xephyr "$DISP" -screen 800x600 -ac -noreset >/dev/null 2>&1 &
XE_PID=$!; sleep 0.7
DISPLAY="$DISP" ./fiwmasm >/dev/null 2>&1 &
WM_PID=$!; sleep 0.5
export DISPLAY="$DISP"

xdotool mousemove 100 300
xdotool key alt+Return; sleep 0.6
xdotool key alt+Return; sleep 0.6
sleep 0.3
xdotool key alt+h; sleep 0.4          # foco na janela da esquerda (A), sob o ponteiro
A=$(xdotool getwindowfocus)
xx() { xwininfo -id "$1" | awk '/Absolute upper-left X/{print $4}'; }

xdotool key alt+shift+l; sleep 0.6    # move A para a direita
F=$(xdotool getwindowfocus)
if [ "$F" = "$A" ] && [ "$(xx "$A")" -gt 300 ]; then
    echo "  [PASS] Alt+Shift+l: foco acompanhou a janela movida"
else
    echo "  [FAIL] Foco nao acompanhou a janela movida (foco=$F, A=$A, A.x=$(xx "$A"))"; exit 1
fi
xdotool key alt+h; sleep 0.4          # foco deve sair de A para a outra janela
if [ "$(xdotool getwindowfocus)" != "$A" ]; then
    echo "  [PASS] Alt+h depois do move: foco sai da janela movida normalmente"
else
    echo "  [FAIL] Foco ficou preso na janela"; exit 1
fi
