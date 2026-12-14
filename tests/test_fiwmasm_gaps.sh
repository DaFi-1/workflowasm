#!/usr/bin/env bash
# test_fiwmasm_gaps.sh - Valida simetria exata de gaps e bordas:
# - Margem esquerda == GAP_OUTER (4px)
# - Margem direita == GAP_OUTER (4px) levando em conta 2*BORDER_PX
# - Margem inferior == GAP_OUTER (4px) levando em conta 2*BORDER_PX
# - Espaçamento entre janelas divididas (lado a lado) == GAP_INNER (4px)
# - Espaçamento entre janelas divididas (cima/baixo) == GAP_INNER (4px)

set -uo pipefail
DISP=":93"
SCREEN_W=800
SCREEN_H=600
GAP_OUTER=4
GAP_INNER=4
GAP_BAR=4
BAR_TOP=4
BAR_HEIGHT=18
BORDER_PX=1

cd "$(dirname "${BASH_SOURCE[0]}")/.."

cleanup() {
    pkill -f "(st|fiftasm).*" -P $$ 2>/dev/null || true
    [ -n "${WM_PID:-}" ] && kill "$WM_PID" 2>/dev/null || true
    [ -n "${XE_PID:-}" ] && kill "$XE_PID" 2>/dev/null || true
    rm -f "/tmp/.X11-unix/X${DISP#:}" "/tmp/.X${DISP#:}-lock"
}
trap cleanup EXIT INT TERM

make fiftasm fiwmasm >/dev/null || exit 1

Xephyr "$DISP" -screen "${SCREEN_W}x${SCREEN_H}" -ac -noreset >/dev/null 2>&1 &
XE_PID=$!
sleep 0.7

PATH="$PWD:$PATH" DISPLAY="$DISP" ./fiwmasm >/dev/null 2>&1 &
WM_PID=$!
sleep 0.5
export DISPLAY="$DISP"

# Função auxiliar para pegar x, y, w, h, border de todas as janelas do st ordenadas por x
get_windows() {
    python3 -c "
import subprocess, re
out = subprocess.check_output(['xwininfo', '-root', '-tree']).decode('utf-8')
# Find st windows: lines containing \"st\":
# e.g. 0x200002 \"st\": (\"st\" \"st\")  392x568+402+26  +402+26
wins = []
for line in out.splitlines():
    if any(t in line for t in ('\"st\"', '\"fiftasm\"', 'st-256color')) and any(p in line for p in ('+402', '+4+', '+26')):
        m = re.search(r'([0-9]+)x([0-9]+)\+([0-9\-]+)\+([0-9\-]+)', line)
        if m:
            w, h, x, y = int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))
            if x >= 0 and y >= 0:
                wins.append((x, y, w, h))
# Sort by x then y
wins.sort()
for w in wins:
    print(f'{w[0]} {w[1]} {w[2]} {w[3]}')
"
}

echo "=== [1] Testando janela única ==="
xdotool key alt+Return
sleep 0.6

read -r X Y W H <<< "$(get_windows)"
echo "Janela 1: x=$X y=$Y w=$W h=$H"

LEFT_GAP=$X
RIGHT_EDGE=$((X + W + 2 * BORDER_PX))
RIGHT_GAP=$((SCREEN_W - RIGHT_EDGE))
BOTTOM_EDGE=$((Y + H + 2 * BORDER_PX))
BOTTOM_GAP=$((SCREEN_H - BOTTOM_EDGE))

if [ "$LEFT_GAP" -ne "$GAP_OUTER" ]; then
    echo "  [FAIL] Margem esquerda esperada $GAP_OUTER, obtida $LEFT_GAP"
    exit 1
fi
if [ "$RIGHT_GAP" -ne "$GAP_OUTER" ]; then
    echo "  [FAIL] Margem direita esperada $GAP_OUTER, obtida $RIGHT_GAP"
    exit 1
fi
if [ "$BOTTOM_GAP" -ne "$GAP_OUTER" ]; then
    echo "  [FAIL] Margem inferior esperada $GAP_OUTER, obtida $BOTTOM_GAP"
    exit 1
