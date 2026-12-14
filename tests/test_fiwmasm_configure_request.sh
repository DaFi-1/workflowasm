#!/usr/bin/env bash
# test_fiwmasm_configure_request.sh - Um ConfigureRequest de uma janela NAO deve acordar as
# outras janelas com ConfigureNotify sinteticos redundantes (performance), mas a janela que
# pediu deve receber a geometria do WM.
set -uo pipefail
DISP=":92"
cd "$(dirname "${BASH_SOURCE[0]}")/.."
TMP="$(mktemp -d)"
cleanup() {
    pkill -P $$ 2>/dev/null
    [ -n "${WM_PID:-}" ] && kill "$WM_PID" 2>/dev/null
    [ -n "${XE_PID:-}" ] && kill "$XE_PID" 2>/dev/null
    rm -rf "$TMP" "/tmp/.X11-unix/X${DISP#:}" "/tmp/.X${DISP#:}-lock"
}
trap cleanup EXIT INT TERM
make fiwmasm >/dev/null || exit 1
Xephyr "$DISP" -screen 800x600 -ac -noreset >/dev/null 2>&1 &
XE_PID=$!; sleep 0.7
DISPLAY="$DISP" ./fiwmasm >/dev/null 2>&1 &
WM_PID=$!; sleep 0.5
export DISPLAY="$DISP"

xdotool key alt+Return; sleep 0.6
A=$(xdotool getwindowfocus)
xdotool key alt+Return; sleep 0.6
B=$(xdotool getwindowfocus)
[ "$A" != "$B" ] || { echo "  [FAIL] nao foi possivel abrir duas janelas"; exit 1; }

xev -id "$A" -event structure > "$TMP/a.log" 2>&1 &
xev -id "$B" -event structure > "$TMP/b.log" 2>&1 &
sleep 0.5
: > "$TMP/a.log"; : > "$TMP/b.log"; sleep 0.2

xdotool windowsize "$B" 123 77; sleep 0.8
NA=$(grep -c ConfigureNotify "$TMP/a.log")
NB=$(grep -c ConfigureNotify "$TMP/b.log")
if [ "$NB" -ge 1 ]; then
    echo "  [PASS] Janela que pediu recebeu ConfigureNotify do WM ($NB)"
else
    echo "  [FAIL] Janela que pediu nao recebeu ConfigureNotify"; exit 1
fi
if [ "$NA" -eq 0 ]; then
    echo "  [PASS] Outra janela nao foi acordada por ConfigureNotify redundante"
else
    echo "  [FAIL] Janela vizinha recebeu $NA ConfigureNotify redundantes"; exit 1
fi
