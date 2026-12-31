#!/usr/bin/env bash
# test_fimenuasm_position.sh - Regression tests for fimenuasm & Alt+d placement:
#   1. Single-monitor centering (catches r11d clobber -> x=20 and >16KB setup reply)
#   2. Alt+q and Escape closing fimenuasm
#   3. Dual-monitor Alt+d on WS 1 (Monitor 1) even when workspace is empty & mouse is on Monitor 0
#   4. Dual-monitor Alt+d on WS 9 (Monitor 0) even when workspace is empty & mouse is on Monitor 1
#   5. Standalone fimenuasm -m 0 / -m 1 explicit monitor override
#   6. Standalone fimenuasm (no -m) prefers focused window's monitor over mouse pointer
set -euo pipefail

DISP_SINGLE=":93"
DISP_DUAL=":94"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

TOTAL=0
PASSED=0
FAILED=0
PIDS=()

report_pass() {
    TOTAL=$((TOTAL + 1))
    PASSED=$((PASSED + 1))
    echo "  [PASS] $1"
}

report_fail() {
    TOTAL=$((TOTAL + 1))
    FAILED=$((FAILED + 1))
    echo "  [FAIL] $1: $2"
}

cleanup() {
    for p in "${PIDS[@]}"; do
        kill "$p" 2>/dev/null || true
    done
    rm -f "/tmp/.X11-unix/X${DISP_SINGLE#:}" "/tmp/.X${DISP_SINGLE#:}-lock" \
          "/tmp/.X11-unix/X${DISP_DUAL#:}" "/tmp/.X${DISP_DUAL#:}-lock" \
          /tmp/hp_menu_single.pid /tmp/hp_menu_dual.pid
}
trap cleanup EXIT INT TERM

wait_for_display() {
    local disp="$1"
    for _ in $(seq 1 40); do
        [ -S "/tmp/.X11-unix/X${disp#:}" ] && return 0
        sleep 0.1
    done
    return 1
}

get_menu_geom() {
    local disp="$1"
    DISPLAY="$disp" xwininfo -root -tree 2>/dev/null | grep '400x300+' | head -n 1 || true
}

wait_for_menu() {
    local disp="$1"
    local info=""
    for _ in $(seq 1 25); do
        info="$(get_menu_geom "$disp")"
        [ -n "$info" ] && { echo "$info"; return 0; }
        sleep 0.1
    done
    echo ""
}

echo "========================================================="
echo "     fimenuasm Position, Monitor & Workspace Tests       "
echo "========================================================="

make fimenuasm fiwmasm >/dev/null

# ---------------------------------------------------------
# Part 1: Single-monitor headless Xephyr (800x600)
# ---------------------------------------------------------
rm -f "/tmp/.X11-unix/X${DISP_SINGLE#:}" "/tmp/.X${DISP_SINGLE#:}-lock" /tmp/hp_menu_single.pid
python3 "$SCRIPT_DIR/headless_parent.py" 800 600 >/tmp/hp_menu_single.pid 2>/dev/null &
PIDS+=($!)
sleep 0.2
PWIN1="$(head -n 1 /tmp/hp_menu_single.pid 2>/dev/null || true)"
if [ -n "$PWIN1" ]; then
    DISPLAY=:0 Xephyr -br -ac -noreset -screen 800x600 -parent "$PWIN1" "$DISP_SINGLE" >/dev/null 2>&1 &
else
    Xephyr -br -ac -noreset -screen 800x600 "$DISP_SINGLE" >/dev/null 2>&1 &
fi
PIDS+=($!)
wait_for_display "$DISP_SINGLE"
sleep 0.3

PATH="$ROOT_DIR:$PATH" DISPLAY="$DISP_SINGLE" ./fiwmasm >/dev/null 2>&1 &
WM1=$!
PIDS+=($WM1)
sleep 0.6

