/*
 * fiwm_poc.s - Pure x86_64 Assembly Dual-Monitor & 9-Workspace Window Manager
 *
 * Capabilities:
 * - 9 Workspaces: Switch with Alt+1..9, Move window with Alt+Shift+1..9
 * - Dual Monitor Autodetection via X11 Xinerama wire protocol extension:
 *   * If 2 monitors detected: Monitor 0 hosts WS 1-8, Monitor 1 hosts WS 9
 *   * If 1 monitor: Hosts all WS 1-9
 * - Independent BSP Trees: Each of the 9 workspaces maintains its own
 *   independent hierarchical BSP tree!
 * - Hiding / Showing: Switching workspaces cleanly unmaps old windows
 *   and maps / arranges windows belonging to the newly active workspace.
 * - Targeted Splits: Alt+b (Vertical) and Alt+v (Horizontal)
 * - Shortcuts:
 *   * Alt+1..9: Focus workspace 1 to 9
 *   * Alt+Shift+1..9: Move focused window to workspace 1 to 9
 *   * Alt+w / Alt+Enter: Spawn terminal (fiftasm)
 *   * Alt+d: Spawn menu (nviciod.sh / dmenu)
 *   * Alt+q: Kill active window
 *   * Alt+Shift+q: Cleanly exit WM
 *   * Alt+f: Fullscreen active window
 *   * Alt+j / Alt+k: Focus cycle
 *
 * Zero C, zero libc, pure x86_64 assembly (~4 KB binary!).
 */

.global _start
.intel_syntax noprefix

.equ SYS_READ,    0
.equ SYS_WRITE,   1
.equ SYS_CLOSE,   3
.equ SYS_POLL,    7
.equ SYS_FORK,    57
.equ SYS_VFORK,   58
.equ SYS_EXECVE,  59
.equ SYS_EXIT,    60
.equ SYS_WAIT4,   61
.equ SYS_SOCKET,  41
.equ SYS_CONNECT, 42

.equ AF_UNIX,     1
.equ SOCK_STREAM, 1

.equ WORKSPACE_COUNT, 9
.equ MAX_MONITORS,    2
/*
 * Layout / spacing configuration (all values in pixels unless noted).
 * Change these to restyle the WM; every use below is derived from them.
 */
.equ GAP_OUTER,       4             /* monitor edge -> windows (left, right, bottom) */
.equ GAP_INNER,       4             /* between two tiled windows (keep EVEN) */
.equ GAP_BAR,         4             /* bar bottom -> first window row */
.equ BAR_TOP,         4             /* monitor top -> bar */
.equ BAR_HEIGHT,      18
.equ BORDER_PX,       1             /* window border width (tiled, floating, menu) */
.equ BAR_PAD,         10            /* bar padding left/right of the digits (keep EVEN) */
.equ BAR_SLOT_W,      24            /* horizontal pitch between workspace digits (keep EVEN) */
.equ BAR_DIGIT_W,     8             /* width reserved for one digit glyph */
.equ MENU_W,          400           /* Alt+d launcher size */
.equ MENU_H,          300
.equ FLOAT_PCT_Q16,   39322         /* floating window size: 0.60 * 65536 */
.equ BORDER_ACTIVE,   0x005577
.equ BORDER_INACTIVE, 0x2D2D2D
.equ BAR_ACTIVE_FG,   0xFFFFFF
.equ BAR_INACTIVE_FG, 0x808080
.equ BG_COLOR,        0x000000

/* Wallpaper image path (applied on startup via `feh --no-fehbg --bg-fill`) */
.macro WALLPAPER_PATH
    .ascii "$HOME/dotfiles/wallpapers/1401646.png"
.endm

/*
 * Ultra-Compact Node Structure (16 bytes aligned - 4 nodes per L1 cache line!):
 * offset 0:  dword client_win (if leaf) OR 0 (if internal split / free node) [4 bytes]
 * offset 4:  byte  packed_info: (history << 7) | (ws_idx << 1) | split_type  [1 byte]
 *                  - bit 0:    split_type (0 = vertical, 1 = horizontal)
 *                  - bits 1-4: ws_idx (0..8)
 *                  - bit 7:    last-focused child history (0 = first, 1 = second)
 * offset 5:  byte  flags (per window):                                       [1 byte]
 *                  - bit 0 (1):  fullscreen
 *                  - bit 1 (2):  on_screen (cached geometry active on display)
 *                  - bit 2 (4):  wm_del_known (WM_PROTOCOLS cached)
 *                  - bit 3 (8):  wm_del_yes (supports WM_DELETE_WINDOW)
 *                  - bit 5 (32): floating
 * offset 6:  byte  parent (1-based index 1..64, 0 = NULL)                    [1 byte]
 * offset 7:  byte  first_child / free_next (1-based index 1..64, 0 = NULL)   [1 byte]
 * offset 8:  union {                                                         [8 bytes]
 *              byte  second_child (internal split node, 1..64)
 *              int16 geom[4]      (leaf cached [x, y, w, h] packed for X11)
 *            }
 *
 * Bit-Packed Hardware State Register ebp (Zero RAM!):
 * - bit 0:      (unused: fullscreen is per window in NODE_FLAGS)
 * - bits 1-2:   next_split_sel (0 = auto, 1 = Vertical, 2 = Horizontal)
 * - bit 3:      is_dual_mon    (0 = 1 monitor, 1 = 2 monitors)
 * - bit 4:      disp_found     (0 = no DISPLAY in env, 1 = found)
 * - bits 8-16:  ws_dirty_mask  (bit 8+ws = 1 when workspace layout changed)
 * - bits 17-25: ws_flagged_mask (bit 17+ws = 1 when workspace may hold float/fullscreen)
 */
.equ NODE_WIN,     0
.equ NODE_INFO,    4
.equ NODE_FLAGS,   5
.equ NODE_PARENT,  6
.equ NODE_FIRST,   7
.equ NODE_SECOND,  8
.equ NODE_GEOM,    8
.equ NODE_SIZE,    16

.equ FLAG_FULLSCREEN, 1
.equ FLAG_ONSCREEN,   2
.equ FLAG_DEL_KNOWN,  4
.equ FLAG_DEL_YES,    8
.equ FLAG_FLOATING,   32
.equ FLAG_PRESENT,    33

.text
_start:
    xor r14d, r14d              /* r14 = permanent zero-RAM cur_ws (0..8) */
    xor ebp, ebp                /* bpl = permanent 8-bit bitwise state register (Zero RAM!) */
    mov r8, [rsp]               /* argc */
    lea r9, [rsp + 8*r8 + 16]   /* r9 = envp */
    mov [rip + saved_envp], r9

    /* Auto-reap exited children in kernel (SIGCHLD=17 -> SIG_IGN=1): zero zombies, zero wait4! */
    mov byte ptr [rip + in_buf], 1
    push 13                     /* SYS_RT_SIGACTION */
    pop rax
    push 17                     /* SIGCHLD */
    pop rdi
    mov esi, offset in_buf
    xor edx, edx
    push 8
    pop r10
    syscall

    mov r11, 0x3d59414c50534944  /* "DISPLAY=" (hoisted once outside loop) */
    mov r13, 0x524f4c4f435f534c  /* "LS_COLOR" */
    mov rsi, r9                  /* envp read cursor */
    mov rbx, r9                  /* envp write cursor */
    mov rdi, [rsi]               /* compacted string write cursor */
    xor r12d, r12d               /* original env_end tracker */

find_display:
    mov r10, [rsi]
    test r10, r10
    jz display_done
    add rsi, 8

    /* Strip multi-KB shell-only bloat (LS_COLORS=..., FPATH=...) to reclaim stack RSS */
    cmp [r10], r13
    je skip_env_str
    cmp dword ptr [r10], 0x54415046 /* "FPAT" */
    jne keep_env_str
    cmp word ptr [r10 + 4], 0x3d48  /* "H=" */
    je skip_env_str

keep_env_str:
    mov rdx, r10
    cmp r10, rdi
    jb no_compact_str
    mov rdx, rdi
2:  mov al, [r10]
    mov [rdi], al
    inc r10
    inc rdi
    test al, al
    jnz 2b
    cmp r10, r12
    cmova r12, r10
    jmp inspect_kept_env

no_compact_str:
    mov rdi, -1
inspect_kept_env:
    mov [rbx], rdx
    add rbx, 8

    cmp byte ptr [rdx + 4], '='
    jne 2f
    cmp dword ptr [rdx], 0x48544150 /* "PATH" */
    jne 1f
    lea rax, [rdx + 5]
    mov [rip + saved_path], rax
    jmp find_display
1:  cmp dword ptr [rdx], 0x454d4f48 /* "HOME" */
    jne 2f
    lea rax, [rdx + 5]
    mov [rip + saved_home], rax
    jmp find_display
2:
    cmp [rdx], r11
    jne find_display

    lea rcx, [rdx + 8]
    cmp byte ptr [rcx], ':'
    jne find_display
    or bpl, 16                  /* set bit 4 (disp_found = 1) */
    inc rcx

    mov r8d, offset sock_path_num
copy_disp:
    mov al, [rcx]
    test al, al
    jz find_display
    cmp al, '.'
    je find_display
    mov [r8], al
    inc r8
    inc rcx
    jmp copy_disp

skip_env_str:
3:  mov al, [r10]
    inc r10
    test al, al
    jnz 3b
    cmp r10, r12
    cmova r12, r10
    jmp find_display

display_done:
    mov qword ptr [rbx], 0
    test rdi, rdi
    jle check_tty_env
    add rdi, 0xFFF
    and rdi, -4096
    add r12, 0xFFF
    and r12, -4096
    sub r12, rdi
    jbe check_tty_env
    mov rsi, r12
    push 28                     /* SYS_MADVISE */
    pop rax
    push 4                      /* MADV_DONTNEED */
    pop rdx
    syscall

check_tty_env:
    /* No DISPLAY in the environment (TTY login): give children DISPLAY=:0,
       otherwise st & co. cannot connect to the X server we talk to. */
    test bpl, 16                /* check bit 4 (disp_found) */
    jnz env_ok
    mov rsi, [rip + saved_envp]
    mov edi, offset env_buf
    mov ecx, 17
env_copy:
    mov rax, [rsi]
    test rax, rax
    jz env_copied
    mov [rdi], rax
    add rsi, 8
    add rdi, 8
    dec ecx
    jnz env_copy
env_copied:
    mov eax, offset disp_env_str
    mov [rdi], rax
    mov qword ptr [rdi + 8], 0
    mov eax, offset env_buf
    mov [rip + saved_envp], rax
env_ok:
    xor r12d, r12d              /* r12d = connect attempts (0 = Xorg not spawned) */

do_connect:
    /* 1. sys_socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0) */
    push SYS_SOCKET
    pop rax
    push AF_UNIX
    pop rdi
    mov esi, 0x80001            /* SOCK_STREAM (1) | SOCK_CLOEXEC (0x80000) */
    xor edx, edx
    syscall
    test eax, eax
    js exit_fail
    mov r13d, eax               /* r13d = permanent zero-RAM socket fd! */

    /* 2. sys_connect(sock_fd, &sock_addr, sizeof(sock_addr)) */
    mov al, SYS_CONNECT         /* upper bits of eax are 0 after socket fd < 256! */
    mov edi, r13d
    mov esi, offset sock_addr
    mov dl, 22                  /* AF_UNIX(2) + "/tmp/.X11-unix/X"(16) + "0\0\0\0"(4); edx was 0 */
    syscall
    test eax, eax
    jns connected_ok

    /* Connect failed: close the socket (rdi already == r13d!) */
    push SYS_CLOSE
    pop rax
    syscall

    /* Autostart: only for display ":0" and only once */
    test r12d, r12d
    jnz retry_wait
    cmp byte ptr [rip + sock_path_num], '0'
    jne exit_fail
    cmp byte ptr [rip + sock_path_num + 1], 0
    jne exit_fail
    call start_xorg
    test rax, rax
    jle exit_fail
    mov [rip + xorg_pid], rax
    mov r12d, 1

retry_wait:
    cmp r12d, 151               /* up to 150 retries x 20ms = 3s */
    jg exit_fail
    inc r12d
    push SYS_POLL               /* poll(NULL, 0, 20): sleep 20ms */
    pop rax
    xor edi, edi
    xor esi, esi
    push 20
    pop rdx
    syscall
    jmp do_connect

connected_ok:
    /* 3. Send X11 Setup Request (12 bytes) - eax == 0 and rdi == r13d from connect! */
    mov al, SYS_WRITE
    mov esi, offset x11_setup_req
    mov dl, 12                  /* edx was 110 (< 256), so upper 24 bits are 0! */
    syscall

    /* 4. Read X11 Setup Reply directly into in_buf (up to 1024 bytes in ONE syscall!) */
    xor eax, eax                /* SYS_READ = 0 */
    mov esi, offset in_buf
    mov edx, 1024
    syscall
    test eax, eax
    jle exit_fail
    cmp byte ptr [rip + in_buf], 1
    jne exit_fail

    /* Calculate remaining bytes: total = 8 + (additional_data_len * 4) */
    movzx ebx, word ptr [rip + in_buf + 6]
    shl ebx, 2
    add ebx, 8
    sub ebx, eax                /* ebx = total remaining bytes to drain */

    /* If first read only got the 8-byte xConnSetupPrefix, read body into in_buf + rax */
    cmp eax, 64
    jge 1f
    lea esi, [in_buf + rax]
    mov edx, 1016
    xor eax, eax                /* SYS_READ = 0 */
    syscall
    sub ebx, eax
1:
    /* Parse Screen Info directly from unified in_buf:
       - Header (8) + Fixed Body (32) = 40 bytes base.
       - vendor_len is at [rip + in_buf + 24]
       - num_formats is at [rip + in_buf + 29]
     */
    movzx eax, word ptr [rip + in_buf + 24]   /* vendor_len */
    add eax, 3
    and eax, -4
    add eax, 40
    movzx edx, byte ptr [rip + in_buf + 29]   /* num_formats */
    shl edx, 3
    add eax, edx                        /* screen_offset */

    mov edx, [in_buf + rax]
    mov [rip + root_win], edx

    movzx edx, word ptr [in_buf + rax + 20]
    mov [rip + mon_geom + 8], edx
    movzx edx, word ptr [in_buf + rax + 22]
    mov [rip + mon_geom + 12], edx

    /* Extract resource_id_base (at [rip + in_buf + 12]) */
    mov edx, [rip + in_buf + 12]
    mov [rip + bar_win + 0], edx
    inc edx
    mov [rip + bar_win + 4], edx
    inc edx
    mov [rip + bar_gc], edx

    /* Drain all remaining setup reply bytes in 1024-byte bursts */
drain_setup_loop:
    test ebx, ebx
    jle setup_drained
    mov edx, 1024
    xor eax, eax                /* SYS_READ = 0 */
    mov esi, offset in_buf
    syscall
    test eax, eax
    jle setup_drained
    sub ebx, eax
    jmp drain_setup_loop

