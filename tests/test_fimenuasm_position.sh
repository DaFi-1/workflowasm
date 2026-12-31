#!/usr/bin/env bash
# test_fimenuasm_position.sh - Regression tests for fimenuasm & Alt+d placement:
#   1. Single-monitor centering (catches r11d clobber -> x=20 and >16KB setup reply)
#   2. Alt+q and Escape closing fimenuasm
#   3. Dual-monitor Alt+d on WS 1 (Monitor 1) even when workspace is empty & mouse is on Monitor 0
#   4. Dual-monitor Alt+d on WS 9 (Monitor 0) even when workspace is empty & mouse is on Monitor 1
#   5. Standalone fimenuasm -m 0 / -m 1 and -g x,y,w,h explicit monitor overrides
#   6. Standalone fimenuasm (no -m/-g) prefers focused window's monitor over mouse pointer
#   7. Swapped Xinerama head order (simulating xrandr --primary putting right monitor at head #0):
#      Alt+d and windows must stay aligned on WS 1 (right) and WS 9 (left), never inverted
set -euo pipefail

DISP_SINGLE=":93"
DISP_DUAL=":94"
DISP_SWAP=":92"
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
          /tmp/hp_menu_single.pid /tmp/hp_menu_dual.pid \
          "/tmp/.X11-unix/X${DISP_SWAP#:}" "/tmp/.X11-unix/X${DISP_SWAP#:}-lock" \
          /tmp/hp_menu_dual_l.pid /tmp/hp_menu_dual_r.pid \
          /tmp/hp_menu_swap_l.pid /tmp/hp_menu_swap_r.pid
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
python3 "$SCRIPT_DIR/headless_parent.py" 800 600 >/tmp/hp_menu_dual_l.pid 2>/dev/null &
PIDS+=($!)
python3 "$SCRIPT_DIR/headless_parent.py" 1024 768 >/tmp/hp_menu_dual_r.pid 2>/dev/null &
PIDS+=($!)
sleep 0.2
PWIN2_L="$(head -n 1 /tmp/hp_menu_dual_l.pid 2>/dev/null || true)"
PWIN2_R="$(head -n 1 /tmp/hp_menu_dual_r.pid 2>/dev/null || true)"
if [ -n "$PWIN2_L" ] && [ -n "$PWIN2_R" ]; then
    DISPLAY=:0 Xephyr "$DISP_DUAL" +xinerama -origin 0,0 -parent "$PWIN2_L" -origin 800,0 -parent "$PWIN2_R" -ac -noreset >/dev/null 2>&1 &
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
kill "$WM2" 2>/dev/null || true

# ---------------------------------------------------------
# Part 3: Swapped Xinerama head order (simulates xrandr --primary on right monitor)
#   head #0: 1024x768 @ 800,0 (right / primary)
#   head #1: 800x600  @ 0,0   (left / secondary)
#   fiwmasm normalizes Mon 0 = left (WS 9), Mon 1 = right (WS 1-8) and passes -g x,y,w,h
#   so Alt+d NEVER inverts onto the opposite monitor!
# ---------------------------------------------------------
rm -f "/tmp/.X11-unix/X${DISP_SWAP#:}" "/tmp/.X11-unix/X${DISP_SWAP#:}-lock" \
      /tmp/hp_menu_swap_l.pid /tmp/hp_menu_swap_r.pid
python3 "$SCRIPT_DIR/headless_parent.py" 1024 768 >/tmp/hp_menu_swap_r.pid 2>/dev/null &
PIDS+=($!)
python3 "$SCRIPT_DIR/headless_parent.py" 800 600 >/tmp/hp_menu_swap_l.pid 2>/dev/null &
PIDS+=($!)
sleep 0.2
PWIN3_R="$(head -n 1 /tmp/hp_menu_swap_r.pid 2>/dev/null || true)"
PWIN3_L="$(head -n 1 /tmp/hp_menu_swap_l.pid 2>/dev/null || true)"
if [ -n "$PWIN3_R" ] && [ -n "$PWIN3_L" ]; then
    DISPLAY=:0 Xephyr "$DISP_SWAP" +xinerama -origin 800,0 -parent "$PWIN3_R" -origin 0,0 -parent "$PWIN3_L" -ac -noreset >/dev/null 2>&1 &
else
    Xephyr "$DISP_SWAP" +xinerama -screen 1024x768+800+0 -screen 800x600+0+0 -ac -noreset >/dev/null 2>&1 &
fi
PIDS+=($!)
wait_for_display "$DISP_SWAP"
sleep 0.5