# 1a. Alt+d centers on 800x600 -> 400x300+200+150 (NOT +20+150)
DISPLAY="$DISP_SINGLE" xdotool key alt+d
MENU_INFO="$(wait_for_menu "$DISP_SINGLE")"
if [[ "$MENU_INFO" =~ 400x300\+200\+150 ]]; then
    report_pass "Single-monitor Alt+d centered at 400x300+200+150"
else
    report_fail "Single-monitor Alt+d" "Expected 400x300+200+150, got: '$MENU_INFO'"
fi

# 1b. Alt+q closes fimenuasm
DISPLAY="$DISP_SINGLE" xdotool key alt+q
sleep 0.3
MENU_AFTER="$(get_menu_geom "$DISP_SINGLE")"
if [ -z "$MENU_AFTER" ]; then
    report_pass "Alt+q closes fimenuasm cleanly"
else
    report_fail "Alt+q close" "fimenuasm still open: $MENU_AFTER"
fi

# 1c. Escape closes fimenuasm
DISPLAY="$DISP_SINGLE" xdotool key alt+d
MENU_INFO="$(wait_for_menu "$DISP_SINGLE")"
DISPLAY="$DISP_SINGLE" xdotool key Escape
sleep 0.3
MENU_AFTER="$(get_menu_geom "$DISP_SINGLE")"
if [ -n "$MENU_INFO" ] && [ -z "$MENU_AFTER" ]; then
    report_pass "Escape closes fimenuasm cleanly"
else
    report_fail "Escape close" "open='$MENU_INFO' after='$MENU_AFTER'"
fi

kill "$WM1" 2>/dev/null || true

# ---------------------------------------------------------
# Part 2: Dual-monitor Xinerama (Mon 0: 800x600+0+0, Mon 1: 1024x768+800+0)
#   Mon 0 centered 400x300 -> +200+150
#   Mon 1 centered 400x300 -> +1112+234
# ---------------------------------------------------------
rm -f "/tmp/.X11-unix/X${DISP_DUAL#:}" "/tmp/.X${DISP_DUAL#:}-lock" /tmp/hp_menu_dual.pid
python3 "$SCRIPT_DIR/headless_parent.py" 1024 768 >/tmp/hp_menu_dual.pid 2>/dev/null &
PIDS+=($!)
sleep 0.2
PWIN2="$(head -n 1 /tmp/hp_menu_dual.pid 2>/dev/null || true)"
if [ -n "$PWIN2" ]; then
    DISPLAY=:0 Xephyr "$DISP_DUAL" +xinerama -screen 800x600+0+0 -parent "$PWIN2" -ac -noreset >/dev/null 2>&1 &
else
    Xephyr "$DISP_DUAL" +xinerama -screen 800x600+0+0 -screen 1024x768+800+0 -ac -noreset >/dev/null 2>&1 &
fi
PIDS+=($!)
wait_for_display "$DISP_DUAL"
sleep 0.5

HEADS=$(DISPLAY="$DISP_DUAL" xdpyinfo -ext XINERAMA 2>/dev/null | grep -c "head #" || true)
if [ "$HEADS" -ne 2 ]; then
    report_fail "Dual-monitor Xephyr setup" "Expected 2 Xinerama heads, got $HEADS"
    exit 1
fi

PATH="$ROOT_DIR:$PATH" DISPLAY="$DISP_DUAL" ./fiwmasm >/dev/null 2>&1 &
WM2=$!
PIDS+=($WM2)
sleep 0.6

# 2a. Active WS 1 (Monitor 1, EMPTY) with mouse on Monitor 0 (100, 100)
DISPLAY="$DISP_DUAL" xdotool key alt+1
sleep 0.2
DISPLAY="$DISP_DUAL" xdotool mousemove 100 100
sleep 0.1
DISPLAY="$DISP_DUAL" xdotool key alt+d
MENU_INFO="$(wait_for_menu "$DISP_DUAL")"
if [[ "$MENU_INFO" =~ 400x300\+1112\+234 ]]; then
    report_pass "Dual-monitor Alt+d on empty WS 1 (Mon 1) with mouse on Mon 0 -> +1112+234"
else
    report_fail "Dual-monitor Alt+d WS 1 (empty)" "Expected 400x300+1112+234, got: '$MENU_INFO'"