setup_drained:
    /* Detect Dual Monitor (Xinerama) while running autostart concurrently with reply wait */
    call detect_monitors

    /* Create and map top status bar + SelectInput on root + Grab all 72 keys in ONE batched syscall! */
    call init_bar

event_loop:
    /* Check if event_queue still has buffered events */
    mov ecx, [rip + ev_q_head]
    cmp ecx, [rip + ev_q_tail]
    jl ev_pop_buffered

    /* Coalesced I/O Flush: send all pending X11 commands before blocking on sys_read */
    call flush_out_buf

    /* Buffer is empty, read next chunk of events (up to 16 events = 512 bytes) */
    xor eax, eax                /* SYS_READ = 0 (2 bytes!) */
    mov edi, r13d
    mov esi, offset event_queue
    mov edx, 512
    syscall

    test eax, eax
    jle exit_clean

    /* Initialize queue head = 0 (ecx), tail = bytes read (eax) */
    xor ecx, ecx
    mov [rip + ev_q_tail], eax

ev_pop_buffered:
    /* Capacity safety check: flush if out_buf > 1520 bytes to guarantee >=160 B headroom */
    cmp r15d, offset out_buf + 1520
    jb 1f
    push rcx
    call flush_out_buf
    pop rcx
1:
    /* Zero-Copy Event Dispatch: read directly from [event_queue + rcx] in rsi! */
    lea eax, [rcx + 32]
    mov [rip + ev_q_head], eax
    lea rsi, [event_queue + rcx]

    movzx eax, byte ptr [rsi]
    and eax, 0x7F

    /* Direct O(1) 16-bit Relative Jump Table Dispatch (High Density, Cache Line Aligned) */
    cmp eax, 23
    ja event_loop
    mov edx, offset event_disp_base
    movsx rax, word ptr [event_jump_table + rax*2]
    add rdx, rax
    jmp rdx

.align 2
event_jump_table:
    .short event_loop - event_disp_base         /* 0: Error */
    .short event_loop - event_disp_base         /* 1: Reply */
    .short handle_key - event_disp_base         /* 2: KeyPress */
    .short event_loop - event_disp_base         /* 3: KeyRelease */
    .short handle_btn_press - event_disp_base   /* 4: ButtonPress */
    .short handle_btn_release - event_disp_base /* 5: ButtonRelease */
    .short handle_motion - event_disp_base      /* 6: MotionNotify */
    .short handle_enter - event_disp_base       /* 7: EnterNotify */
    .short event_loop - event_disp_base         /* 8: LeaveNotify */
    .short event_loop - event_disp_base         /* 9: FocusIn */
    .short event_loop - event_disp_base         /* 10: FocusOut */
    .short event_loop - event_disp_base         /* 11: KeymapNotify */
    .short handle_expose - event_disp_base      /* 12: Expose */
    .short event_loop - event_disp_base         /* 13: GraphicsExpose */
    .short event_loop - event_disp_base         /* 14: NoExpose */
    .short event_loop - event_disp_base         /* 15: VisibilityNotify */
    .short event_loop - event_disp_base         /* 16: CreateNotify */
    .short handle_unmap - event_disp_base       /* 17: DestroyNotify */
    .short handle_unmap - event_disp_base       /* 18: UnmapNotify */
    .short event_loop - event_disp_base         /* 19: MapNotify */
    .short handle_map - event_disp_base         /* 20: MapRequest */
    .short event_loop - event_disp_base         /* 21: ReparentNotify */
    .short event_loop - event_disp_base         /* 22: ConfigureNotify */
    .short handle_config_req - event_disp_base  /* 23: ConfigureRequest */
event_disp_base:

handle_config_req:
    mov esi, [rsi + 8]          /* window ID from ConfigureRequest */
    call bsp_find_win_global
    test rax, rax
    jz event_loop
    cmp ecx, r14d
    jne event_loop
    /* O(1) ICCCM §4.1.5 response directly from cached leaf NODE_GEOM:
       zero BSP tree walk, zero redundant ConfigureWindow, zero neighbor wakeups! */
    mov edx, [rax + NODE_WIN]
    mov r9, [rax + NODE_GEOM]
    mov ecx, BORDER_PX
    xor esi, esi
    test byte ptr [rax + NODE_FLAGS], FLAG_FULLSCREEN
    cmovnz ecx, esi
    call emit_synth_configure_notify
    jmp event_loop

handle_btn_press:
    /*
     * ButtonPress Event:
     * [rsi + 1]: detail (button: 1 = Left, 3 = Right)
     * [rsi + 12]: event window (root_win via root grab)
     * [rsi + 16]: child window (clicked client window under pointer)
     * [rsi + 20]: rootX (INT16)
     * [rsi + 22]: rootY (INT16)
     */
    mov edx, [rsi + 16]                 /* child window (when grabbed on root_win) */
    test edx, edx
    jnz 1f
    mov edx, [rsi + 12]                 /* fallback: event window */
    test edx, edx
    jz event_loop
1:
    /* Read click position before ANY function call! */
    movsx ecx, word ptr [rsi + 20]      /* rootX */
    movsx r8d, word ptr [rsi + 22]      /* rootY */
    movzx eax, byte ptr [rsi + 1]       /* button */

    /* Save initial click coordinates (drag_win armed only for floating leaves) */
    mov qword ptr [rip + drag_win], 0   /* clears drag_win + adjacent drag_node */
    mov [rip + drag_btn], eax
    shl r8, 32
    mov ecx, ecx
    or rcx, r8
    mov [rip + drag_off_x], rcx         /* stores drag_off_x + drag_off_y */
    mov [rip + drag_start_x], rcx       /* stores drag_start_x + drag_start_y */
    mov qword ptr [rip + drag_last_coords], -1

    /* Find window in active workspace BSP tree via O(1) global lookup */
    push rdx
    mov esi, edx
    call bsp_find_win_global
    pop rdx
    test rax, rax
    jz event_loop                       /* Not a managed window */
    cmp ecx, r14d
    jne event_loop                      /* Not in active workspace */

    /* Update focus to clicked window and paint active borders */
    push rax
    push rdx
    mov rdi, rax
    mov esi, r14d
    call activate_node_focus
    pop rdx
    pop r10

    /* Block mouse drag/resize on tiled/fullscreen windows (only floating FLAG_FLOATING) */
    test byte ptr [r10 + NODE_FLAGS], FLAG_FLOATING
    jz event_loop

    mov [rip + drag_win], edx
    mov [rip + drag_node], r10d

    /* X_RaiseWindow (ConfigureWindow, stack mode = Above) (16 bytes, batched!) */
    mov rax, rdx
    shl rax, 32
    or rax, (4 << 16) | 12              /* Opcode 12, len = 4 words */
    mov [r15 + 0], rax
    mov qword ptr [r15 + 8], 64         /* CWStackMode = Above */
    add r15, 16

    /* Unpack cached int16 [x, y, w, h] -> int32 xmm0; subtract [x, y] from drag_off and store [w, h] */
    movq xmm1, [r10 + NODE_GEOM]
    call unpack_i16x4
    movq xmm1, [rip + drag_off_x]
    psubd xmm1, xmm0
    movq [rip + drag_off_x], xmm1
    movhps [rip + drag_orig_w], xmm0

    jmp event_loop

handle_motion:
    /*
     * MotionNotify during drag:
     * [rsi + 20]: rootX (INT16)
     * [rsi + 22]: rootY (INT16)
     */
    mov edx, [rip + drag_win]
    test edx, edx
    jz event_loop

    /* Event Coalescing: compress consecutive MotionNotify events */
    mov eax, [rip + ev_q_head]
    mov ecx, [rip + ev_q_tail]
motion_coalesce_loop:
    cmp eax, ecx
    jge motion_process
    movzx r11d, byte ptr [event_queue + rax]
    and r11b, 0x7F
    cmp r11b, 6
    jne motion_process
    lea rsi, [event_queue + rax]
    add eax, 32
    jmp motion_coalesce_loop

motion_process:
    mov [rip + ev_q_head], eax
    movsx ecx, word ptr [rsi + 20]      /* current rootX */
    movsx r8d, word ptr [rsi + 22]      /* current rootY */

    cmp dword ptr [rip + drag_btn], 3         /* Button 3 = Resize */
    je motion_resize

    /* Button 1 = Move: direct algebraic offset (new_x = cur_x - eventX) */
    mov eax, ecx
    sub eax, [rip + drag_off_x]               /* new_x */
    mov esi, r8d
    sub esi, [rip + drag_off_y]               /* new_y */
    mov r9d, 3                          /* CWX | CWY = 3 */
    jmp motion_emit

motion_resize:
    /* Branchless Clamping: MAX(50, orig + delta) via cmovl */
    mov r10d, 50
    mov eax, ecx
    sub eax, [rip + drag_start_x]
    add eax, [rip + drag_orig_w]
    cmp eax, 50
    cmovl eax, r10d

    mov esi, r8d
    sub esi, [rip + drag_start_y]
    add esi, [rip + drag_orig_h]
    cmp esi, 50
    cmovl esi, r10d
    mov r9d, 12                         /* CWWidth | CWHeight = 12 */

motion_emit:
    /* Zero-Delta Motion Filter: drop redundant rendering frames (64-bit check) */
    shl rsi, 32
    mov eax, eax                        /* clear upper 32 bits of rax */
    or rax, rsi                         /* rax = (val2 << 32) | val1 */
    cmp rax, [rip + drag_last_coords]
    je event_loop                       /* Exact duplicate frame: skip syscall & Xorg repaint! */
    mov [rip + drag_last_coords], rax

    /* Persist floating move/resize int16 geometry in leaf node's NODE_GEOM */
    mov r10d, [rip + drag_node]
    test r10d, r10d
    jz 1f
    mov r11, rax
    shr r11, 32
    cmp r9d, 3
    je 2f
    add r10, 4
2:  mov [r10 + NODE_GEOM + 0], ax
    mov [r10 + NODE_GEOM + 2], r11w
1:

    /* Precalculate 64-bit header + win_id */
    mov r8, rdx
    shl r8, 32
    or r8, (5 << 16) | 12               /* Opcode 12, len = 5 words */
    mov [r15 + 0], r8

    /* Naturally aligned stores: 64-bit aligned at offset 8, 32-bit aligned at offset 16 */
    mov ecx, eax                        /* ecx = val1 */
    shl rcx, 32
    or rcx, r9                          /* mask (3 or 12) */
    mov [r15 + 8], rcx                  /* 8-byte aligned store: mask + val1 */
    shr rax, 32                         /* eax = val2 */
    mov [r15 + 16], eax                 /* 4-byte aligned store: val2 */
    add r15, 20
    jmp event_loop

handle_btn_release:
    mov qword ptr [rip + drag_win], 0   /* clears drag_win + adjacent drag_node */
    mov qword ptr [rip + drag_last_coords], -1
    jmp event_loop

handle_enter:
    /*
     * EnterNotify (Focus follows mouse):
     * [rsi + 1]: detail (2 = NotifyInferior)
     * [rsi + 12]: event window (uint32)
     * [rsi + 30]: mode (0 = NotifyNormal, 1 = NotifyGrab, 2 = NotifyUngrab, 3 = NotifyWhileGrabbed)
     */
    cmp byte ptr [rsi + 30], 0  /* mode == NotifyNormal */
    jne event_loop
    cmp byte ptr [rsi + 1], 2   /* detail != NotifyInferior */
    je event_loop

    mov edx, [rsi + 12]         /* edx = event window */
    test edx, edx
    jz event_loop

    /* Find leaf node with this window in active workspace via O(1) global lookup */
    mov esi, edx
    call bsp_find_win_global
    test rax, rax
    jz event_loop               /* Window not in active workspace BSP tree */
    cmp ecx, r14d
    jne event_loop              /* Window not in active workspace */

    /* Check if already focused */
    cmp eax, [bsp_focuses + 4*r14]
    je event_loop               /* Already focused */

    /* Update focus */
    mov rdi, rax
    mov esi, r14d
    call activate_node_focus
    jmp event_loop

handle_expose:
    mov edx, [rsi + 4]          /* drawable/window */
    sub edx, [rip + bar_win + 0]
    cmp edx, 1
    ja event_loop
    mov edi, edx                /* edi = 0 (Monitor 0) or 1 (Monitor 1) */

check_expose_count:
    /*
     * Frame Optimization: Expose Compacting
     * In X11 wire protocol, bytes 16-17 of Expose event is `count` (uint16_t).
     * `count` indicates how many more Expose events for this window are queued.
     * If count > 0, discard intermediate frames and wait for count == 0!
     */
    movzx eax, word ptr [rsi + 16]
    test eax, eax
    jnz event_loop              /* More expose events incoming, don't redraw yet! */

    call draw_mon_bar
    jmp event_loop

/*
 * =========================================================================
 * KEY EVENT HANDLERS
 * =========================================================================
 */
handle_key:
    movzx ecx, byte ptr [rsi + 1]   /* keycode */
    movzx edx, word ptr [rsi + 28]  /* state/modifiers */

    /* O(1) 16-bit Relative Keycode Jump Table Dispatch (High Density, Cache Line Aligned) */
    sub ecx, 10
    cmp ecx, 55
    ja event_loop
    mov r11d, offset key_disp_base
    movsx rax, word ptr [key_jump_table + rcx*2]
    add r11, rax
    jmp r11

