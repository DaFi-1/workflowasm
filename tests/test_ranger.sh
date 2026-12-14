#!/usr/bin/env bash
# ==============================================================================
# Teste dedicado ao vivo: abrir e interagir com o ranger no fiftasm
# ==============================================================================
set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$DIR/../fiftasm"
SHOT="${1:-/tmp/ranger_test_proof.png}"
LOG="/tmp/fiftasm_ranger_test.log"

if [ ! -x "$BIN" ]; then
    echo "Erro: binário $BIN não encontrado."
    exit 1
fi

if [ -z "$DISPLAY" ]; then
    echo "SKIP: DISPLAY não definido."
    exit 0
fi

if ! command -v ranger >/dev/null 2>&1; then
    echo "SKIP: ranger não instalado."
    exit 0
fi

rm -f "$LOG"
"$BIN" -e ranger >"$LOG" 2>&1 &
PID_TEST=$!

# Guardiao de timeout (nunca trava)
(sleep 6 && kill -9 "$PID_TEST" 2>/dev/null || true) &
GUARD=$!

sleep 1.2
if ! kill -0 "$PID_TEST" 2>/dev/null; then
    kill -9 "$GUARD" 2>/dev/null || true
    echo "FAIL: fiftasm fechou ao abrir o ranger!"
    cat "$LOG"
    exit 1
fi

WID=$(xdotool search --pid "$PID_TEST" 2>/dev/null | tail -n 1 || true)
if [ -z "$WID" ]; then
    kill -9 "$PID_TEST" "$GUARD" 2>/dev/null || true
    echo "FAIL: janela do fiftasm não encontrada para o ranger."
    cat "$LOG"
    exit 1
fi

# Navega no ranger e redimensiona a janela para estressar Xft + resize + wire
xdotool key --window "$WID" --delay 80 j j k 2>/dev/null || true
xdotool windowsize "$WID" 900 550 2>/dev/null || true
sleep 0.4

if ! kill -0 "$PID_TEST" 2>/dev/null; then
    kill -9 "$GUARD" 2>/dev/null || true
    echo "FAIL: fiftasm fechou durante navegação/resize no ranger!"
    cat "$LOG"
    exit 1
fi

if command -v maim >/dev/null 2>&1; then
    maim -i "$WID" "$SHOT" 2>/dev/null || true
fi

# Fecha o ranger normalmente com 'q'
xdotool key --window "$WID" --delay 80 q 2>/dev/null || true
wait "$PID_TEST" 2>/dev/null || true
kill -9 "$GUARD" 2>/dev/null || true

if grep -qi "X Error\|BadLength\|BadGC\|Segmentation\|Aborted" "$LOG"; then
    echo "FAIL: erro detectado no log:"
    cat "$LOG"
    exit 1
fi

echo "PASS: ranger abriu, navegou, redimensionou e fechou sem erros (WID=$WID)."