fi
DISPLAY="$DISP_DUAL" xdotool key Escape
sleep 0.3

# 2b. Active WS 9 (Monitor 0, EMPTY) with mouse on Monitor 1 (1200, 300)
DISPLAY="$DISP_DUAL" xdotool key alt+9
sleep 0.2
DISPLAY="$DISP_DUAL" xdotool mousemove 1200 300
sleep 0.1
DISPLAY="$DISP_DUAL" xdotool key alt+d
MENU_INFO="$(wait_for_menu "$DISP_DUAL")"
if [[ "$MENU_INFO" =~ 400x300\+200\+150 ]]; then
    report_pass "Dual-monitor Alt+d on empty WS 9 (Mon 0) with mouse on Mon 1 -> +200+150"
else
    report_fail "Dual-monitor Alt+d WS 9 (empty)" "Expected 400x300+200+150, got: '$MENU_INFO'"
fi
DISPLAY="$DISP_DUAL" xdotool key Escape
sleep 0.3

# 2c. Standalone fimenuasm -m 1 (mouse on Mon 0) -> +1112+234
DISPLAY="$DISP_DUAL" xdotool mousemove 100 100
sleep 0.1
DISPLAY="$DISP_DUAL" "$ROOT_DIR/fimenuasm" -m 1 </dev/null >/dev/null 2>&1 &
FM_PID=$!
PIDS+=($FM_PID)
MENU_INFO="$(wait_for_menu "$DISP_DUAL")"
if [[ "$MENU_INFO" =~ 400x300\+1112\+234 ]]; then
    report_pass "Standalone fimenuasm -m 1 centers on Monitor 1 (+1112+234)"
else
    report_fail "Standalone fimenuasm -m 1" "Expected 400x300+1112+234, got: '$MENU_INFO'"
fi
kill "$FM_PID" 2>/dev/null || true
sleep 0.2

# 2d. Standalone fimenuasm -m 0 (mouse on Mon 1) -> +200+150
DISPLAY="$DISP_DUAL" xdotool mousemove 1200 300
sleep 0.1
DISPLAY="$DISP_DUAL" "$ROOT_DIR/fimenuasm" -m 0 </dev/null >/dev/null 2>&1 &
FM_PID=$!
PIDS+=($FM_PID)
MENU_INFO="$(wait_for_menu "$DISP_DUAL")"
if [[ "$MENU_INFO" =~ 400x300\+200\+150 ]]; then
    report_pass "Standalone fimenuasm -m 0 centers on Monitor 0 (+200+150)"
else
    report_fail "Standalone fimenuasm -m 0" "Expected 400x300+200+150, got: '$MENU_INFO'"
fi
kill "$FM_PID" 2>/dev/null || true
sleep 0.2

# 2e. Standalone fimenuasm (no -m) with focused window on WS 1 (Mon 1) and mouse on Mon 0
DISPLAY="$DISP_DUAL" xdotool key alt+1
sleep 0.2
DISPLAY="$DISP_DUAL" xdotool key alt+Return
sleep 0.5
DISPLAY="$DISP_DUAL" xdotool mousemove 100 100
sleep 0.1
DISPLAY="$DISP_DUAL" "$ROOT_DIR/fimenuasm" </dev/null >/dev/null 2>&1 &
FM_PID=$!
PIDS+=($FM_PID)
MENU_INFO="$(wait_for_menu "$DISP_DUAL")"
if [[ "$MENU_INFO" =~ 400x300\+1112\+234 ]]; then
    report_pass "Standalone fimenuasm (no -m) follows focused window on Mon 1 (+1112+234)"
else
    report_fail "Standalone fimenuasm focus-follow" "Expected 400x300+1112+234, got: '$MENU_INFO'"
fi
kill "$FM_PID" 2>/dev/null || true

echo ""
echo "========================================================="
echo "   fimenuasm Position Results: $PASSED / $TOTAL Passed"
echo "========================================================="

[ "$FAILED" -eq 0 ]