.align 2
key_jump_table:
    .short key_ws_dispatch - key_disp_base   /* 0:  kc 10 (Alt+1) */
    .short key_ws_dispatch - key_disp_base   /* 1:  kc 11 (Alt+2) */
    .short key_ws_dispatch - key_disp_base   /* 2:  kc 12 (Alt+3) */
    .short key_ws_dispatch - key_disp_base   /* 3:  kc 13 (Alt+4) */
    .short key_ws_dispatch - key_disp_base   /* 4:  kc 14 (Alt+5) */
    .short key_ws_dispatch - key_disp_base   /* 5:  kc 15 (Alt+6) */
    .short key_ws_dispatch - key_disp_base   /* 6:  kc 16 (Alt+7) */
    .short key_ws_dispatch - key_disp_base   /* 7:  kc 17 (Alt+8) */
    .short key_ws_dispatch - key_disp_base   /* 8:  kc 18 (Alt+9) */
    .short event_loop - key_disp_base        /* 9:  kc 19 */
    .short event_loop - key_disp_base        /* 10: kc 20 */
    .short event_loop - key_disp_base        /* 11: kc 21 */
    .short event_loop - key_disp_base        /* 12: kc 22 */
    .short event_loop - key_disp_base        /* 13: kc 23 */
    .short key_q - key_disp_base             /* 14: kc 24 (Alt+q / Alt+Shift+q) */
    .short key_term - key_disp_base          /* 15: kc 25 (Alt+w) */
    .short event_loop - key_disp_base        /* 16: kc 26 */
    .short event_loop - key_disp_base        /* 17: kc 27 */
    .short event_loop - key_disp_base        /* 18: kc 28 */
    .short event_loop - key_disp_base        /* 19: kc 29 */
    .short event_loop - key_disp_base        /* 20: kc 30 */
    .short event_loop - key_disp_base        /* 21: kc 31 */
    .short event_loop - key_disp_base        /* 22: kc 32 */
    .short event_loop - key_disp_base        /* 23: kc 33 */
    .short event_loop - key_disp_base        /* 24: kc 34 */
    .short event_loop - key_disp_base        /* 25: kc 35 */
    .short key_term - key_disp_base          /* 26: kc 36 (Alt+Return) */
    .short event_loop - key_disp_base        /* 27: kc 37 */
    .short key_ws_prev - key_disp_base       /* 28: kc 38 (Alt+a) */
    .short key_ws_next - key_disp_base       /* 29: kc 39 (Alt+s) */
    .short key_menu - key_disp_base          /* 30: kc 40 (Alt+d) */
    .short key_f - key_disp_base             /* 31: kc 41 (Alt+f / Alt+Shift+f) */
    .short event_loop - key_disp_base        /* 32: kc 42 */
    .short key_hjkl_disp - key_disp_base     /* 33: kc 43 (Alt+h) */
    .short key_hjkl_disp - key_disp_base     /* 34: kc 44 (Alt+j) */
    .short key_hjkl_disp - key_disp_base     /* 35: kc 45 (Alt+k) */
    .short key_hjkl_disp - key_disp_base     /* 36: kc 46 (Alt+l) */
    .short event_loop - key_disp_base        /* 37: kc 47 */
    .short event_loop - key_disp_base        /* 38: kc 48 */
    .short event_loop - key_disp_base        /* 39: kc 49 */
    .short event_loop - key_disp_base        /* 40: kc 50 */
    .short event_loop - key_disp_base        /* 41: kc 51 */
    .short event_loop - key_disp_base        /* 42: kc 52 */
    .short event_loop - key_disp_base        /* 43: kc 53 */
    .short event_loop - key_disp_base        /* 44: kc 54 */
    .short key_split_h - key_disp_base       /* 45: kc 55 (Alt+v) */
    .short key_split_v - key_disp_base       /* 46: kc 56 (Alt+b) */
    .short event_loop - key_disp_base        /* 47: kc 57 */
    .short event_loop - key_disp_base        /* 48: kc 58 */
    .short event_loop - key_disp_base        /* 49: kc 59 */
    .short event_loop - key_disp_base        /* 50: kc 60 */
    .short event_loop - key_disp_base        /* 51: kc 61 */
    .short event_loop - key_disp_base        /* 52: kc 62 */
    .short event_loop - key_disp_base        /* 53: kc 63 */
    .short event_loop - key_disp_base        /* 54: kc 64 */
    .short key_floating - key_disp_base      /* 55: kc 65 (Alt+Space) */
key_disp_base:

key_ws_dispatch:
    mov edi, ecx
    mov eax, offset focus_workspace
    mov r10d, offset move_window_to_workspace
    test edx, 1
    cmovnz rax, r10
    call rax
    jmp event_loop

key_q:
    test edx, 1                 /* ShiftMask = 1 */
    jnz exit_clean              /* Alt+Shift+q: Quit WM */
    jmp key_kill                /* Alt+q: Kill Active Window */

key_f:
    mov r10d, 1                 /* 1 = is_fullscreen */
    mov eax, 32                 /* 32 = is_floating */
    test edx, 1                 /* Shift pressed? */
    cmovnz r10d, eax
    jmp toggle_win_presentation

/*
 * key_hjkl_disp:
 * Unified 2D Spatial Engine (Frameless, Zero Stack):
 * Fuses directional focus (Alt+HJKL) and directional window swap (Alt+Shift+HJKL).
 */
key_hjkl_disp:
    mov r10d, edx               /* r10d = state/modifiers */
    and r10d, 1                 /* bit 0 = ShiftMask */

    call get_active_leaf
    jz event_loop
    mov rbx, rax                /* rbx = current focused leaf (callee-saved) */
    mov rdi, rax

    /* Inlined branchless direction decoder: ecx was keycode - 10 (33..36) */
    sub ecx, 33                 /* ecx = 0..3 (h, j, k, l) */
    mov edx, ecx
    and edx, 1                  /* dir: 0(h)->0, 1(j)->1, 2(k)->0, 3(l)->1 */
    shr ecx, 1
    xor ecx, edx                /* orient: h->0, j->1, k->1, l->0 */
    mov esi, ecx

    call bsp_node_in_direction  /* rax = neighbor leaf node */
    test rax, rax
    jz event_loop               /* No neighbor in that direction */
    mov r12, rax                /* r12 = target neighbor leaf node (callee-saved) */

    test r10d, r10d             /* Shift pressed? */
    jz hjkl_apply_focus         /* Alt+HJKL: navigate focus only */

    /* Alt+Shift+HJKL: Swap window IDs between rbx and r12 */
    mov r8d, [rbx + NODE_WIN]   /* r8d = current active window */
    mov r9d, [r12 + NODE_WIN]   /* r9d = neighbor window */
    mov [rbx + NODE_WIN], r9d
    mov [r12 + NODE_WIN], r8d   /* r12 now holds the active window */
    mov al, [rbx + NODE_FLAGS]  /* presentation & cached flags travel with window */
    mov cl, [r12 + NODE_FLAGS]
    and al, ~FLAG_ONSCREEN      /* force both swapped leaves to re-emit & record warp */
    and cl, ~FLAG_ONSCREEN
    mov [rbx + NODE_FLAGS], cl
    mov [r12 + NODE_FLAGS], al
    mov rax, [rbx + NODE_GEOM]
    mov rcx, [r12 + NODE_GEOM]
    mov [rbx + NODE_GEOM], rcx
    mov [r12 + NODE_GEOM], rax
    mov [rip + warp_win], r8d   /* arrange will record the moved window's new center */
    mov dword ptr [rip + warp_x], -1

    /* Update MRU and Hash Table for swapped windows */
    mov edi, r8d
    mov rsi, r12
    call win_cache_put
    mov edi, r9d
    mov rsi, rbx
    call win_cache_put

    /* Re-arrange grid to reflect new spatial layout */
    mov edi, r14d
    call bsp_arrange_ws_buf
    mov dword ptr [rip + warp_win], 0

    /* Warp the pointer to the moved window: otherwise the window that lands under the
       (stationary) pointer steals focus through focus-follows-mouse (EnterNotify). */
    call emit_warp_pointer

hjkl_apply_focus:
    /* Update focus and tree history to target node (r12) */
    mov rdi, r12
    mov esi, r14d
    call activate_node_focus
    jmp event_loop

key_split_h:
    and bpl, ~6
    or bpl, 4                   /* bits 1..2 = 2 (horizontal) */
    jmp event_loop

key_split_v:
    and bpl, ~6
    or bpl, 2                   /* bits 1..2 = 1 (vertical) */
    jmp event_loop

key_ws_prev:
    /* Branchless Modulo Wrap Prev: if (cur_ws - 1 < 0) cur_ws = 8 */
    mov eax, r14d
    dec eax
    mov edx, WORKSPACE_COUNT - 1
    cmovs eax, edx
    jmp ws_cycle_done

key_ws_next:
    /* Branchless Modulo Wrap Next: if (cur_ws + 1 >= 9) cur_ws = 0 */
    mov eax, r14d
    inc eax
    xor edx, edx
    cmp eax, WORKSPACE_COUNT
    cmovge eax, edx

ws_cycle_done:
    mov edi, eax
    call focus_workspace
    jmp event_loop

key_menu:
    push 1
    pop rsi                     /* rsi = 1: direct execve menu (fimenuasm -> fallback scripts) */
    call spawn_cmd
    jmp event_loop

key_term:
    call spawn_term
    jmp event_loop

key_kill:
    /* Check if menu_win is open and focused */
    mov edx, [rip + menu_win]
    test edx, edx
    jz 1f
    mov dword ptr [rip + menu_win], 0
    mov rax, rdx
    shl rax, 32
    or rax, (2 << 16) | 4       /* X_DestroyWindow */
    mov [r15 + 0], rax
    add r15, 8
    jmp event_loop

1:  call get_active_leaf
    jz event_loop
    mov r12, rax                /* r12 = leaf node */

    /* rdx is window ID */
    cmp edx, [rip + last_kill_win]
    je force_kill_client

    mov [rip + last_kill_win], edx

    /* Fast path: WM_DELETE_WINDOW capability already cached in NODE_FLAGS! */
    test byte ptr [r12 + NODE_FLAGS], FLAG_DEL_KNOWN
    jz 2f
    test byte ptr [r12 + NODE_FLAGS], FLAG_DEL_YES
    jnz send_delete_msg
    jmp force_kill_client
2:
    /*
     * Query WM_PROTOCOLS once and cache result in NODE_FLAGS.
     * Read exact 32-byte X11 packets so intermediate events are preserved in event_queue!
     */
    mov rax, rdx
    shl rax, 32
    or rax, (6 << 16) | 20          /* Opcode 20 (GetProperty), len 6 words = 24 B */
    mov [r15 + 0], rax
    mov eax, [rip + atom_wm_proto]
    mov [r15 + 8], eax              /* property = atom_wm_proto */
    mov dword ptr [r15 + 12], 0     /* type = AnyPropertyType (0) */
    mov dword ptr [r15 + 16], 0     /* long_offset = 0 */
    mov dword ptr [r15 + 20], 8     /* long_length = 8 words */
    add r15, 24
    call flush_out_buf

read_proto_reply:
    /* Read exact 32-byte X11 header/event */
    mov esi, offset in_buf
    push 32
    pop rdx
    call read_exact
    jle force_kill_client

    movzx eax, byte ptr [rip + in_buf]
    cmp al, 1                       /* Success reply? */
    je proto_got_reply
    test al, al                     /* Error reply? */
    jz proto_mark_no

    /* Intermediate X11 event: preserve in event_queue instead of dropping! */
    mov ecx, [rip + ev_q_tail]
    cmp ecx, 512 - 32
    jg read_proto_reply
    lea rdi, [event_queue + rcx]
    movdqu xmm0, [rip + in_buf]
    movdqu xmm1, [rip + in_buf + 16]
    movdqu [rdi], xmm0
    movdqu [rdi + 16], xmm1
    add dword ptr [rip + ev_q_tail], 32
    jmp read_proto_reply

proto_got_reply:
    /* Read exact extra reply bytes (reply_len * 4) so X11 stream stays aligned */
    mov edx, [rip + in_buf + 4]
    shl edx, 2
    jz proto_mark_no
    mov esi, offset in_buf + 32
    call read_exact
    jle force_kill_client

    mov ecx, [rip + in_buf + 16]    /* length of value (in 32-bit atoms) */
    test ecx, ecx
    jz proto_mark_no

    /* Scan atoms for atom_wm_del */
    mov r8d, [rip + atom_wm_del]
    mov esi, offset in_buf + 32
check_proto_loop:
    lodsd
    cmp eax, r8d
    je proto_mark_yes
    dec ecx
    jnz check_proto_loop

proto_mark_no:
    or byte ptr [r12 + NODE_FLAGS], FLAG_DEL_KNOWN
force_kill_client:
    mov edx, [rip + last_kill_win]
    mov dword ptr [rip + last_kill_win], 0
    /* Send X_DestroyWindow (8 B) + X_KillClient (8 B) = 16 B */
    mov rax, rdx
    shl rax, 32
    mov rcx, rax
    or rax, (2 << 16) | 4           /* Opcode 4: X_DestroyWindow */
    mov [r15 + 0], rax
    or rcx, (2 << 16) | 113         /* Opcode 113: X_KillClient */
    mov [r15 + 8], rcx
    add r15, 16
    jmp event_loop

proto_mark_yes:
    or byte ptr [r12 + NODE_FLAGS], FLAG_DEL_KNOWN | FLAG_DEL_YES
send_delete_msg:
    mov edx, [rip + last_kill_win]
    mov rax, rdx
    shl rax, 32
    or rax, (11 << 16) | 25
    mov [r15 + 0], rax

    mov rax, (32 << 40) | (33 << 32)
    mov [r15 + 8], rax

    mov eax, [rip + atom_wm_proto]
    shl rax, 32
    or rax, rdx
    mov [r15 + 16], rax

    pxor xmm0, xmm0
    movdqu [r15 + 28], xmm0             /* Zero payload data.l[1..4] (16 bytes) */
    mov eax, [rip + atom_wm_del]
    mov [r15 + 24], eax
    add r15, 44
    jmp event_loop

/*
 * Window Presentation Engine:
 * Unified Fullscreen & Floating Mode Pipeline (Zero Stack, 128-bit SIMD Serializer)
 */
key_floating:
    mov r10d, FLAG_FLOATING

toggle_win_presentation:
    call get_active_leaf
    jz event_loop

    /* Per-window presentation flag stored in the BSP leaf (NODE_FLAGS) */
    mov cl, [rax + NODE_FLAGS]
    and cl, FLAG_PRESENT
    cmp cl, r10b
    jne 1f
    and byte ptr [rax + NODE_FLAGS], ~(FLAG_PRESENT | FLAG_ONSCREEN)
    jmp win_restore_layout
1:  and byte ptr [rax + NODE_FLAGS], ~FLAG_PRESENT
    or [rax + NODE_FLAGS], r10b
    lea ecx, [r14 + 17]
    bts ebp, ecx                /* mark ws_flagged_mask for active workspace */
    mov r11, rax                /* preserve leaf node across get_mon_for_ws */
    mov edi, r14d
    mov ecx, r10d
    call efw_compute_present
    jmp event_loop

/*
 * calc_float_rect(xmm0 = mon_geom [x, y, w, h]) -> xmm0 = 60% centered [fx, fy, fw, fh]
 */
calc_float_rect:
    mov eax, FLOAT_PCT_Q16      /* 0.60 * 65536 */
    movd xmm2, eax
    pshufd xmm2, xmm2, 0        /* xmm2 = [39322, 39322, 39322, 39322] */
    pshufd xmm1, xmm0, 0xEE     /* xmm1 = [mon_w, mon_h, mon_w, mon_h] */
    movdqa xmm3, xmm1
    pmulhuw xmm1, xmm2          /* xmm1 = [fw, fh, fw, fh] */
    psubd xmm3, xmm1            /* xmm3 = [mon_w - fw, mon_h - fh, ...] */
    psrld xmm3, 1               /* xmm3 = [(mon_w - fw) >> 1, (mon_h - fh) >> 1, ...] */
    paddd xmm0, xmm3            /* low 64b of xmm0 = [fx, fy] */
    movlhps xmm0, xmm1          /* xmm0 = [fx, fy, fw, fh] */
    ret

/*
 * emit_synth_configure_notify(edx = win_id, r9 = packed int16 [x,y,w,h], ecx = border_width, r15 = cursor)
 * Emits 44-byte ICCCM Synthetic ConfigureNotify via X_SendEvent (Opcode 25).
 */
emit_synth_configure_notify:
    call flush_if_full
    mov r8, rdx
    shl r8, 32
    or r8, (11 << 16) | 25      /* Opcode 25: X_SendEvent (len=11 words) */
    mov [r15 + 0], r8
    mov rax, (22 << 32) | 0x00020000
    mov [r15 + 8], rax          /* event_mask = StructureNotifyMask, type = 22 */
    mov r8, rdx
    shl r8, 32
    or r8, rdx
    mov [r15 + 16], r8          /* event = win_id, window = win_id */
    mov dword ptr [r15 + 24], 0 /* aboveSibling = None (0) */
    mov [r15 + 28], r9          /* int16 [x, y, width, height] */
    mov [r15 + 36], rcx         /* border_width, override = 0, pad = 0 */
    add r15, 44
    ret

