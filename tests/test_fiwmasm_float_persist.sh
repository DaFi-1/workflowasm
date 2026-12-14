#!/usr/bin/env bash
# test_fiwmasm_float_persist.sh - Regressao: janela flutuante (Alt+Shift+f) deve continuar
# flutuante apos trocar de workspace e voltar (flag por janela, nao global).
set -uo pipefail
DISP=":94"
cd "$(dirname "${BASH_SOURCE[0]}")/.."
cleanup() {
    pkill -f "st.*" -P $$ 2>/dev/null
    [ -n "${WM_PID:-}" ] && kill "$WM_PID" 2>/dev/null
    [ -n "${XE_PID:-}" ] && kill "$XE_PID" 2>/dev/null
    rm -f "/tmp/.X11-unix/X${DISP#:}" "/tmp/.X${DISP#:}-lock"
}
trap cleanup EXIT INT TERM
make fiwmasm >/dev/null || exit 1

Xephyr "$DISP" -screen 800x600 -ac -noreset >/dev/null 2>&1 &
XE_PID=$!
sleep 0.7
DISPLAY="$DISP" ./fiwmasm >/dev/null 2>&1 &
WM_PID=$!
sleep 0.5
export DISPLAY="$DISP"

geom() { xwininfo -id "$(xdotool getwindowfocus)" | awk '/Absolute upper-left X/{x=$4} /Absolute upper-left Y/{y=$4} /Width/{w=$2} /Height/{h=$2} END{print x,y,w,h}'; }

xdotool key alt+Return; sleep 0.6
xdotool key alt+Return; sleep 0.6
TILED=$(geom)
xdotool key alt+shift+f; sleep 0.4
FLOAT=$(geom)
if [ "$FLOAT" = "$TILED" ]; then echo "  [FAIL] Alt+Shift+f nao alterou a geometria ($FLOAT)"; exit 1; fi

# Move a janela flutuante com Alt+arrasto e verifica se a posicao persiste ao trocar de workspace
xdotool mousemove 400 300 keydown alt mousedown 1 mousemove 480 360 mouseup 1 keyup alt; sleep 0.4
MOVED=$(geom)
if [ "$MOVED" = "$FLOAT" ]; then echo "  [FAIL] Alt+arrasto nao moveu a janela flutuante ($MOVED)"; exit 1; fi

xdotool key alt+2; sleep 0.4
xdotool key alt+1; sleep 0.5
BACK=$(geom)
if [ "$BACK" = "$MOVED" ]; then
    echo "  [PASS] Janela flutuante manteve posicao e tamanho apos trocar de workspace ($BACK)"
else
    echo "  [FAIL] Janela perdeu posicao flutuante: antes='$MOVED' depois='$BACK'"
    exit 1
fi

# Alt+Shift+2 envia a janela flutuante para o workspace 2 preservando modo e posicao
xdotool key alt+shift+2; sleep 0.3
xdotool key alt+2; sleep 0.5
WS2_GEOM=$(geom)
if [ "$WS2_GEOM" = "$MOVED" ]; then
    echo "  [PASS] Alt+Shift+2 preservou modo flutuante e posicao no workspace destino ($WS2_GEOM)"
else
    echo "  [FAIL] Alt+Shift+2 perdeu modo/posicao flutuante: esperado='$MOVED' obtido='$WS2_GEOM'"
    exit 1
fi

# Alt+Shift+f de novo volta ao tiling
xdotool key alt+shift+f; sleep 0.4
UNF=$(geom)
if [ "$UNF" != "$FLOAT" ]; then
    echo "  [PASS] Alt+Shift+f novamente devolveu a janela ao layout tiled ($UNF)"
else
    echo "  [FAIL] Janela continuou flutuante apos segundo Alt+Shift+f"
    exit 1
fi
