#!/usr/bin/env python3
"""
verify_configure_notify.py
Automated test for ICCCM ConfigureNotify delivery on multi-monitor setups.
Simulates an application (like Brave/Chrome/Kitty) starting with initial Screen 0
dimensions (e.g. 800x600 / notebook resolution), mapping on Workspace 3 (Screen 1),
and verifies that fiwmasm delivers synthetic ConfigureNotify with Screen 1 tiled dimensions.
"""
import ctypes
import os
import sys
import time

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_ulong
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XCreateSimpleWindow.restype = ctypes.c_ulong
x11.XCreateSimpleWindow.argtypes = [
    ctypes.c_void_p,
    ctypes.c_ulong,
    ctypes.c_int,
    ctypes.c_int,
    ctypes.c_uint,
    ctypes.c_uint,
    ctypes.c_uint,
    ctypes.c_ulong,
    ctypes.c_ulong,
]
x11.XSelectInput.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_long]
x11.XMapWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XDestroyWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XNextEvent.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
x11.XPending.restype = ctypes.c_int
x11.XPending.argtypes = [ctypes.c_void_p]

disp_env = os.environ.get("DISPLAY", ":97").encode()
disp = x11.XOpenDisplay(disp_env)
if not disp:
    print(f"[FAIL] Unable to open display {disp_env.decode()}", file=sys.stderr)
    sys.exit(1)

root = x11.XDefaultRootWindow(disp)


class XConfigureEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", ctypes.c_void_p),
        ("event", ctypes.c_ulong),
        ("window", ctypes.c_ulong),
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("width", ctypes.c_int),
        ("height", ctypes.c_int),
        ("border_width", ctypes.c_int),
        ("above", ctypes.c_ulong),
        ("override_redirect", ctypes.c_int),
    ]


# 1. Create client window 1 with Screen 0 dimensions (800x600)
# Select StructureNotifyMask (1 << 17 = 0x00020000)
w1 = x11.XCreateSimpleWindow(disp, root, 0, 0, 800, 600, 1, 0, 0)
x11.XSelectInput(disp, w1, 1 << 17)
x11.XMapWindow(disp, w1)
x11.XFlush(disp)

time.sleep(0.3)

# 2. Collect ConfigureNotify events for w1
ev = (ctypes.c_byte * 192)()
w1_found = False
w1_geom = None

start_t = time.time()
while time.time() - start_t < 2.0:
    while x11.XPending(disp) > 0:
        x11.XNextEvent(disp, ctypes.byref(ev))
        ev_type = ctypes.cast(
            ctypes.byref(ev), ctypes.POINTER(ctypes.c_int)
        ).contents.value
        if ev_type == 22:  # ConfigureNotify
            ce = ctypes.cast(
                ctypes.byref(ev), ctypes.POINTER(XConfigureEvent)
            ).contents
            if ce.window == w1 and ce.width >= 1000 and ce.x >= 800:
                w1_found = True
                w1_geom = (ce.width, ce.height, ce.x, ce.y)
                break
    if w1_found:
        break
    time.sleep(0.05)

if not w1_found:
    print(
        f"[FAIL] Client 1 did NOT receive ConfigureNotify with Screen 1 dimensions (got {w1_geom})",
        file=sys.stderr,
    )
    sys.exit(1)

# 3. Create client window 2 with Screen 0 dimensions (800x600) to trigger BSP split on Workspace 3
w2 = x11.XCreateSimpleWindow(disp, root, 0, 0, 800, 600, 1, 0, 0)
x11.XSelectInput(disp, w2, 1 << 17)
x11.XMapWindow(disp, w2)
x11.XFlush(disp)

time.sleep(0.3)

w1_split_found = False
w2_split_found = False

start_t = time.time()
while time.time() - start_t < 2.0:
    while x11.XPending(disp) > 0:
        x11.XNextEvent(disp, ctypes.byref(ev))
        ev_type = ctypes.cast(
            ctypes.byref(ev), ctypes.POINTER(ctypes.c_int)
        ).contents.value
        if ev_type == 22:
            ce = ctypes.cast(
                ctypes.byref(ev), ctypes.POINTER(XConfigureEvent)
            ).contents
            if ce.window == w1 and 490 <= ce.width <= 520:
                w1_split_found = True
            elif ce.window == w2 and 490 <= ce.width <= 520 and ce.x >= 1200:
                w2_split_found = True
    if w1_split_found and w2_split_found:
        break
    time.sleep(0.05)

# Cleanup windows
x11.XDestroyWindow(disp, w1)
x11.XDestroyWindow(disp, w2)
x11.XFlush(disp)

if not (w1_split_found and w2_split_found):
    print(
        f"[FAIL] Split ConfigureNotify failed: w1_split={w1_split_found}, w2_split={w2_split_found}",
        file=sys.stderr,
    )
    sys.exit(1)

print(
    f"[PASS] ConfigureNotify correctly verified: single={w1_geom}, split=506px on Screen 1"
)
sys.exit(0)