present_window_core:
    push rax
    call flush_if_full
    pop rax
    mov r8, rdx
    shl r8, 32
    or r8, (9 << 16) | 12       /* Opcode 12, len = 9 words (36 bytes) */
    mov [r15 + 0], r8
    mov dword ptr [r15 + 8], 0x5f /* CWX | CWY | CWWidth | CWHeight | CWBorderWidth | CWStackMode */
    movdqu [r15 + 12], xmm0     /* SIMD 128-bit store: [x, y, w, h] written all at once! */
    mov [r15 + 28], rax         /* 64-bit store: border_width (eax) and stack_mode Above (0) */
    add r15, 36
    packssdw xmm0, xmm0
    movq r9, xmm0
    mov ecx, eax
    jmp emit_synth_configure_notify

/*
 * emit_flagged_win(edx = win_id, ecx = flags, edi = ws_idx, r11 = leaf_ptr, r15 = cursor)
 * Re-presents a fullscreen/floating window (uses cached NODE_GEOM if floating and valid).
 */
emit_flagged_win:
    test cl, FLAG_FULLSCREEN
    jnz efw_compute_present
    cmp word ptr [r11 + NODE_GEOM + 4], 0
    jle efw_compute_present
    cmp word ptr [r11 + NODE_GEOM + 6], 0
    jle efw_compute_present
    or byte ptr [r11 + NODE_FLAGS], FLAG_ONSCREEN
    /* Unpack cached int16 [x, y, w, h] -> int32 xmm0 */
    movq xmm1, [r11 + NODE_GEOM]
    call unpack_i16x4
    mov eax, BORDER_PX
    jmp present_window_core

efw_compute_present:
    push rcx
    push rdx
    call get_mon_for_ws
    pop rdx
    pop rcx
    shl eax, 4
    movdqa xmm0, [mon_geom + rax]
    xor eax, eax                /* border_width = 0 (fullscreen) */
    test cl, FLAG_FULLSCREEN
    jnz 1f
    call calc_float_rect
    mov eax, BORDER_PX
1:  movdqa xmm1, xmm0
    packssdw xmm1, xmm1
    movq [r11 + NODE_GEOM], xmm1
    or byte ptr [r11 + NODE_FLAGS], FLAG_ONSCREEN
    jmp present_window_core

/*
 * present_ws_flagged(edi = ws_idx, r15 = cursor)
 * O(1) gated by ws_flagged_mask (ebp bits 17..25); scans 16-byte node_pool only when needed.
 */
present_ws_flagged:
    lea ecx, [rdi + 17]
    bt ebp, ecx
    jnc pwf_done                /* O(1) Fast Path: no floating/fullscreen windows on this WS */
    mov r9d, edi
    mov r8d, [rip + node_idx]
    test r8d, r8d
    jz pwf_clear_bit
    xor esi, esi                /* found_flagged counter */
    mov r11d, offset node_pool
pwf_loop:
    mov edx, [r11 + NODE_WIN]
    test edx, edx
    jz pwf_next
    movzx ecx, byte ptr [r11 + NODE_FLAGS]
    test cl, FLAG_PRESENT
    jz pwf_next
    movzx eax, byte ptr [r11 + NODE_INFO]
    shr eax, 1
    and eax, 0xF
    cmp eax, r9d
    jne pwf_next
    inc esi
    mov edi, r9d
    push rsi
    push r8
    push r9
    push r11
    call emit_flagged_win
    pop r11
    pop r9
    pop r8
    pop rsi
pwf_next:
    add r11, NODE_SIZE
    dec r8d
    jnz pwf_loop
    test esi, esi
    jnz pwf_done
pwf_clear_bit:
    lea ecx, [r9 + 17]
    btr ebp, ecx                /* auto-clear stale ws_flagged_mask bit */
pwf_done:
    ret

win_restore_layout:
    call get_active_leaf
    jz 1f
    and byte ptr [rax + NODE_FLAGS], ~FLAG_ONSCREEN
    mov [rip + warp_win], edx
1:
    mov dword ptr [rip + warp_x], -1
    mov edi, r14d
    call bsp_arrange_ws_buf
    mov dword ptr [rip + warp_win], 0
    call emit_warp_pointer
    jmp event_loop

/*
 * emit_warp_pointer(r15 = cursor)
 * Warps pointer to [warp_x, warp_y] if warp_x != -1.
 */
emit_warp_pointer:
    mov eax, [rip + warp_x]
    cmp eax, -1
    je 1f
    mov edx, [rip + warp_y]
    shl edx, 16
    and eax, 0xFFFF
    or eax, edx
    mov [r15 + 20], eax         /* dst_x, dst_y */
    mov qword ptr [r15 + 0], (6 << 16) | 41   /* Opcode 41: X_WarpPointer, 6 words + src_window=0 */
    mov eax, [rip + root_win]
    mov [r15 + 8], eax                        /* dst_window = root */
    mov qword ptr [r15 + 12], 0               /* src_x, src_y, src_w, src_h = 0 */
    add r15, 24
1:  ret

/* unpack_i16x4(xmm1 = 4x int16) -> xmm0 = 4x int32 */
unpack_i16x4:
    pxor xmm0, xmm0
    punpcklwd xmm0, xmm1
    psrad xmm0, 16
    ret

/*
 * read_exact(rsi = buf, edx = count) -> eax > 0 on full read, <= 0 on EOF/err
 * Clobbers: eax, rdi, rsi, rdx, rcx, r11.
 */
read_exact:
    mov edi, r13d
1:  xor eax, eax
    syscall
    test eax, eax
    jle 2f
    add rsi, rax
    sub edx, eax
    jg 1b
    inc eax                     /* ensure SF=0, ZF=0 (>0) */
2:  ret

/*
 * idx_to_ptr(eax = 1-based node index 0..64) -> rax = node_pool ptr (or 0, ZF=1)
 * ptr_to_idx(rax = node_pool ptr or 0)       -> eax = 1-based index 0..64 (ZF=1 if 0)
 */
idx_to_ptr:
    test eax, eax
    jz 1f
    shl eax, 4
    lea rax, [node_pool - 16 + rax]
1:  ret

ptr_to_idx:
    test rax, rax
    jz 1f
    sub eax, offset node_pool - 16
    shr eax, 4
1:  ret

/*
 * get_active_leaf() -> rax = leaf_node, edx = win_id (ZF set if no active window)
 */
get_active_leaf:
    mov eax, [bsp_focuses + 4*r14]
    test eax, eax
    jz 1f
    mov edx, [rax + NODE_WIN]
    test edx, edx
1:  ret

/*
 * activate_node_focus(rdi = leaf_node_ptr, esi = ws_idx)
 * Unified Window & Focus Activation Engine:
 * 1. Synchronizes bsp_focuses[ws_idx] = leaf_node_ptr (32-bit direct ptr)
 * 2. If node != NULL: records branch history and sets active focus to node->win
 * 3. If node == NULL: resets focus to root
 */
activate_node_focus:
    mov [bsp_focuses + 4*rsi], edi
    test rdi, rdi
    jz anf_root
    mov edx, [rdi + NODE_WIN]
    call bsp_update_history
    mov edi, edx
    jmp set_focus_buf
anf_root:
    xor edi, edi
    jmp set_focus_buf

/*
 * emit_border_pkt(eax = win_id, edx = color_pixel, r15 = write cursor)
 * Emits 16-byte X_ChangeWindowAttributes (CWBorderPixel) via 64-bit store coalescing.
 */
emit_border_pkt:
    mov rcx, rax
    shl rcx, 32
    or rcx, (4 << 16) | 2
    mov [r15 + 0], rcx
    mov rcx, rdx
    shl rcx, 32
    or rcx, 8
    mov [r15 + 8], rcx
    add r15, 16
    ret

/*
 * set_focus_buf(edi = win_id, r15 = write cursor)
 * Serialization: paints active/inactive borders and sets input focus (elides duplicates).
 */
set_focus_buf:
    test edi, edi
    jnz sfb_has_win

    /* Clear focus: de-focus old window and give focus to root */
    mov eax, [rip + last_focused_win]
    test eax, eax
    jz sfb_root_focus
    mov edx, BORDER_INACTIVE
    call emit_border_pkt
    mov dword ptr [rip + last_focused_win], 0

sfb_root_focus:
    mov edi, [rip + root_win]
    jmp sfb_do_input_focus

sfb_has_win:
    mov eax, [rip + last_focused_win]
    cmp eax, edi
    je focus_ret                /* Already focused with active border: skip redundant X_SetInputFocus! */

    /* If old window exists, paint border_inactive (0x2D2D2D) */
    test eax, eax
    jz sfb_paint_active
    mov edx, BORDER_INACTIVE
    call emit_border_pkt

sfb_paint_active:
    /* Paint new window border_active (0x005577) */
    mov eax, edi
    mov edx, BORDER_ACTIVE
    call emit_border_pkt

    mov [rip + last_focused_win], edi

sfb_do_input_focus:
    mov eax, edi
    shl rax, 32
    or rax, (3 << 16) | (1 << 8) | 42
    mov [r15 + 0], rax
    mov dword ptr [r15 + 8], 0
    add r15, 12
focus_ret:
    ret

/*
 * flush_out_buf(r15 = write cursor at end of out_buf)
 * Sends all bytes accumulated in [out_buf .. r15) in ONE single sys_write!
 * Automatically resets r15 to out_buf.
 */
flush_if_full:
    cmp r15d, offset out_buf + 1600
    jb 1f
    push rdi
    push rsi
    push rdx
    push rcx
    push r8
    push r9
    push r11
    call flush_out_buf
    pop r11
    pop r9
    pop r8
    pop rcx
    pop rdx
    pop rsi
    pop rdi
1:  ret

flush_out_buf:
    mov esi, offset out_buf
    mov rdx, r15
    sub rdx, rsi
    jle flush_reset
    push SYS_WRITE
    pop rax
    mov edi, r13d
    syscall
flush_reset:
    mov r15, rsi
    ret

/*
 * spawn_term / spawn_cmd(rsi = 0 for fiftasm, 1 for direct menu exec, or cmd_ptr for /bin/sh -c)
 * Single SYS_VFORK + SYS_EXECVE (kernel auto-reaps via SIGCHLD=SIG_IGN, socket auto-closes via SOCK_CLOEXEC).
 */
spawn_term:
    xor esi, esi
spawn_cmd:
    mov [rip + sh_argv + 16], rsi
    call flush_out_buf
    push SYS_VFORK
    pop rax
    syscall
    test eax, eax
    jnz spawn_ret

    mov rdx, [rip + saved_envp]
    mov r8, [rip + sh_argv + 16]
    test r8, r8
    jz child_term
    cmp r8, 1
    je child_menu

    mov al, SYS_EXECVE          /* eax == 0 in vfork child! */
    mov edi, offset sh_bin
    mov esi, offset sh_argv
    syscall
child_exit:
    push SYS_EXIT
    pop rax
    xor edi, edi
    syscall

child_menu:
    mov edi, r14d
    call get_mon_for_ws               /* eax = active workspace monitor (0 or 1) */
    shl eax, 4
    lea rsi, [mon_geom + rax]         /* rsi -> [x, y, w, h] */
    mov edi, offset out_buf + 32
    push 4
    pop rcx
1:  mov eax, [rsi]
    add rsi, 4
    call fmt_i32
    mov al, ','
    stosb
    loop 1b
    mov byte ptr [rdi - 1], 0         /* NUL-terminate "x,y,w,h" */

    mov rdx, [rip + saved_envp]       /* restore envp clobbered by fmt_i32 */
    mov r8d, offset str_fimenuasm
    mov [rip + out_buf + 0], r8
    mov qword ptr [rip + out_buf + 8], offset str_flag_g
    mov qword ptr [rip + out_buf + 16], offset out_buf + 32
    mov qword ptr [rip + out_buf + 24], 0
    call execvp_direct_argv
    /* Fallback to legacy menu scripts if fimenuasm is not in PATH */
    mov byte ptr [rip + menu_pending], 1
    mov r9, [rip + saved_home]
    test r9, r9
    jz child_term
    mov r8d, offset str_menu_1
    call try_exec_home_rel
    mov r8d, offset str_menu_2
    call try_exec_home_rel
    /* Fallback to fiftasm if neither menu script exists */
child_term:
    mov r8d, offset str_fiftasm
    call execvp_direct
    jmp child_exit

try_exec_home_rel:
    mov esi, offset out_buf + 64
    mov [rip + out_buf + 0], rsi
    mov qword ptr [rip + out_buf + 8], 0
    mov rdi, rsi
    mov rsi, r9
    call copy_zstr
    dec rdi
    jmp exec_append_r8

execvp_direct:
    mov [rip + out_buf + 0], r8       /* argv[0] = prog_name */
    mov qword ptr [rip + out_buf + 8], 0
execvp_direct_argv:
    mov rsi, [rip + term_path_hint]
    test rsi, rsi
    jz 2f
    call try_exec_path_entry
2:  mov rsi, [rip + saved_path]
    test rsi, rsi
    jz spawn_ret
3:  cmp byte ptr [rsi], 0
    je 8f
    mov [rip + term_path_hint], rsi
    call try_exec_path_entry
    jmp 3b
8:  mov qword ptr [rip + term_path_hint], 0
spawn_ret:
    ret

try_exec_path_entry:
    mov edi, offset out_buf + 64
4:  lodsb
    test al, al
    jz 5f
    cmp al, ':'
    je 6f
    stosb
    jmp 4b
5:  dec rsi
6:  mov al, '/'
    stosb
exec_append_r8:
    mov r10, rsi
    mov rsi, r8
    call copy_zstr
    push SYS_EXECVE
    pop rax
    mov edi, offset out_buf + 64
    mov esi, offset out_buf + 0
    syscall
    mov rsi, r10
    ret

copy_zstr:
1:  lodsb
    stosb
    test al, al
    jnz 1b
    ret

/* fmt_i32(eax = int32, rdi = dst) -> rdi = end; preserves rcx, rsi */
fmt_i32:
    test eax, eax
    jns 1f
    neg eax
    mov byte ptr [rdi], '-'
    inc rdi
1:  push rcx
    xor ecx, ecx
    push 10
    pop r8
2:  xor edx, edx
    div r8d
    add dl, '0'
    push rdx
    inc ecx
    test eax, eax
    jnz 2b
3:  pop rax
    stosb
    loop 3b
    pop rcx
    ret

/*
 * =========================================================================
 * WORKSPACE MANAGEMENT (9 WORKSPACES)
 * =========================================================================
 */