HEAD0_SWAP=$(DISPLAY="$DISP_SWAP" xdpyinfo -ext XINERAMA 2>/dev/null | grep "head #0:" || true)
HEAD1_SWAP=$(DISPLAY="$DISP_SWAP" xdpyinfo -ext XINERAMA 2>/dev/null | grep "head #1:" || true)
if [[ "$HEAD0_SWAP" == *"@ 800,0"* ]] && [[ "$HEAD1_SWAP" == *"@ 0,0"* ]]; then
    report_pass "Swapped Xinerama setup verified (head #0 @ 800,0, head #1 @ 0,0)"
else
    report_fail "Swapped Xinerama setup" "head0='$HEAD0_SWAP' head1='$HEAD1_SWAP'"
    exit 1
fi

PATH="$ROOT_DIR:$PATH" DISPLAY="$DISP_SWAP" ./fiwmasm >/dev/null 2>&1 &
WM3=$!
PIDS+=($WM3)
sleep 0.6

# 3a. Alt+d on WS 1 (right monitor, head #0) must open on right (+1112+234), NOT head #1 (+200+150)
DISPLAY="$DISP_SWAP" xdotool key alt+1
sleep 0.2
DISPLAY="$DISP_SWAP" xdotool mousemove 100 100
sleep 0.1
DISPLAY="$DISP_SWAP" xdotool key alt+d
MENU_INFO="$(wait_for_menu "$DISP_SWAP")"
if [[ "$MENU_INFO" =~ 400x300\+1112\+234 ]]; then
    report_pass "Swapped Xinerama: Alt+d on WS 1 opens on right monitor (+1112+234), not inverted"
else
    report_fail "Swapped Xinerama Alt+d WS 1" "Expected 400x300+1112+234, got: '$MENU_INFO'"
fi
DISPLAY="$DISP_SWAP" xdotool key Escape
sleep 0.3

# 3b. Alt+d on WS 9 (left monitor, head #1) must open on left (+200+150), NOT head #0 (+1112+234)
DISPLAY="$DISP_SWAP" xdotool key alt+9
sleep 0.2
DISPLAY="$DISP_SWAP" xdotool mousemove 1200 300
sleep 0.1
DISPLAY="$DISP_SWAP" xdotool key alt+d
MENU_INFO="$(wait_for_menu "$DISP_SWAP")"
if [[ "$MENU_INFO" =~ 400x300\+200\+150 ]]; then
    report_pass "Swapped Xinerama: Alt+d on WS 9 opens on left monitor (+200+150), not inverted"
else
    report_fail "Swapped Xinerama Alt+d WS 9" "Expected 400x300+200+150, got: '$MENU_INFO'"
fi
DISPLAY="$DISP_SWAP" xdotool key Escape
sleep 0.3

# 3c. Standalone fimenuasm -g 800,0,1024,768 centers on right rect regardless of Xinerama/mouse
DISPLAY="$DISP_SWAP" xdotool mousemove 100 100
sleep 0.1
DISPLAY="$DISP_SWAP" "$ROOT_DIR/fimenuasm" -g 800,0,1024,768 </dev/null >/dev/null 2>&1 &
FM_PID=$!
PIDS+=($FM_PID)
MENU_INFO="$(wait_for_menu "$DISP_SWAP")"
if [[ "$MENU_INFO" =~ 400x300\+1112\+234 ]]; then
    report_pass "Standalone fimenuasm -g 800,0,1024,768 centers at +1112+234"
else
    report_fail "Standalone fimenuasm -g right" "Expected 400x300+1112+234, got: '$MENU_INFO'"
fi
kill "$FM_PID" 2>/dev/null || true
sleep 0.2

# 3d. Standalone fimenuasm -g 0,0,800,600 centers on left rect regardless of Xinerama/mouse
DISPLAY="$DISP_SWAP" xdotool mousemove 1200 300
sleep 0.1
DISPLAY="$DISP_SWAP" "$ROOT_DIR/fimenuasm" -g 0,0,800,600 </dev/null >/dev/null 2>&1 &
FM_PID=$!
PIDS+=($FM_PID)
MENU_INFO="$(wait_for_menu "$DISP_SWAP")"
if [[ "$MENU_INFO" =~ 400x300\+200\+150 ]]; then
    report_pass "Standalone fimenuasm -g 0,0,800,600 centers at +200+150"
else
    report_fail "Standalone fimenuasm -g left" "Expected 400x300+200+150, got: '$MENU_INFO'"
fi
kill "$FM_PID" 2>/dev/null || true
kill "$WM3" 2>/dev/null || true

echo ""
echo "========================================================="
echo "   fimenuasm Position Results: $PASSED / $TOTAL Passed"
echo "========================================================="

[ "$FAILED" -eq 0 ]