fi
echo "  [PASS] Janela única: margens esquerda ($LEFT_GAP), direita ($RIGHT_GAP) e inferior ($BOTTOM_GAP) perfeitamente simétricas"

echo ""
echo "=== [2] Testando duas janelas (Vertical Split - lado a lado) ==="
xdotool key alt+Return
sleep 0.6

mapfile -t WINS < <(get_windows)
if [ "${#WINS[@]}" -ne 2 ]; then
    echo "  [FAIL] Esperadas 2 janelas, encontradas ${#WINS[@]}"
    exit 1
fi

read -r X1 Y1 W1 H1 <<< "${WINS[0]}"
read -r X2 Y2 W2 H2 <<< "${WINS[1]}"
echo "Janela 1: x=$X1 y=$Y1 w=$W1 h=$H1"
echo "Janela 2: x=$X2 y=$Y2 w=$W2 h=$H2"

# 1. Margem esquerda da Janela 1
if [ "$X1" -ne "$GAP_OUTER" ]; then
    echo "  [FAIL] Margem esquerda da janela 1 esperada $GAP_OUTER, obtida $X1"
    exit 1
fi

# 2. Espaço entre Janela 1 e Janela 2
WIN1_RIGHT_EDGE=$((X1 + W1 + 2 * BORDER_PX))
INNER_GAP=$((X2 - WIN1_RIGHT_EDGE))
if [ "$INNER_GAP" -ne "$GAP_INNER" ]; then
    echo "  [FAIL] Gap entre janelas esperado $GAP_INNER, obtido $INNER_GAP"
    exit 1
fi

# 3. Margem direita da Janela 2
WIN2_RIGHT_EDGE=$((X2 + W2 + 2 * BORDER_PX))
RIGHT_GAP_SPLIT=$((SCREEN_W - WIN2_RIGHT_EDGE))
if [ "$RIGHT_GAP_SPLIT" -ne "$GAP_OUTER" ]; then
    echo "  [FAIL] Margem direita da janela 2 esperada $GAP_OUTER, obtida $RIGHT_GAP_SPLIT"
    exit 1
fi

echo "  [PASS] Duas janelas lado a lado: gap esquerdo ($X1), entre janelas ($INNER_GAP) e direito ($RIGHT_GAP_SPLIT) perfeitos!"

echo ""
echo "=== [3] Testando Horizontal Split (cima / baixo) ==="
# Mudar para WS 2 limpo
xdotool key alt+2
sleep 0.3
xdotool key alt+Return
sleep 0.5
xdotool key alt+v
sleep 0.2
xdotool key alt+Return
sleep 0.5

mapfile -t WINS_H < <(get_windows)
if [ "${#WINS_H[@]}" -ne 2 ]; then
    echo "  [FAIL] Esperadas 2 janelas em split horizontal, encontradas ${#WINS_H[@]}"
    exit 1
fi

# Ordenar por Y
read -r HX1 HY1 HW1 HH1 <<< "${WINS_H[0]}"
read -r HX2 HY2 HW2 HH2 <<< "${WINS_H[1]}"
echo "Janela Superior: x=$HX1 y=$HY1 w=$HW1 h=$HH1"
echo "Janela Inferior: x=$HX2 y=$HY2 w=$HW2 h=$HH2"

TOP_WIN_BOTTOM=$((HY1 + HH1 + 2 * BORDER_PX))
H_INNER_GAP=$((HY2 - TOP_WIN_BOTTOM))
if [ "$H_INNER_GAP" -ne "$GAP_INNER" ]; then
    echo "  [FAIL] Gap vertical entre janelas esperado $GAP_INNER, obtido $H_INNER_GAP"
    exit 1
fi

BOT_WIN_BOTTOM=$((HY2 + HH2 + 2 * BORDER_PX))
H_BOTTOM_GAP=$((SCREEN_H - BOT_WIN_BOTTOM))
if [ "$H_BOTTOM_GAP" -ne "$GAP_OUTER" ]; then
    echo "  [FAIL] Gap inferior esperado $GAP_OUTER, obtido $H_BOTTOM_GAP"
    exit 1
fi

echo "  [PASS] Split horizontal: gap entre janelas ($H_INNER_GAP) e gap inferior ($H_BOTTOM_GAP) perfeitos!"