/*
 * focus_workspace(edi = target_ws 0..8)
 * Dual-monitor aware:
 * - Identifies target monitor (m) for target_ws.
 * - Retrieves old_ws visible on that monitor (mon_cur_ws[m]).
 * - If old_ws != target_ws, hides old_ws UNLESS displayed on the other monitor.
 * - Updates mon_cur_ws[m] = target_ws, r14d = target_ws.
 * - Batches hide + status bar update + arrangement + focus in ONE atomic sys_write!
 */
focus_workspace:
    cmp edi, r14d
    je fw_done

    mov r12d, edi               /* r12d = new_ws */

    /* Determine target monitor m (0 or 1) */
    mov edi, r12d
    call get_mon_for_ws         /* eax = m */
    mov r10d, eax               /* r10d = target monitor m */

    /* Get old workspace currently shown on target monitor m */
    movzx ebx, byte ptr [mon_cur_ws + r10]  /* ebx = old_ws on monitor m */
    cmp ebx, r12d
    je fw_same_ws

    /* Update visible workspace on target monitor */
    mov [mon_cur_ws + r10], r12b

    /*
     * Zero-Flicker Workspace Transition:
     * 1. Arrange new workspace windows FIRST on-screen (covering previous windows).
     * 2. Move old workspace windows off-screen (-9999, -9999) SECOND (eliminating screen blanking!).
     * 3. Update status bar and focus THIRD, all committed in ONE atomic sys_write!
     */
    mov edi, r12d
    call present_workspace_buf

    /* Check if old_ws is displayed on the other monitor (in dual monitor mode) */
    test bpl, 8                 /* bit 3 = is_dual_mon */
    jz fw_do_hide               /* Single monitor: always hide old_ws */

    mov eax, r10d
    xor eax, 1                  /* other monitor = m ^ 1 */
    movzx eax, byte ptr [mon_cur_ws + rax]
    cmp eax, ebx
    je fw_bar_and_focus         /* Other monitor is viewing old_ws: do NOT hide! */

fw_do_hide:
    call hide_ws_windows
    jmp fw_bar_and_focus

fw_same_ws:
    lea ecx, [r12 + 8]
    bt ebp, ecx
    jnc fw_bar_and_focus
    mov edi, r12d
    call present_workspace_buf

fw_bar_and_focus:
    /* Update status bar: redraw old_ws (ebx) as inactive and new_ws (r12d) as active */
    mov r8d, r14d               /* r8d = previous globally active workspace */
    mov r14d, r12d              /* r14d = newly active workspace */
    mov edi, r8d
    call draw_single_ws_buf
    mov edi, r12d
    call draw_single_ws_buf
    cmp ebx, r8d
    je fw_focus
    cmp ebx, r12d
    je fw_focus
    mov edi, ebx
    call draw_single_ws_buf

fw_focus:
    /* Focus active window on new workspace (or clear focus to root if empty) */
    mov edi, [bsp_focuses + 4*r12]
    mov esi, r12d
    jmp activate_node_focus

fw_done:
    ret

/*
 * move_window_to_workspace(edi = target_ws 0..8)
 * Batches hiding the moved window + rearranging the current workspace in out_buf!
 */
move_window_to_workspace:
    cmp edi, r14d
    je mw_done

    mov r12d, edi               /* target_ws */

    /* Get current focused leaf */
    call get_active_leaf
    jz mw_done
    mov rdi, rax
    mov ebx, edx                /* ebx = win */
    movzx ecx, byte ptr [rdi + NODE_FLAGS]
    and ecx, ~FLAG_ONSCREEN     /* moved window will be off-screen until target WS shown */
    push rcx
    push qword ptr [rdi + NODE_GEOM]

    /* Detach from current workspace (rdi = leaf_node) */
    call bsp_tree_detach

    /* Batch hide window + re-arrange current workspace */
    mov edi, ebx
    call emit_hide_win_pkt

    mov edi, r14d
    call bsp_arrange_ws_buf

    mov edi, [bsp_focuses + 4*r14]
    mov esi, r14d
    call activate_node_focus

    /* Insert window into target workspace tree */
    mov edi, ebx
    mov esi, r12d
    call bsp_tree_insert_into_ws

    pop r8                      /* saved int16 [x, y, w, h] */
    pop rcx                     /* saved flags (without FLAG_ONSCREEN) */
    mov r9d, [bsp_focuses + 4*r12]
    mov [r9 + NODE_FLAGS], cl   /* preserves presentation + cached WM_DELETE_WINDOW bits */
    test cl, FLAG_PRESENT
    jz mw_done
    lea eax, [r12 + 17]
    bts ebp, eax                /* mark target ws_flagged_mask */
    test cl, FLAG_FULLSCREEN
    jnz mw_done                 /* fullscreen: efw_fullscreen recomputes target mon_geom */
    /* Translate floating int16 [x, y] by monitor origin delta via SSE2 */
    mov edi, r14d
    call get_mon_for_ws
    shl eax, 4
    movq xmm1, [mon_geom + rax]
    mov edi, r12d
    call get_mon_for_ws
    shl eax, 4
    movq xmm2, [mon_geom + rax]
    psubd xmm2, xmm1            /* [dx, dy, 0, 0] */
    packssdw xmm2, xmm2         /* low 32b = [int16 dx, int16 dy] */
    movd eax, xmm2
    movd xmm2, eax              /* zero upper 96b so w, h stay untouched */
    movq xmm0, r8
    paddw xmm0, xmm2
    movq [r9 + NODE_GEOM], xmm0

mw_done:
    ret

/*
 * present_workspace_buf(edi = ws_idx, r15 = write cursor)
 * Dirty-bit aware workspace restoration:
 * - Dirty (bit 8+ws_idx in ebp): full bsp_arrange_ws_buf + gated present_ws_flagged.
 * - Clean: O(1) fast path for single-window WS; single-pass for tiled-only WS!
 */
present_workspace_buf:
    mov eax, [bsp_roots + 4*rdi]
    test eax, eax
    jz pwb_done
    lea ecx, [rdi + 8]
    bt ebp, ecx
    jnc restore_ws_clean
    push rdi
    call bsp_arrange_ws_buf
    pop rdi
    jmp present_ws_flagged

restore_ws_clean:
    /* O(1) Fast Path: single-window workspace (zero node_pool scan!) */
    mov edx, [rax + NODE_WIN]
    test edx, edx
    jz rwc_multi
    mov r8, rax
    jmp rwc_emit_pkt

rwc_multi:
    mov r9d, edi
    xor esi, esi                /* pass 0 = tiled (Above old_ws), pass 1 = floating/fullscreen */
rwc_pass:
    mov ecx, [rip + node_idx]
    test ecx, ecx
    jz pwb_done
    mov r8d, offset node_pool
rwc_loop:
    mov edx, [r8 + NODE_WIN]
    test edx, edx
    jz rwc_next
    movzx eax, byte ptr [r8 + NODE_INFO]
    shr eax, 1
    and eax, 0xF
    cmp eax, r9d
    jne rwc_next
    test byte ptr [r8 + NODE_FLAGS], FLAG_PRESENT
    setnz al
    movzx eax, al
    cmp eax, esi
    jne rwc_next

    call rwc_emit_pkt

rwc_next:
    add r8, NODE_SIZE
    dec ecx
    jnz rwc_loop
    inc esi
    cmp esi, 1
    jne pwb_done
    /* Only run pass 1 if ws_flagged_mask bit is set! */
    lea eax, [r9 + 17]
    bt ebp, eax
    jc rwc_pass
pwb_done:
    ret

rwc_emit_pkt:
    or byte ptr [r8 + NODE_FLAGS], FLAG_ONSCREEN
    call flush_if_full
    mov eax, edx
    shl rax, 32
    or rax, (6 << 16) | 12
    mov [r15 + 0], rax
    mov dword ptr [r15 + 8], 0x43 /* CWX | CWY | CWStackMode */
    movsx eax, word ptr [r8 + NODE_GEOM + 0]
    mov [r15 + 12], eax
    movsx eax, word ptr [r8 + NODE_GEOM + 2]
    mov [r15 + 16], eax
    mov dword ptr [r15 + 20], 0   /* stack_mode = Above */
    add r15, 24
    ret

emit_hide_win_pkt:
    call flush_if_full
    mov eax, edi
    shl rax, 32
    or rax, (5 << 16) | 12
    mov [r15 + 0], rax
    mov dword ptr [r15 + 8], 3
    mov dword ptr [r15 + 12], -9999
    mov dword ptr [r15 + 16], -9999
    add r15, 20
    ret

/*
 * hide_ws_windows(ebx = ws_idx, r15 = write cursor):
 * Flat L1 Cache Scan (Zero Stack, Zero Recursion):
 * Clears FLAG_ONSCREEN and emits 20-byte off-screen ConfigureWindow packets.
 */
hide_ws_windows:
    mov eax, [bsp_roots + 4*rbx]
    test eax, eax
    jz hww_done
    mov edi, [rax + NODE_WIN]
    test edi, edi
    jz hww_scan
    and byte ptr [rax + NODE_FLAGS], ~FLAG_ONSCREEN
    jmp emit_hide_win_pkt       /* O(1) Fast Path: single-window workspace */

hww_scan:
    mov ecx, [rip + node_idx]
    test ecx, ecx
    jz hww_done
    mov edx, offset node_pool

hww_loop:
    mov eax, [rdx + NODE_WIN]
    test eax, eax
    jz hww_next
    movzx esi, byte ptr [rdx + NODE_INFO]
    shr esi, 1
    and esi, 0xF
    cmp esi, ebx
    jne hww_next

    and byte ptr [rdx + NODE_FLAGS], ~FLAG_ONSCREEN
    mov edi, eax
    call emit_hide_win_pkt

hww_next:
    add rdx, NODE_SIZE
    dec ecx
    jnz hww_loop

hww_done:
    ret

/*
 * =========================================================================
 * TOP STATUS BAR RENDERING (Pure X11 Wire Protocol)
 * Supports Independent Bars per Monitor!
 * =========================================================================
 */
init_bar:
    mov r15d, offset out_buf                    /* r15 = unified batch write cursor */
    mov ebx, offset mon_geom
    xor r12d, r12d                              /* r12d = monitor index (0 or 1) */

create_bar_loop:
    /* 1. X_CreateWindow (Opcode 1, length 11 words = 44 bytes) */
    mov dword ptr [r15 + 0], (11 << 16) | 1
    mov ecx, [bar_win + 4*r12]
    mov [r15 + 4], ecx                          /* wid */
    mov eax, [rip + root_win]
    mov [r15 + 8], eax                          /* parent */

    /* Bar width = space taken by the workspace digits (10px pad + 24px/slot + 10px pad),
       centered horizontally on the monitor: single = 9 slots, dual = 8 (mon 1) / 1 (mon 0) */
    mov esi, 2*BAR_PAD + 8*BAR_SLOT_W + BAR_DIGIT_W      /* single monitor: 9 digits */
    test bpl, 8                                 /* bit 3 = is_dual_mon */
    jz 1f
    mov esi, 2*BAR_PAD + 7*BAR_SLOT_W + BAR_DIGIT_W      /* mon 1: WS 1..8 */
    test r12d, r12d
    jnz 1f
    mov esi, 2*BAR_PAD + BAR_DIGIT_W                     /* mon 0: WS 9 */
1:
    mov eax, [rbx + 8]
    sub eax, esi
    shr eax, 1
    add eax, [rbx + 0]                          /* x = mon_x + (mon_w - bar_w) / 2 */
    mov edx, [rbx + 4]
    add edx, BAR_TOP                            /* y */
    shl edx, 16
    and eax, 0xFFFF
    or eax, edx
    mov [r15 + 12], eax                         /* x, y */

    mov eax, esi                                /* w */
    mov edx, BAR_HEIGHT                         /* h */
    shl edx, 16
    and eax, 0xFFFF
    or eax, edx
    mov [r15 + 16], eax                         /* w, h */

    mov qword ptr [r15 + 20], (1 << 16) | 0     /* border_width=0, class=1, visual=CopyFromParent(0) */
    mov qword ptr [r15 + 28], 0x00000a02        /* CWBackPixel|CWOverrideRedirect|CWEventMask, bg=0 */
    mov dword ptr [r15 + 36], 1                 /* override_redirect = True */
    mov dword ptr [r15 + 40], 0x00008000        /* ExposureMask */

    /* 2. X_MapWindow (Opcode 8, len 2 words = 8 bytes) */
    mov dword ptr [r15 + 44], (2 << 16) | 8
    mov [r15 + 48], ecx
    add r15, 52
    add rbx, 16

    inc r12d
    cmp r12d, 1
    jne create_bar_done
    test bpl, 8                                 /* bit 3 = is_dual_mon */
    jnz create_bar_loop
create_bar_done:

    /* 3. Pre-create 2 static GCs for X_ImageText8 (active white, inactive gray) */
    mov ecx, [rip + bar_gc]
    mov edx, [rip + bar_win + 0]
    mov rsi, 12                                 /* GCForeground (4) | GCBackground (8) */
    shl rsi, 32
    or rsi, rdx                                 /* rsi = (12 << 32) | bar_win */
    mov edi, BAR_ACTIVE_FG
1:  mov eax, ecx
    shl rax, 32
    or rax, (6 << 16) | 55
    mov [r15 + 0], rax
    mov [r15 + 8], rsi
    mov [r15 + 16], rdi
    add r15, 24
    inc ecx
    cmp edi, BAR_INACTIVE_FG
    mov edi, BAR_INACTIVE_FG
    jne 1b

    /* 4. SelectInput and set background color on root window (20 bytes) */
    mov eax, [rip + root_win]
    shl rax, 32
    or rax, (5 << 16) | 2                       /* Opcode 2: ChangeWindowAttributes (len=5) */
    mov [r15 + 0], rax
    mov qword ptr [r15 + 8], 0x00000802         /* CWBackPixel (0x2) | CWEventMask (0x800), pixel 0 */
    mov dword ptr [r15 + 16], 0x00180001        /* SubstructureRedirect | SubstructureNotify | KeyPress */
    add r15, 20

    /* 5. Append initial bar render into [r15] */
    call draw_all_bars_buf

    /* 6. Append all 72 X_GrabKey requests (1152 bytes) into [r15] and flush in ONE syscall! */
    mov ebx, offset shortcut_keys
    mov r8d, [rip + root_win]
    shl r8, 32
    or r8, (4 << 16) | (1 << 8) | 33            /* Opcode 33: X_GrabKey (len=4, owner_events=1) */
    mov r9, 0x0000000101000000                  /* pointer_mode=1, keyboard_mode=1 */

grab_batch_loop:
    movzx edx, byte ptr [rbx]                   /* keycode */
    test edx, edx
    jz grab_batch_send
    call flush_if_full
    shl edx, 16
    mov dl, [rbx + 1]                           /* modifiers */
    or rdx, r9

    mov [r15 + 0], r8
    mov [r15 + 8], rdx                          /* standard combo */
    mov [r15 + 16], r8
    or rdx, 0x10
    mov [r15 + 24], rdx                         /* NumLock combo */

    add r15, 32
    add rbx, 2
    jmp grab_batch_loop

grab_batch_send:
    call flush_if_full
    /* 7. Append 4 root-level X_GrabButton requests (Button 1 & 3, Mod1 & Mod1|NumLock = 96 B) */
    xor r8, 0x0002013d                          /* r8 = (root_win << 32) | (6 << 16) | 28 */
    mov ecx, 0x0101004c                         /* mask=0x4c, ptr_mode=1, kbd_mode=1, confine=0 */
    mov rdx, 0x0008000100000000                 /* button=1, mod=0x08 */
1:  mov [r15 + 0], r8
    mov [r15 + 8], rcx
    mov [r15 + 16], rdx
    mov [r15 + 24], r8
    mov [r15 + 32], rcx
    bts rdx, 52                                 /* mod |= 0x10 (0x08 -> 0x18) */
    mov [r15 + 40], rdx
    add r15, 48
    btr rdx, 52                                 /* restore mod = 0x08 */
    bts rdx, 33                                 /* button: 1 -> 3 (bit 33) */
    jnc 1b
    mov esi, offset cmd_autostart
    mov eax, offset cmd_autostart_post_xrandr
    cmp qword ptr [rip + xorg_pid], 0
    cmove rsi, rax
    jmp spawn_cmd

/*
 * draw_mon_bar(edi = target_mon 0 or 1):
 * Unified Per-Monitor Bar Redraw Engine (Frameless, Zero Stack):
 * Draws workspaces filtered by monitor (or all if target_mon == -1 / single monitor).
 */
draw_all_bars:
draw_all_bars_buf:
    mov r8d, -1                 /* -1 = draw all workspaces */
    jmp dmb_entry

draw_mon_bar:
    mov r8d, edi                /* target_mon (0 or 1) */
    test bpl, 8                 /* is_dual_mon */
    jnz dmb_entry
    mov r8d, -1                 /* single monitor: draw all */

dmb_entry:
    xor edi, edi
dmb_loop:
    cmp r8d, -1
    je dmb_draw
    movzx eax, byte ptr [ws_mon_table + rdi]
    and eax, 1
    cmp eax, r8d
    jne dmb_next
dmb_draw:
    call draw_single_ws_buf
dmb_next:
    inc edi
    cmp edi, WORKSPACE_COUNT
    jl dmb_loop
    ret

/*
 * draw_single_ws_buf(edi = ws_idx 0..8, r15 = write cursor):
 * Surgical O(1) Frameless Single-Digit Bar Renderer via X_ImageText8 (Opcode 76, 20 bytes):
 * Zero stack frame, lea-shift multiplication, bit-slices monitor & X offset.
 */
draw_single_ws_buf:
    xor ecx, ecx                                /* default single-monitor: mon_idx = 0 */
    imul esi, edi, BAR_SLOT_W
    add esi, BAR_PAD                            /* single-monitor X = BAR_PAD + ws_idx * BAR_SLOT_W */

    test bpl, 8                                 /* bit 3 = is_dual_mon */
    jz dsw_emit

    movzx ecx, byte ptr [ws_mon_table + rdi]    /* 1-byte packed load: (X & ~1) | mon_idx */
    mov esi, ecx
    and ecx, 1                                  /* bit 0 = mon_idx (0 or 1) */
    and esi, 0xFE                               /* bits 1..7 = precomputed even X coordinate! */

dsw_emit:
    /* Branchless GC selection: bar_gc + (edi != cur_ws) */
    cmp edi, r14d
    setne dl
    movzx edx, dl
    add edx, [rip + bar_gc]

    /* 64-bit Store 1: Header (0x0005014c) + bar_win[rcx] (low 32b = header, high 32b = win_id) */
    mov eax, [bar_win + 4*rcx]
    shl rax, 32
    or rax, (5 << 16) | (1 << 8) | 76
    mov [r15 + 0], rax

    /* 64-bit Store 2: GC ID + (Y=13 | X) (low 32b = GC, high 32b = (13 << 16) | X) */
    or esi, (13 << 16)
    shl rsi, 32
    or rsi, rdx
    mov [r15 + 8], rsi

    /* 32-bit Store 3: Character byte '1' + edi */
    lea eax, [rdi + '1']
    mov [r15 + 16], eax

    add r15, 20
    ret

/*
 * =========================================================================
 * DUAL MONITOR DETECTION VIA XINERAMA EXTENSION
 * =========================================================================
 */
detect_monitors:
    /*
     * Pipelined Startup Handshake:
     * Send pre-encoded 60-byte static QueryExtension("XINERAMA") + 2x InternAtom in 1 sys_write!
     */
    push SYS_WRITE
    pop rax
    mov edi, r13d
    mov esi, offset x11_init_reqs
    push 60
    pop rdx
    syscall

    /* Read all 3 replies (32 + 32 + 32 = 96 bytes) via shared read_exact */
    mov esi, offset in_buf
    push 96
    pop rdx
    call read_exact
    jle mon_detect_done

    /* Store ICCCM atoms immediately */
    mov eax, [rip + in_buf + 40]
    mov [rip + atom_wm_proto], eax
    mov eax, [rip + in_buf + 72]
    mov [rip + atom_wm_del], eax

    cmp byte ptr [rip + in_buf], 1            /* QueryExtension Success? */
    jne mon_detect_done
    cmp byte ptr [rip + in_buf + 8], 0        /* present? */
    je mon_detect_done

    movzx eax, byte ptr [rip + in_buf + 9]    /* opcode base */
    or eax, (1 << 16) | (5 << 8)
    mov [rip + out_buf + 0], eax

    push SYS_WRITE
    pop rax
    mov esi, offset out_buf     /* edi still == r13d from read_exact */
    push 4
    pop rdx
    syscall

    /* Read 32-byte reply header */
    mov esi, offset in_buf
    push 32
    pop rdx
    call read_exact
    jle mon_detect_done

    cmp byte ptr [rip + in_buf], 1            /* Success reply? */
    jne mon_detect_done
    mov ecx, [rip + in_buf + 8]               /* number of screens */
    cmp ecx, 2
    jl mon_detect_done

    /* Read 2 screen info structs (16 bytes; rsi is already in_buf + 32!) */
    push 16
    pop rdx
    call read_exact
    jle mon_detect_done

    mov edi, offset mon_geom
    mov esi, offset in_buf + 32
1:  movq xmm1, [rsi]
    call unpack_i16x4
    movdqa [rdi], xmm0
    add rsi, 8
    add rdi, 16
    cmp edi, offset mon_geom + 32
    jl 1b

    /* Normalize left-to-right (mon_geom[0].x <= mon_geom[1].x) so xrandr --primary
       reordering Xinerama head #0/#1 never swaps WS 9 (Mon 0) and WS 1-8 (Mon 1) */
    movdqa xmm0, [rip + mon_geom + 0]
    movdqa xmm1, [rip + mon_geom + 16]
    mov eax, [rip + mon_geom + 0]
    cmp eax, [rip + mon_geom + 16]
    jle 2f
    movdqa [rip + mon_geom + 0], xmm1
    movdqa [rip + mon_geom + 16], xmm0
2:
    or bpl, 8                           /* Set bit 3 (is_dual_mon = 1) */
    mov word ptr [rip + mon_cur_ws], 8        /* Mon 0 = WS 9 (8), Mon 1 = WS 1 (0) */

mon_detect_done:
    ret

/*
 * get_mon_for_ws(edi = ws_idx 0..8) -> eax = monitor index (0 or 1)
 */
get_mon_for_ws:
    test bpl, 8                         /* bit 3 = is_dual_mon */
    jz single_mon
    cmp edi, WORKSPACE_COUNT
    jge single_mon
    movzx eax, byte ptr [ws_mon_table + rdi]
    and eax, 1                          /* Extract bit 0 (monitor 0 or 1) */
    ret
single_mon:
    xor eax, eax
    ret

/*
 * =========================================================================
 * TRUE HIERARCHICAL BSP TREE ENGINE
 * =========================================================================
 */

handle_map:
    mov edx, [rsi + 8]
    test edx, edx
    jz event_loop
    mov r12d, edx

    /* Check if this window was spawned from Mod + D (menu) */
    cmp byte ptr [rip + menu_pending], 1
    jne 1f
    mov byte ptr [rip + menu_pending], 0
    mov [rip + menu_win], r12d
    jmp map_menu_floating

1:
    /* Check if window is already managed in any workspace via O(1) global lookup */
    mov esi, r12d
    call bsp_find_win_global
    test rax, rax
    jnz event_loop              /* Already managed: ignore duplicate MapRequest! */

    /* node_pool capacity guard (64 nodes, up to 2 per window): never overflow .bss */
    cmp dword ptr [rip + node_idx], 62
    jbe 2f
    mov eax, [rip + free_node_head]
    test eax, eax
    jz hm_no_space
    cmp byte ptr [rax + NODE_FIRST], 0
    jne 2f
    cmp dword ptr [rip + node_idx], 63
    je 2f
hm_no_space:
    mov rax, r12                /* pool exhausted: map the window unmanaged instead of corrupting memory */
    shl rax, 32
    or rax, (2 << 16) | 8
    mov [r15 + 0], rax
    add r15, 8
    jmp event_loop
2:
    /* Insert into active workspace BSP tree */
    mov edi, r12d
    mov esi, r14d
    call bsp_tree_insert_into_ws

    /* Zero-Flicker Map Pipeline:
       1. ConfigureWindow (bsp_arrange_ws_buf) FIRST while new window is still unmapped!
       2. ChangeWindowAttributes (Select EnterWindowMask = 0x10) so focus-follows-mouse works!
       3. MapWindow SECOND so window appears directly at its final tiled geometry!
       4. SetInputFocus THIRD, all flushed in ONE atomic sys_write! */
    mov edi, r14d
    call bsp_arrange_ws_buf

    /* De-focus previous window before mapping new window */
    mov eax, [rip + last_focused_win]
    test eax, eax
    jz 1f
    cmp eax, r12d
    je 1f
    mov edx, BORDER_INACTIVE
    call emit_border_pkt
1:  mov [rip + last_focused_win], r12d

    /*
     * Fused Pre-Map Window Pipeline (40 bytes):
     * 1. ChangeWindowAttributes: CWBorderPixel(0x08) | CWEventMask(0x800) = 0x808 (20 bytes)
     * 2. X_MapWindow (8 bytes) + X_SetInputFocus (12 bytes)
     */
emit_map_focus_r12:
    call flush_if_full
    mov rax, r12
    shl rax, 32
    mov rcx, rax
    or rcx, (5 << 16) | 2
    mov [r15 + 0], rcx
    mov rcx, (BORDER_ACTIVE << 32) | 0x00000808
    mov [r15 + 8], rcx
    mov dword ptr [r15 + 16], 0x00000010

    /* X_MapWindow (8 bytes) + X_SetInputFocus (12 bytes) */
    mov rcx, rax
    or rcx, (2 << 16) | 8
    mov [r15 + 20], rcx
    or rax, (3 << 16) | (1 << 8) | 42
    mov [r15 + 28], rax
    mov dword ptr [r15 + 36], 0

    add r15, 40
    jmp event_loop

map_menu_floating:
    mov edi, r14d
    call get_mon_for_ws         /* eax = monitor index (0 or 1) */
    shl eax, 4                  /* 16 bytes per monitor */
    movdqa xmm0, [mon_geom + rax]
    pshufd xmm1, xmm0, 0xEE     /* [mon_w, mon_h, ...] */
    mov rax, (MENU_H << 32) | MENU_W
    movq xmm2, rax              /* [MENU_W, MENU_H, 0, 0] */
    psubd xmm1, xmm2
    psrld xmm1, 1               /* [(mon_w - MENU_W)/2, (mon_h - MENU_H)/2] */
    paddd xmm0, xmm1            /* [fx, fy, ...] */
    movlhps xmm0, xmm2          /* [fx, fy, MENU_W, MENU_H] */
    mov edx, r12d
    mov eax, BORDER_PX
    call present_window_core
    jmp emit_map_focus_r12

handle_unmap:
    mov edx, [rsi + 8]
    test edx, edx
    jz event_loop
    cmp edx, [rip + last_unmapped_win]
    je event_loop               /* O(1) filter for trailing DestroyNotify after UnmapNotify! */

    cmp edx, [rip + last_kill_win]
    jne 1f
    mov dword ptr [rip + last_kill_win], 0
1:
    /* Check if unmapped window was menu_win */
    cmp edx, [rip + menu_win]
    jne 2f
    mov dword ptr [rip + menu_win], 0
    mov dword ptr [rip + last_focused_win], 0
    call get_active_leaf
    jz event_loop
    mov edi, edx
    call set_focus_buf
    jmp event_loop

2:
    /* O(1) Global Window Lookup */
    mov esi, edx
    call bsp_find_win_global
    test rax, rax
    jz event_loop               /* Window not managed by fiwm */

found_unmap_node:
    mov [rip + last_unmapped_win], edx
    /* Detach node from its workspace */
    mov r12d, ecx               /* r12d = workspace index (0..8) */
    mov rdi, rax
    call bsp_tree_detach

    /* If it was in active workspace, re-arrange and focus in ONE atomic batch */
    cmp r12d, r14d
    jne event_loop

    mov edi, r14d
    call bsp_arrange_ws_buf
    mov edi, [bsp_focuses + 4*r14]
    mov esi, r14d
    call activate_node_focus
    jmp event_loop

/*
 * bsp_tree_insert_into_ws(edi = win, esi = ws_idx)
 */
bsp_tree_insert_into_ws:
    mov r8d, esi               /* ws_idx */
    lea ecx, [r8 + 8]
    bts ebp, ecx               /* mark target workspace dirty */
    mov dword ptr [rip + last_unmapped_win], 0

    call alloc_node
    mov [rax + NODE_WIN], edi
    lea edx, [r8 + r8]         /* edx = ws_idx << 1 */
    mov [rax + NODE_INFO], dl  /* packed NODE_INFO: (ws_idx << 1) | 0 */
    mov r9, rax                /* r9 = new leaf */

    mov edi, [bsp_roots + 4*r8]
    test edi, edi
    jnz ws_split_leaf

    /* First window on this workspace becomes root */
    mov [bsp_roots + 4*r8], r9d
    jmp ws_insert_done

ws_split_leaf:
    mov r10d, [bsp_focuses + 4*r8]
    test r10d, r10d
    jnz ws_has_focus
    call bsp_first_leaf
    mov r10, rax
ws_has_focus:
    call alloc_node
    mov r11, rax               /* r11 = new split node ptr */

    /* Determine split direction from bpl bits 1..2: 1 = V, 2 = H, 0 = auto */
    mov ecx, ebp
    shr cl, 1
    and cl, 3
    jz ws_auto_split

    /* Explicit split chosen by user (Alt+v or Alt+b) */
    dec cl                      /* 1 -> 0 (V), 2 -> 1 (H) */
    and bpl, ~6                 /* clear next_split_sel bits 1..2 */
    jmp ws_apply_split

ws_auto_split:
    /* Alternate split: invert parent's split bit (or 0 if root) */
    xor ecx, ecx
    movzx eax, byte ptr [r10 + NODE_PARENT]
    call idx_to_ptr
    jz ws_apply_split
    movzx ecx, byte ptr [rax + NODE_INFO]
    xor ecx, 1
    and ecx, 1

ws_apply_split:
    lea edx, [r8 + r8]          /* ws_idx << 1 */
    or cl, dl                   /* pack (ws_idx << 1) | split_type into 1 byte! */
    mov [r11 + NODE_INFO], cl
    mov al, [r10 + NODE_PARENT]
    mov [r11 + NODE_PARENT], al /* copy parent index */

    mov rax, r10
    call ptr_to_idx
    mov [r11 + NODE_FIRST], al
    mov dl, al                  /* dl = idx(r10) */

    mov rax, r9
    call ptr_to_idx
    mov [r11 + NODE_SECOND], al

    mov rax, r11
    call ptr_to_idx
    mov [r10 + NODE_PARENT], al
    mov [r9 + NODE_PARENT], al
    mov r10b, al                /* r10b = idx(r11) */

    /* Link new split node into parent or bsp_roots[r8] */
    movzx eax, byte ptr [r11 + NODE_PARENT]
    call idx_to_ptr
    jnz ws_link_parent
    mov [bsp_roots + 4*r8], r11d
    jmp ws_insert_done

ws_link_parent:
    lea rcx, [rax + NODE_SECOND]
    lea rdi, [rax + NODE_FIRST]
    cmp [rdi], dl
    cmove rcx, rdi
    mov [rcx], r10b

ws_insert_done:
    mov [bsp_focuses + 4*r8], r9d
    mov rdi, r9
    call bsp_update_history

    /* Eager O(1) Hash Table Registration */
    mov edi, [r9 + NODE_WIN]
    mov rsi, r9
    jmp win_cache_put           /* Tail call */

/*
 * bsp_tree_detach(rdi = leaf_node)
 */
bsp_tree_detach:
    mov r8, rdi
    movzx r9d, byte ptr [r8 + NODE_INFO]
    shr r9d, 1                              /* Extract ws_idx = NODE_INFO >> 1 */
    lea ecx, [r9 + 8]
    bts ebp, ecx                            /* mark workspace dirty */

    /* Eager Invalidation from MRU and Open-Addressing Hash Table */
    mov edi, [r8 + NODE_WIN]
    call win_cache_evict
    mov dword ptr [r8 + NODE_WIN], 0

    mov rax, r8
    call ptr_to_idx
    mov dl, al                              /* dl = idx(r8) */

    movzx eax, byte ptr [r8 + NODE_PARENT]
    call idx_to_ptr
    jnz td_has_parent

    /* Removing root: push leaf onto O(1) free-list! */
    mov eax, [rip + free_node_head]
    call ptr_to_idx
    mov [r8 + NODE_FIRST], al
    mov [rip + free_node_head], r8d

    mov dword ptr [bsp_roots + 4*r9], 0
    mov dword ptr [bsp_focuses + 4*r9], 0
    ret

td_has_parent:
    mov r10, rax                            /* r10 = parent split node ptr */
    /* Branchless sibling index selection: if (first == dl) sib = second */
    movzx r11d, byte ptr [r10 + NODE_FIRST]
    movzx eax, byte ptr [r10 + NODE_SECOND]
    cmp r11b, dl
    cmove r11d, eax                         /* r11b = sibling idx */

    mov cl, [r10 + NODE_PARENT]             /* cl = grandparent idx */
    mov eax, r11d
    call idx_to_ptr
    mov [rax + NODE_PARENT], cl             /* sib->parent = gp_idx */
    mov rdi, rax                            /* rdi = sib ptr (for bsp_first_leaf) */

    mov rax, r10
    call ptr_to_idx
    mov esi, eax                            /* sil = idx(r10) */

    movzx eax, cl
    call idx_to_ptr
    jnz td_link_gp
    mov [bsp_roots + 4*r9], edi
    jmp td_update_focus

td_link_gp:
    lea rcx, [rax + NODE_SECOND]
    lea r11, [rax + NODE_FIRST]
    cmp [r11], sil
    cmove rcx, r11
    mov rax, rdi
    call ptr_to_idx
    mov [rcx], al

td_update_focus:
    push rsi                                /* preserve sil = idx(r10) */
    call bsp_first_leaf                     /* rax = first leaf ptr in promoted sibling */
    pop rsi
    cmp [bsp_focuses + 4*r9], r8d           /* only move focus if detached leaf was focused */
    jne td_done
    mov [bsp_focuses + 4*r9], eax

td_done:
    /* Push both detached leaf (r8) and split parent (r10) onto O(1) free-list! */
    mov eax, [rip + free_node_head]
    call ptr_to_idx
    mov [r10 + NODE_FIRST], al
    mov [r8 + NODE_FIRST], sil
    mov [rip + free_node_head], r8d
    ret

/*
 * alloc_node() -> rax = pointer to new 16-byte aligned node
 */
alloc_node:
    mov eax, [rip + free_node_head]
    test eax, eax
    jnz 1f
    inc dword ptr [rip + node_idx]
    mov eax, [rip + node_idx]
    jmp idx_to_ptr
1:
    mov rcx, rax
    movzx eax, byte ptr [rcx + NODE_FIRST]
    call idx_to_ptr
    mov [rip + free_node_head], eax
    pxor xmm0, xmm0
    movdqa [rcx], xmm0
    mov rax, rcx
    ret

bsp_first_leaf:
    test rdi, rdi
    jz bfl_null
bfl_loop:
    cmp dword ptr [rdi + NODE_WIN], 0
    jne bfl_found
    movzx eax, byte ptr [rdi + NODE_FIRST]
    call idx_to_ptr
    mov rdi, rax
    jnz bfl_loop
bfl_null:
    xor eax, eax
    ret
bfl_found:
    mov rax, rdi
    ret

/* win_hash(eax = win_id) -> edx = (win_id ^ (win_id >> 21)) & 63 */
win_hash:
    mov edx, eax
    shr edx, 21
    xor edx, eax
    and edx, 63
    ret

/* win_hash_find(eax = win_id) -> edx = slot, ecx = [win_hash_ids + 4*rdx] (ZF=1 on miss) */
win_hash_find:
    call win_hash
1:  mov ecx, [win_hash_ids + 4*rdx]
    test ecx, ecx
    jz 2f
    cmp ecx, eax
    je 2f
    inc edx
    and edx, 63
    jmp 1b
2:  test ecx, ecx
    ret

/*
 * win_cache_put(edi = win_id, rsi = node_ptr)
 * Registers window in 1-cycle MRU and 64-entry Open-Addressing Hash Table (load <= 0.5).
 */
win_cache_put:
    test edi, edi
    jz 1f
    mov [rip + win_mru_id], edi
    mov [rip + win_mru_node], esi
    mov eax, edi
    call win_hash_find
    mov rax, rsi
    call ptr_to_idx
    mov [win_hash_ids + 4*rdx], edi
    mov [win_hash_idx + rdx], al
1:  ret

/*
 * win_cache_evict(edi = win_id)
 * Removes window from MRU and Hash Table using Knuth backward-shift deletion (no tombstones!).
 */
win_cache_evict:
    test edi, edi
    jz 9f
    cmp edi, [rip + win_mru_id]
    jne 1f
    mov dword ptr [rip + win_mru_id], 0
1:  mov eax, edi
    call win_hash_find
    jz 9f
    mov ecx, edx                /* hole j = edx; scan i = ecx forward */
4:  inc ecx
    and ecx, 63
    mov eax, [win_hash_ids + 4*rcx]
    test eax, eax
    jz 5f
    push rdx
    call win_hash
    mov r10d, edx               /* r = hash(eax) & 63 */
    pop rdx
    mov r11d, edx
    sub r11d, r10d
    and r11d, 63
    mov eax, ecx
    sub eax, r10d
    and eax, 63
    cmp r11d, eax
    jge 4b
    mov eax, [win_hash_ids + 4*rcx]
    mov [win_hash_ids + 4*rdx], eax
    mov al, [win_hash_idx + rcx]
    mov [win_hash_idx + rdx], al
    mov edx, ecx                /* new hole j = i */
    jmp 4b
5:  mov dword ptr [win_hash_ids + 4*rdx], 0
9:  ret

/*
 * bsp_find_win_global(esi = win_id) -> rax = leaf_node, ecx = ws_idx (or rax=0 if not found)
 * Strict O(1) lookup for BOTH hits AND misses (zero node_pool linear scans!).
 */
bsp_find_win_global:
    test esi, esi
    jz bfwg_null

    /* 1. Fast Path: 1-entry MRU Cache (~1 cycle) */
    cmp esi, [rip + win_mru_id]
    jne bfwg_check_hash
    mov eax, [rip + win_mru_node]
    cmp [rax + NODE_WIN], esi
    je bfwg_ret
    mov dword ptr [rip + win_mru_id], 0

    /* 2. O(1) Path: 64-entry Linear-Probing Open-Addressing Hash Table */
bfwg_check_hash:
    mov eax, esi
    call win_hash_find
    jz bfwg_null                /* Empty slot = definite miss (zero linear scan!) */

    movzx eax, byte ptr [win_hash_idx + rdx]
    call idx_to_ptr
    mov [rip + win_mru_id], esi
    mov [rip + win_mru_node], eax
bfwg_ret:
    movzx ecx, byte ptr [rax + NODE_INFO]
    shr ecx, 1
    and ecx, 0xF
    ret

bfwg_null:
    xor eax, eax
    ret

/*
 * bsp_update_history(rdi = focused_leaf_node)
 * Ascends from leaf to root, recording which child branch was active in bit 7 of parent's NODE_INFO.
 */
bsp_update_history:
    test rdi, rdi
    jz buh_ret
    mov rax, rdi
    call ptr_to_idx
buh_loop:
    mov r10b, al                /* r10b = idx(child) (preserves r8, r9, rdx!) */
    movzx eax, byte ptr [rdi + NODE_PARENT]
    mov r11b, al
    call idx_to_ptr
    jz buh_ret
    cmp [rax + NODE_FIRST], r10b
    setne cl
    shl cl, 7
    and byte ptr [rax + NODE_INFO], 0x7F
    or byte ptr [rax + NODE_INFO], cl
    mov rdi, rax
    mov al, r11b
    jmp buh_loop
buh_ret:
    ret

/*
 * bsp_arrange_ws_buf(edi = ws_idx, r15 = write cursor)
 * Appends ConfigureWindow + ConfigureNotify ONLY for leaves whose geometry changed (Zero-Delta!).
 */
bsp_arrange_ws_buf:
    lea ecx, [rdi + 8]
    btr ebp, ecx                /* workspace geometry will now be clean */
    mov r8d, [bsp_roots + 4*rdi]
    test r8d, r8d
    jz arrange_ws_done

    /* Get monitor geometry for this workspace (rdi = ws_idx) */
    call get_mon_for_ws         /* eax = 0 or 1 */
    shl eax, 4                  /* * 16 bytes */

    /* Vectorized root rect setup: loads [x, y, w, h] and applies gaps in 1 SIMD op */
    movdqu xmm0, [rax + mon_geom]
    paddd xmm0, [rip + geom_init_offsets]

    mov rdi, r8                 /* rdi = root node */
    jmp bsp_arrange_node        /* Pure Tail Call! */

arrange_ws_done:
    ret

/*
 * bsp_arrange_node(rdi = node, xmm0 = [x, y, w, h])
 * Zero-Delta Vectorized Layout Engine: skips untouched leaves completely!
 */
bsp_arrange_node:
    mov edx, [rdi + NODE_WIN]
    test edx, edx
    jz do_ws_split
    test byte ptr [rdi + NODE_FLAGS], FLAG_PRESENT
    jnz arrange_ws_done                      /* fullscreen/floating leaf: keeps own geometry */

    /* Zero-Delta Geometry Filter: pack int16 [x,y,w,h] and compare with cached NODE_GEOM */
    movdqa xmm1, xmm0
    packssdw xmm1, xmm1
    movq r9, xmm1
    test byte ptr [rdi + NODE_FLAGS], FLAG_ONSCREEN
    jz 1f
    cmp r9, [rdi + NODE_GEOM]
    je arrange_ws_done                       /* Exact match on-screen: zero packets, zero client wakeup! */
1:
    mov [rdi + NODE_GEOM], r9                /* cache packed int16 [x, y, w, h] */
    or byte ptr [rdi + NODE_FLAGS], FLAG_ONSCREEN
    call flush_if_full

    /* 1. Leaf window: 32 bytes ConfigureWindow */
    mov eax, edx
    shl rax, 32
    or rax, (8 << 16) | 12                   /* Opcode 12, len = 8 words */
    mov [r15 + 0], rax                       /* 64-bit store: header + win_id */
    mov dword ptr [r15 + 8], 31              /* value_mask: CWX|CWY|CWWidth|CWHeight|CWBorderWidth */
    movups [r15 + 12], xmm0                  /* SIMD 128-bit store: [x, y, w, h] written all at once! */
    mov dword ptr [r15 + 28], BORDER_PX      /* border_width */
    cmp edx, [rip + warp_win]
    jne 3f
    pshufd xmm1, xmm0, 0xEE                  /* [w, h, w, h] */
    psrld xmm1, 1                            /* [w/2, h/2, ...] */
    paddd xmm1, xmm0                         /* [x + w/2, y + h/2, ...] */
    movq [rip + warp_x], xmm1                /* writes warp_x + adjacent warp_y */
3:
    add r15, 32
    /* 2. ICCCM Synthetic ConfigureNotify via shared helper (44 bytes) */
    mov ecx, BORDER_PX
    jmp emit_synth_configure_notify

do_ws_split:
    push rdi                                 /* Save parent node (8 bytes) */
    sub rsp, 16                              /* Allocate 16 bytes for rect buffer */
    movups [rsp], xmm0                       /* Store [x, y, w, h] */

    movzx eax, byte ptr [rdi + NODE_INFO]
    and eax, 1                               /* rax = 0 (Vertical: x,w) or 1 (Horizontal: y,h) */

    mov edx, [rsp + 4*rax + 8]               /* edx = dim (w or h) */
    lea ecx, [rdx - (2*BORDER_PX + GAP_INNER)]
    shr ecx, 1                               /* ecx = dim1 = (dim - (2*border + gap)) / 2 */
    mov [rsp + 4*rax + 8], ecx               /* Write Child 1 dim1 */
    movups xmm0, [rsp]                       /* xmm0 = Child 1 [x, y, w1, h] or [x, y, w, h1] */

    add ecx, 2*BORDER_PX + GAP_INNER         /* ecx = delta = dim1 + 2*border + gap */
    sub edx, ecx                             /* edx = dim2 = dim - delta */
    add [rsp + 4*rax], ecx                   /* Child 2: pos2 = pos + delta */
    mov [rsp + 4*rax + 8], edx               /* Child 2: dim2 = dim - delta */

    /* Dispatch Child 1 */
    movzx eax, byte ptr [rdi + NODE_FIRST]
    call idx_to_ptr
    mov rdi, rax
    call bsp_arrange_node

    /* Dispatch Child 2 (zero recomputation!) */
    mov rdi, [rsp + 16]                      /* Parent node */
    movzx eax, byte ptr [rdi + NODE_SECOND]
    call idx_to_ptr
    mov rdi, rax
    movups xmm0, [rsp]                       /* Child 2 rect */
    add rsp, 24                              /* Clean up frame + parent (16 + 8) */
    jmp bsp_arrange_node                     /* Pure Tail Call! */


/*
 * bsp_node_in_direction(rdi = start_leaf, esi = orient, edx = dir)
 * True 2D BSP Tree Directional Traversal (Zero-Stack Frameless)
 * orient: 0 = Vertical (h/l), 1 = Horizontal (k/j)
 * dir:    0 = Left / Up (first), 1 = Right / Down (second)
 */
bsp_node_in_direction:
    test rdi, rdi
    jz nid_null
    cmp dword ptr [rdi + NODE_WIN], 0
    je nid_null
    mov rax, rdi
    call ptr_to_idx

nid_climb:
    mov r9b, al                 /* r9b = idx(cur) */
    movzx eax, byte ptr [rdi + NODE_PARENT]
    mov cl, al                  /* cl = idx(parent) (preserves r10d for key_hjkl_disp!) */
    call idx_to_ptr
    jz nid_null                 /* Reached root without finding matching split */
    mov r8, rax                 /* r8 = parent ptr */

    /* Check parent split orientation (bit 0 of NODE_INFO) */
    movzx eax, byte ptr [r8 + NODE_INFO]
    and eax, 1
    cmp eax, esi
    jne nid_climb_next

    /* Branchless check: on_first == (dir != 0) -> crosses boundary */
    cmp [r8 + NODE_FIRST], r9b
    sete al
    cmp al, dl
    je nid_found_branch

nid_climb_next:
    mov rdi, r8
    mov al, cl
    jmp nid_climb

nid_found_branch:
    /* Branchless child index selection: edx == 0 ? first : second */
    movzx ecx, byte ptr [r8 + NODE_SECOND]
    movzx eax, byte ptr [r8 + NODE_FIRST]
    test edx, edx
    jmp dive_step

dive_down:
    test r9, r9
    jz nid_null
    cmp dword ptr [r9 + NODE_WIN], 0
    jne nid_success             /* Found destination leaf! */

    movzx eax, byte ptr [r9 + NODE_INFO]
    and eax, 1
    cmp eax, esi
    je dive_same_orient

    /* Perpendicular split: follow last-focused history bit (bit 7 of NODE_INFO) branchlessly */
    movzx ecx, byte ptr [r9 + NODE_SECOND]
    movzx eax, byte ptr [r9 + NODE_FIRST]
    test byte ptr [r9 + NODE_INFO], 0x80
    jmp dive_step

dive_same_orient:
    /* Same orientation: take opposite side of dir to land on closest neighbor branchlessly */
    movzx ecx, byte ptr [r9 + NODE_FIRST]
    movzx eax, byte ptr [r9 + NODE_SECOND]
    test edx, edx
dive_step:
    cmovnz eax, ecx
    call idx_to_ptr
    mov r9, rax
    jmp dive_down

nid_success:
    mov rax, r9
    ret

nid_null:
    xor eax, eax
    ret

exit_clean:
    xor ebx, ebx
    jmp do_exit

exit_fail:
    push 1
    pop rbx

do_exit:
    mov rdi, [rip + xorg_pid]
    test rdi, rdi
    jle 1f
    push 62                     /* SYS_KILL */
    pop rax
    push 15                     /* SIGTERM */
    pop rsi
    syscall
    push SYS_WAIT4              /* rdi still == xorg_pid */
    pop rax
    xor esi, esi
    xor edx, edx
    xor r10d, r10d
    syscall
1:  mov edi, ebx
    push SYS_EXIT
    pop rax
    syscall

/*
 * start_xorg: fork + exec "/usr/bin/X :0 -ac [vtN] -keeptty".
 * vtN is derived from stdin's tty (/proc/self/fd/0 -> /dev/ttyN); the child
 * inherits stdin so Xorg.wrap sees a console user.
 * Returns child pid in rax (<= 0 on failure).
 */
start_xorg:
    push 89                     /* SYS_READLINK */
    pop rax
    mov edi, offset proc_fd0
    mov esi, offset in_buf
    push 31
    pop rdx
    syscall
    cmp rax, 9                  /* need at least "/dev/ttyN" */
    jl 2f
    mov byte ptr [in_buf + rax], 0
    mov ecx, [rip + in_buf + 5]
    and ecx, 0xffffff
    cmp ecx, 0x797474           /* "tty" */
    jne 2f
    lea rsi, [rip + in_buf + 8]
    lea rdi, [vt_arg + 2]
3:  mov al, [rsi]
    cmp al, '0'
    jb 4f
    cmp al, '9'
    ja 4f
    mov [rdi], al
    inc rsi
    inc rdi
    jmp 3b
4:  cmp rdi, offset vt_arg + 2
    je 2f                       /* no digits: tty is not /dev/ttyN */
    mov eax, offset vt_arg
    mov [rip + x_argv + 24], rax      /* ... -ac vtN -keeptty */
    mov eax, offset x_keep_str
    mov [rip + x_argv + 32], rax
2:  push SYS_VFORK
    pop rax
    syscall
    test rax, rax
    jnz 5f
    mov edi, offset x_path
    mov esi, offset x_argv
    mov rdx, [rip + saved_envp]
    mov al, SYS_EXECVE          /* rax == 0 in child! */
    syscall
    jmp child_exit
5:  ret

.section .rodata,"a",@progbits
.align 16
geom_init_offsets:
    .long GAP_OUTER
    .long BAR_TOP + BAR_HEIGHT + GAP_BAR
    .long -(GAP_OUTER * 2 + BORDER_PX * 2)
    .long -(BAR_TOP + BAR_HEIGHT + GAP_BAR + GAP_OUTER + BORDER_PX * 2)

x11_setup_req:
    .byte 'l', 0, 11, 0
    .byte 0, 0, 0, 0
    .byte 0, 0, 0, 0

x11_init_reqs:
    .long (4 << 16) | 98, 8
    .ascii "XINERAMA"
    .long (5 << 16) | 16, 12
    .ascii "WM_PROTOCOLS"
    .long (6 << 16) | 16, 16
    .ascii "WM_DELETE_WINDOW"

disp_env_str:
    .asciz "DISPLAY=:0"
x_path:
    .asciz "/usr/bin/X"
x_disp:
    .asciz ":0"
x_ac:
    .asciz "-ac"
x_keep_str:
    .asciz "-keeptty"
proc_fd0:
    .asciz "/proc/self/fd/0"

sh_bin:
    .asciz "/bin/sh"
sh_arg_c:
    .asciz "-c"

str_fimenuasm:
    .asciz "fimenuasm"
str_flag_g:
    .asciz "-g"
str_menu_1:
    .asciz "/dotfiles/scripts/nviciod.sh"
str_menu_2:
    .asciz "/dotfile/dmenuscript"
str_fiftasm:
    .asciz "fiftasm"

cmd_autostart:
    .ascii "{ $HOME/dotfiles/scripts/xrandr.sh||xrandr --output HDMI-1 --primary;} 2>/dev/null;"
cmd_autostart_post_xrandr:
    .ascii "{ feh --no-fehbg --bg-fill \"${BG_IMAGE:-"
    WALLPAPER_PATH
    .asciz "}\";setxkbmap -option caps:escape;xset r rate 180 250 +fp $HOME/.fonts fp rehash;} 2>/dev/null"

/*
 * Bit-Packed Workspace Bar & Monitor Table (1 byte per workspace = 9 bytes total!):
 * - bit 0:    monitor index (0 = Monitor 0, 1 = Monitor 1) -> read with `and ecx, 1`
 * - bits 1-7: precomputed even X pixel coordinate (10 + slot * 24) -> read with `and esi, 0xFE`
 */
ws_mon_table:
    .byte (BAR_PAD + 0*BAR_SLOT_W | 1)             /* WS 1 -> Monitor 1, X = 10 */
    .byte (BAR_PAD + 1*BAR_SLOT_W | 1)             /* WS 2 -> Monitor 1, X = 34 */
    .byte (BAR_PAD + 2*BAR_SLOT_W | 1)             /* WS 3 -> Monitor 1, X = 58 */
    .byte (BAR_PAD + 3*BAR_SLOT_W | 1)             /* WS 4 -> Monitor 1, X = 82 */
    .byte (BAR_PAD + 4*BAR_SLOT_W | 1)             /* WS 5 -> Monitor 1, X = 106 */
    .byte (BAR_PAD + 5*BAR_SLOT_W | 1)             /* WS 6 -> Monitor 1, X = 130 */
    .byte (BAR_PAD + 6*BAR_SLOT_W | 1)             /* WS 7 -> Monitor 1, X = 154 */
    .byte (BAR_PAD + 7*BAR_SLOT_W | 1)             /* WS 8 -> Monitor 1, X = 178 */
    .byte (BAR_PAD + 0*BAR_SLOT_W | 0)             /* WS 9 -> Monitor 0, X = 10 */

/*
 * Table of Grabbed Shortcuts:
 * [Keycode, Modifiers]
 */
shortcut_keys:
    /* Basic WM shortcuts */
    .byte 38, 0x08              /* Alt + a (Workspace Prev) */
    .byte 39, 0x08              /* Alt + s (Workspace Next) */
    .byte 40, 0x08              /* Alt + d */
    .byte 25, 0x08              /* Alt + w */
    .byte 36, 0x08              /* Alt + Return */
    .byte 24, 0x08              /* Alt + q */
    .byte 24, 0x09              /* Alt + Shift + q */
    .byte 41, 0x08              /* Alt + f */
    .byte 41, 0x09              /* Alt + Shift + f (Floating Toggle) */
    .byte 65, 0x08              /* Alt + Space (Floating Toggle) */
    .byte 43, 0x08              /* Alt + h (Focus Left) */
    .byte 44, 0x08              /* Alt + j (Focus Down) */
    .byte 45, 0x08              /* Alt + k (Focus Up) */
    .byte 46, 0x08              /* Alt + l (Focus Right) */
    .byte 43, 0x09              /* Alt + Shift + h (Move Left) */
    .byte 44, 0x09              /* Alt + Shift + j (Move Down) */
    .byte 45, 0x09              /* Alt + Shift + k (Move Up) */
    .byte 46, 0x09              /* Alt + Shift + l (Move Right) */
    .byte 55, 0x08              /* Alt + v */
    .byte 56, 0x08              /* Alt + b */

    /* Workspaces 1..9: Alt + 1..9 (keycodes 10 to 18) */
    .byte 10, 0x08
    .byte 11, 0x08
    .byte 12, 0x08
    .byte 13, 0x08
    .byte 14, 0x08
    .byte 15, 0x08
    .byte 16, 0x08
    .byte 17, 0x08
    .byte 18, 0x08

    /* Move window to WS: Alt + Shift + 1..9 */
    .byte 10, 0x09
    .byte 11, 0x09
    .byte 12, 0x09
    .byte 13, 0x09
    .byte 14, 0x09
    .byte 15, 0x09
    .byte 16, 0x09
    .byte 17, 0x09
    .byte 18, 0x09

    .byte 0, 0                  /* Sentinel */

.data
.align 8
x_argv:
    .quad x_path, x_disp, x_ac, x_keep_str, 0, 0
sh_argv:
    .quad sh_bin, sh_arg_c, 0, 0
sock_addr:
    .short AF_UNIX
sock_path:
    .ascii "/tmp/.X11-unix/X"
sock_path_num:
    .ascii "0\0\0\0"
vt_arg:
    .asciz "vt\0\0\0\0\0"

.bss
.align 16
/* Monitor configuration: up to 2 monitors (16 bytes each: x, y, w, h) */
mon_geom:         .space 32
saved_envp:       .quad 0
saved_path:       .quad 0
saved_home:       .quad 0
term_path_hint:   .quad 0       /* O(1) cached PATH entry for fiftasm */
xorg_pid:         .quad 0
drag_last_coords: .quad 0       /* Last rendered (Y<<32)|X or (H<<32)|W for Zero-Delta filtering */
win_hash_ids:     .space 256    /* 64-entry open-addressing hash table keys (load <= 0.5) */
env_buf:          .space 152    /* Up to 18 env vars + DISPLAY=:0 + NULL for TTY login */

root_win:         .long 0
bar_win:          .long 0, 0    /* bar_win for Monitor 0 and Monitor 1 */
bar_gc:           .long 0       /* base GC ID (bar_gc+0=active, +1=inactive) */
atom_wm_proto:    .long 0       /* WM_PROTOCOLS atom */
atom_wm_del:      .long 0       /* WM_DELETE_WINDOW atom */
last_focused_win: .long 0       /* Last window with active border (for de-focus) */
last_unmapped_win: .long 0      /* Last detached XID for O(1) DestroyNotify deduplication */
win_mru_id:       .long 0
node_idx:         .long 0
ev_q_head:        .long 0       /* Current read offset in event_queue */
ev_q_tail:        .long 0       /* Total bytes available in event_queue */
last_kill_win:    .long 0       /* Last window where kill was requested */
menu_win:         .long 0       /* Floating menu window XID spawned by Mod+d */
warp_win:         .long 0       /* != 0: bsp_arrange_node records this window's center */
warp_x:           .long 0
warp_y:           .long 0
drag_win:         .long 0       /* Target window being moved or resized */
drag_node:        .long 0       /* 32-bit leaf node pointer of window being dragged */
drag_btn:         .long 0       /* 1 = Move (Button 1), 3 = Resize (Button 3) */
drag_off_x:       .long 0       /* Relative click X offset inside window */
drag_off_y:       .long 0       /* Relative click Y offset inside window */
drag_orig_w:      .long 0       /* Window W at drag start */
drag_orig_h:      .long 0       /* Window H at drag start */
drag_start_x:     .long 0       /* Mouse Root X at drag start */
drag_start_y:     .long 0       /* Mouse Root Y at drag start */
free_node_head:   .long 0       /* O(1) recycled BSP node free-list head (32-bit ptr) */
win_mru_node:     .long 0       /* MRU 32-bit leaf node pointer */
bsp_roots:        .space 36     /* 9 x 4-byte 32-bit direct root node pointers */
bsp_focuses:      .space 36     /* 9 x 4-byte 32-bit direct focused leaf pointers */

win_hash_idx:     .space 64     /* 64-entry hash table 1-based node indices */
menu_pending:     .byte 0       /* 1 when next MapRequest belongs to Mod+d launcher */
mon_cur_ws:       .byte 0, 0    /* Currently visible workspace index per monitor */

/*
 * Expanded Shared I/O Buffer (1680 B -> entire init_bar in 1 SYS_WRITE!)
 * + event_queue (512 B = 16 events) + 16-byte node_pool (1024 B = 64 nodes):
 * Strict W^X ELF: 2 R-X pages (code+rodata) + 1 single 4 KB RW- page (.data + ALL .bss <= 4096 B)!
 */
.align 16
out_buf:
in_buf:           .space 1680
event_queue:      .space 512    /* Buffer for up to 16 X11 events (32 bytes each) */

/* 64 nodes of 16 bytes = 1024 bytes (16-byte aligned for movdqa, 4 nodes/cacheline!) */
.align 16
node_pool:        .space 1024
