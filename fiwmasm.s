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
 * Compact Node Structure (32 bytes aligned - 50% smaller!):
 * offset 0:  dword client_win (if leaf) OR 0 (if internal split node) [4 bytes]
 * offset 4:  byte  packed_info: (ws_idx << 1) | split_type            [1 byte]
 *                  - bit 0:    split_type (0 = vertical, 1 = horizontal)
 *                  - bits 1-4: ws_idx (0..8)
 * offset 5:  byte  presentation flags (per window): 0 = tiled, 1 = fullscreen, 32 = floating
 * offset 6:  bytes pad                                                [2 bytes]
 * offset 8:  qword first_child (pointer)                              [8 bytes]
 * offset 16: qword second_child (pointer)                             [8 bytes]
 * offset 24: qword parent (pointer)                                   [8 bytes]
 *
 * Bit-Packed Hardware State Register ebp (Zero RAM!):
 * - bit 0:     (unused: fullscreen is now per window, see NODE_FLAGS)
 * - bits 1-2:  next_split_sel (0 = auto, 1 = Vertical, 2 = Horizontal)
 * - bit 3:     is_dual_mon    (0 = 1 monitor, 1 = 2 monitors)
 * - bit 4:     disp_found     (0 = no DISPLAY in env, 1 = found)
 * - bits 8-16: ws_dirty_mask  (bit 8+ws = 1 when workspace layout changed and needs arrange)
 */
.equ NODE_WIN,     0
.equ NODE_INFO,    4
.equ NODE_FLAGS,   5
.equ NODE_FIRST,   8
.equ NODE_SECOND,  16
.equ NODE_PARENT,  24
.equ NODE_SIZE,    32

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

    cmp dword ptr [rdx], 0x48544150 /* "PATH" */
    jne 1f
    cmp byte ptr [rdx + 4], '='
    jne 1f
    lea rax, [rdx + 5]
    mov [rip + saved_path], rax
1:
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

    /* Buffer is empty, read next chunk of events (up to 12 events = 384 bytes) */
    xor eax, eax                /* SYS_READ = 0 (2 bytes!) */
    mov edi, r13d
    mov esi, offset event_queue
    mov edx, 384
    syscall

    test eax, eax
    jle exit_clean

    /* Initialize queue head = 0 (ecx), tail = bytes read (eax) */
    xor ecx, ecx
    mov [rip + ev_q_tail], eax

ev_pop_buffered:
    /* Capacity safety check: flush if out_buf > 512 bytes to guarantee >=256 B headroom */
    cmp r15d, offset out_buf + 512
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
    /* Re-send geometry ONLY to the requesting window: other clients are not woken
       by redundant synthetic ConfigureNotify (apps like Brave/Steam spam requests). */
    mov eax, [rax + NODE_WIN]
    mov [rip + arrange_only], eax
    mov edi, r14d
    call bsp_arrange_ws_buf
    mov dword ptr [rip + arrange_only], 0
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
    mov dword ptr [rip + drag_win], 0
    mov qword ptr [rip + drag_node], 0
    mov [rip + drag_btn], eax
    mov [rip + drag_off_x], ecx
    mov [rip + drag_off_y], r8d
    mov [rip + drag_start_x], ecx
    mov [rip + drag_start_y], r8d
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

    /* Block mouse drag/resize on tiled/fullscreen windows (only floating NODE_FLAGS == 32) */
    cmp byte ptr [r10 + NODE_FLAGS], 32
    jne event_loop

    mov [rip + drag_win], edx
    mov [rip + drag_node], r10

    /* X_RaiseWindow (ConfigureWindow, stack mode = Above) (16 bytes, batched!) */
    mov rax, rdx
    shl rax, 32
    or rax, (4 << 16) | 12              /* Opcode 12, len = 4 words */
    mov [r15 + 0], rax
    mov qword ptr [r15 + 8], 64         /* CWStackMode = Above */
    add r15, 16

    /* Read cached [x, y, w, h] directly from leaf node (zero X_GetGeometry round-trip!) */
    mov eax, [r10 + NODE_FIRST]         /* win_x */
    sub [rip + drag_off_x], eax
    mov eax, [r10 + NODE_FIRST + 4]     /* win_y */
    sub [rip + drag_off_y], eax
    mov eax, [r10 + NODE_SECOND]        /* width */
    mov [rip + drag_orig_w], eax
    mov eax, [r10 + NODE_SECOND + 4]    /* height */
    mov [rip + drag_orig_h], eax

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

    /* Persist floating move/resize geometry in leaf node's unused child slots */
    mov r10, [rip + drag_node]
    test r10, r10
    jz 1f
    cmp r9d, 3
    jne 2f
    mov [r10 + NODE_FIRST], rax
    jmp 1f
2:  mov [r10 + NODE_SECOND], rax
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
    mov dword ptr [rip + drag_win], 0
    mov qword ptr [rip + drag_node], 0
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
    cmp rax, [bsp_focuses + 8*r14]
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
    mov al, [rbx + NODE_FLAGS]  /* presentation flags travel with the window */
    mov cl, [r12 + NODE_FLAGS]
    mov [rbx + NODE_FLAGS], cl
    mov [r12 + NODE_FLAGS], al
    movdqu xmm0, [rbx + NODE_FIRST]
    movdqu xmm1, [r12 + NODE_FIRST]
    movdqu [rbx + NODE_FIRST], xmm1
    movdqu [r12 + NODE_FIRST], xmm0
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
    mov byte ptr [rip + menu_pending], 1
    mov esi, offset cmd_menu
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

    /* rdx is window ID */
    cmp edx, [rip + last_kill_win]
    je force_kill_client

    /*
     * Check if client supports WM_DELETE_WINDOW via GetProperty(WM_PROTOCOLS).
     * If it supports WM_DELETE_WINDOW, send polite ClientMessage.
     * If not, force-kill immediately!
     */
    mov [rip + last_kill_win], edx

    /* Prepare GetProperty(window = edx, property = atom_wm_proto) (24 bytes) */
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
    mov edi, r13d
    mov esi, offset in_buf
    mov edx, 64
    xor eax, eax                    /* SYS_READ */
    syscall
    test eax, eax
    jle force_kill_client

    cmp byte ptr [rip + in_buf], 1  /* Success reply? */
    je 1f
    cmp byte ptr [rip + in_buf], 0  /* Error reply? */
    je force_kill_client
    jmp read_proto_reply
1:

    mov ecx, [rip + in_buf + 16]   /* length of value (in 32-bit atoms) */
    test ecx, ecx
    jz force_kill_client

    /* Scan up to 8 atoms for atom_wm_del */
    mov r8d, [rip + atom_wm_del]
    lea rsi, [rip + in_buf + 32]
check_proto_loop:
    mov eax, [rsi]
    add rsi, 4
    cmp eax, r8d
    je send_delete_msg
    dec ecx
    jnz check_proto_loop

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
    call flush_out_buf
    jmp event_loop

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
    call flush_out_buf
    jmp event_loop

/*
 * Window Presentation Engine:
 * Unified Fullscreen & Floating Mode Pipeline (Zero Stack, 128-bit SIMD Serializer)
 */
key_floating:
    mov r10d, 32                /* bit 5: is_floating */

toggle_win_presentation:
    call get_active_leaf
    jz event_loop

    /* Per-window presentation flag stored in the BSP leaf (NODE_FLAGS) */
    cmp [rax + NODE_FLAGS], r10b
    jne 1f
    mov byte ptr [rax + NODE_FLAGS], 0  /* same mode again: back to tiled */
    jmp win_restore_layout
1:  mov [rax + NODE_FLAGS], r10b
    mov r11, rax                /* preserve leaf node across get_mon_for_ws */

    /* Set presentation on target monitor */
    mov edi, r14d
    call get_mon_for_ws         /* eax = monitor index */
    shl eax, 4                  /* 16 bytes per monitor */
    movdqa xmm0, [mon_geom + rax]

    xor eax, eax                /* border_width = 0 (fullscreen) */
    test r10b, 1                /* Fullscreen? */
    jnz present_window_simd

do_floating_calc:
    /* Vectorized SSE2 Floating: 60% dimensions [fw, fh] centered at [fx, fy] */
    mov eax, FLOAT_PCT_Q16              /* 0.60 * 65536 */
    movd xmm2, eax
    pshufd xmm2, xmm2, 0        /* xmm2 = [39322, 39322, 39322, 39322] */
    pshufd xmm1, xmm0, 0xEE     /* xmm1 = [mon_w, mon_h, mon_w, mon_h] */
    movdqa xmm3, xmm1
    pmulhuw xmm1, xmm2          /* xmm1 = [fw, fh, fw, fh] */
    psubd xmm3, xmm1            /* xmm3 = [mon_w - fw, mon_h - fh, ...] */
    psrld xmm3, 1               /* xmm3 = [(mon_w - fw) >> 1, (mon_h - fh) >> 1, ...] */
    paddd xmm0, xmm3            /* low 64b of xmm0 = [fx, fy] */
    movlhps xmm0, xmm1          /* xmm0 = [fx, fy, fw, fh] */
    mov eax, BORDER_PX             /* border_width */

/*
 * present_window_simd(edx = win_id, r11 = leaf_node, xmm0 = [x, y, w, h], eax = border_width, r15 = write cursor)
 * Emits unified atomic 36-byte ConfigureWindow packet (geometry, border, and stack_mode Above)
 */
present_window_simd:
    movdqu [r11 + NODE_FIRST], xmm0
    call present_window_core
    jmp event_loop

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

    /* ICCCM Synthetic ConfigureNotify via X_SendEvent (44 bytes) */
    mov r8, rdx
    shl r8, 32
    or r8, (11 << 16) | 25      /* Opcode 25: X_SendEvent (len=11 words) */
    mov [r15 + 36], r8
    mov rcx, (22 << 32) | 0x00020000
    mov [r15 + 44], rcx
    mov r8, rdx
    shl r8, 32
    or r8, rdx
    mov [r15 + 52], r8
    mov dword ptr [r15 + 60], 0 /* aboveSibling = None (0) */
    packssdw xmm0, xmm0
    movq [r15 + 64], xmm0       /* x, y, width, height */
    mov [r15 + 72], rax         /* border_width (0 or 1), override = 0, pad = 0 */
    add r15, 80
    ret

/*
 * emit_flagged_win(edx = win_id, ecx = flags, edi = ws_idx, r15 = cursor)
 * Re-presents a fullscreen/floating window (used when returning to a workspace).
 */
emit_flagged_win:
    test cl, 1
    jnz efw_fullscreen
    cmp dword ptr [r11 + NODE_SECOND], 0
    jle efw_calc_float
    cmp dword ptr [r11 + NODE_SECOND + 4], 0
    jle efw_calc_float
    movdqu xmm0, [r11 + NODE_FIRST]
    mov eax, BORDER_PX
    jmp present_window_core
efw_fullscreen:
    push rdx
    call get_mon_for_ws
    pop rdx
    shl eax, 4
    movdqa xmm0, [mon_geom + rax]
    movdqu [r11 + NODE_FIRST], xmm0
    xor eax, eax
    jmp present_window_core
efw_calc_float:
    push rdx
    call get_mon_for_ws
    pop rdx
    shl eax, 4
    movdqa xmm0, [mon_geom + rax]
    mov eax, FLOAT_PCT_Q16
    movd xmm2, eax
    pshufd xmm2, xmm2, 0
    pshufd xmm1, xmm0, 0xEE
    movdqa xmm3, xmm1
    pmulhuw xmm1, xmm2
    psubd xmm3, xmm1
    psrld xmm3, 1
    paddd xmm0, xmm3
    movlhps xmm0, xmm1
    movdqu [r11 + NODE_FIRST], xmm0
    mov eax, BORDER_PX
    jmp present_window_core

/*
 * present_ws_flagged(edi = ws_idx, r15 = cursor)
 * Scans node_pool for fullscreen/floating leaves of ws_idx and re-presents them.
 */
present_ws_flagged:
    mov r8d, [rip + node_idx]
    test r8d, r8d
    jz pwf_done
    mov r9d, edi
    mov r11d, offset node_pool
pwf_loop:
    mov edx, [r11 + NODE_WIN]
    test edx, edx
    jz pwf_next
    movzx ecx, byte ptr [r11 + NODE_FLAGS]
    test ecx, ecx
    jz pwf_next
    movzx eax, byte ptr [r11 + NODE_INFO]
    shr eax, 1
    and eax, 0xF
    cmp eax, r9d
    jne pwf_next
    mov edi, r9d
    push r8
    push r9
    push r11
    call emit_flagged_win
    pop r11
    pop r9
    pop r8
pwf_next:
    add r11, 32
    dec r8d
    jnz pwf_loop
pwf_done:
    ret

win_restore_layout:
    call get_active_leaf
    jz 1f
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
    mov dword ptr [r15 + 0], (6 << 16) | 41   /* Opcode 41: X_WarpPointer, 6 words */
    mov dword ptr [r15 + 4], 0                /* src_window = None */
    mov eax, [rip + root_win]
    mov [r15 + 8], eax                        /* dst_window = root */
    mov qword ptr [r15 + 12], 0               /* src_x, src_y, src_w, src_h = 0 */
    add r15, 24
1:  ret

/*
 * get_active_leaf() -> rax = leaf_node, edx = win_id (ZF set if no active window)
 */
get_active_leaf:
    mov rax, [bsp_focuses + 8*r14]
    test rax, rax
    jz 1f
    mov edx, [rax + NODE_WIN]
    test edx, edx
1:  ret

/*
 * activate_node_focus(rdi = leaf_node_ptr, esi = ws_idx)
 * Unified Window & Focus Activation Engine:
 * 1. Synchronizes bsp_focuses[ws_idx] = leaf_node_ptr
 * 2. If node != NULL: records branch history and sets active focus to node->win
 * 3. If node == NULL: clears surface and resets focus to root
 */
activate_node_focus:
    mov [bsp_focuses + 8*rsi], rdi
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
 * Serialization: paints active/inactive borders and sets input focus.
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
    mov edx, [rip + root_win]
    mov rax, rdx
    shl rax, 32
    or rax, (3 << 16) | (1 << 8) | 42  /* Opcode 42: SetInputFocus (revert_to=1) (12 bytes) */
    mov [r15 + 0], rax
    mov dword ptr [r15 + 8], 0

    /* Packet 2: X_ClearArea on root window (Opcode 61, exposures=0, w=0, h=0) (16 bytes) */
    mov dword ptr [r15 + 12], (4 << 16) | 61
    mov [r15 + 16], edx
    mov qword ptr [r15 + 20], 0
    add r15, 28
    ret

sfb_has_win:
    mov eax, [rip + last_focused_win]
    cmp eax, edi
    je sfb_do_input_focus       /* Already has active border */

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
    cmp r15d, offset out_buf + 640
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
 * spawn_term / spawn_cmd(rsi = cmd_ptr, or 0 for direct PATH terminal exec)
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

    mov al, SYS_EXECVE          /* eax == 0 in vfork child! */
    mov edi, offset sh_bin
    mov esi, offset sh_argv
    syscall
child_exit:
    push SYS_EXIT
    pop rax
    xor edi, edi
    syscall

child_term:
    mov r8d, offset str_fiftasm
    call execvp_direct
    jmp child_exit

execvp_direct:
    mov [rip + out_buf + 0], r8       /* argv[0] = prog_name */
    mov qword ptr [rip + out_buf + 8], 0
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
    lea rdi, [rip + out_buf + 16]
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
    mov rcx, r8
7:  mov al, [rcx]
    stosb
    inc rcx
    test al, al
    jnz 7b
    mov r10, rsi
    push SYS_EXECVE
    pop rax
    lea rdi, [rip + out_buf + 16]
    lea rsi, [rip + out_buf + 0]
    syscall
    mov rsi, r10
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
    mov rdi, [bsp_focuses + 8*r12]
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
    push rcx
    sub rsp, 16
    movdqu xmm0, [rdi + NODE_FIRST]
    movdqu [rsp], xmm0

    /* Detach from current workspace (rdi = leaf_node) */
    call bsp_tree_detach

    /* Batch hide window + re-arrange current workspace */
    mov edi, ebx
    call emit_hide_win_pkt

    mov edi, r14d
    call bsp_arrange_ws_buf

    mov rdi, [bsp_focuses + 8*r14]
    mov esi, r14d
    call activate_node_focus

    /* Insert window into target workspace tree */
    mov edi, ebx
    mov esi, r12d
    call bsp_tree_insert_into_ws

    movdqu xmm0, [rsp]
    add rsp, 16
    pop rcx
    test cl, cl
    jz mw_done
    mov r9, [bsp_focuses + 8*r12]
    mov [r9 + NODE_FLAGS], cl
    test cl, 1
    jnz mw_done                 /* fullscreen: efw_fullscreen recomputes target mon_geom */
    mov edi, r14d
    call get_mon_for_ws
    shl eax, 4
    movq xmm1, [mon_geom + rax]
    mov edi, r12d
    call get_mon_for_ws
    shl eax, 4
    movq xmm2, [mon_geom + rax]
    psubd xmm2, xmm1
    paddd xmm0, xmm2
    movdqu [r9 + NODE_FIRST], xmm0

mw_done:
    ret

/*
 * emit_hide_win_pkt(edi = win_id, r15 = write cursor)
 * Serializes 20-byte off-screen ConfigureWindow packet (x = -9999, y = -9999)
 */
/*
 * present_workspace_buf(edi = ws_idx, r15 = write cursor)
 * Dirty-bit aware workspace restoration:
 * - Dirty (bit 8+ws_idx in ebp): full bsp_arrange_ws_buf + present_ws_flagged.
 * - Clean: 24-byte CWX|CWY|CWStackMode(Above) per window, zero synthetic ConfigureNotify!
 */
present_workspace_buf:
    cmp qword ptr [bsp_roots + 8*rdi], 0
    jz pwb_done
    lea ecx, [rdi + 8]
    bt ebp, ecx
    jnc restore_ws_clean
    push rdi
    call bsp_arrange_ws_buf
    pop rdi
    jmp present_ws_flagged

restore_ws_clean:
    mov r9d, edi
    xor esi, esi                /* pass 0 = tiled (Above old_ws), pass 1 = floating/fullscreen (Above tiled) */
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
    cmp byte ptr [r8 + NODE_FLAGS], 0
    setne al
    movzx eax, al
    cmp eax, esi
    jne rwc_next

    call flush_if_full
    mov eax, edx
    shl rax, 32
    or rax, (6 << 16) | 12
    mov [r15 + 0], rax
    mov dword ptr [r15 + 8], 0x43 /* CWX | CWY | CWStackMode */
    mov rax, [r8 + NODE_FIRST]
    mov [r15 + 12], rax
    mov dword ptr [r15 + 20], 0   /* stack_mode = Above */
    add r15, 24

rwc_next:
    add r8, 32
    dec ecx
    jnz rwc_loop
    inc esi
    cmp esi, 2
    jl rwc_pass
pwb_done:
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
 * Scans node_pool and emits 20-byte off-screen ConfigureWindow packets for all active windows in ws_idx.
 */
hide_ws_windows:
    mov rdi, [bsp_roots + 8*rbx]
    test rdi, rdi
    jz hww_done
    mov edi, [rdi + NODE_WIN]
    test edi, edi
    jnz emit_hide_win_pkt       /* O(1) Fast Path: single-window workspace */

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

    /* Window belongs to target workspace: serialize 20-byte off-screen packet */
    mov edi, eax
    call emit_hide_win_pkt

hww_next:
    add rdx, 32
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

    mov dword ptr [r15 + 20], (1 << 16) | 0     /* border_width = 0, class = InputOutput (1) */
    mov dword ptr [r15 + 24], 0                 /* visual = CopyFromParent (0) */
    mov dword ptr [r15 + 28], 0x00000a02        /* CWBackPixel | CWOverrideRedirect | CWEventMask */
    mov dword ptr [r15 + 32], BG_COLOR          /* background pixel (#000000) */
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

    /* 3. Pre-create 2 static GCs for X_ImageText8:
       - bar_gc + 0: active workspace digit GC (fg = BAR_ACTIVE_FG, bg = #000000)
       - bar_gc + 1: inactive workspace digit GC (fg = BAR_INACTIVE_FG, bg = #000000)
     */
    mov ecx, [rip + bar_gc]
    mov edx, [rip + bar_win + 0]
    mov rsi, 12                                 /* GCForeground (4) | GCBackground (8) */
    shl rsi, 32
    or rsi, rdx                                 /* rsi = (12 << 32) | bar_win */

    /* GC 0: Active text + background cell (24 bytes) */
    mov eax, ecx
    shl rax, 32
    or rax, (6 << 16) | 55
    mov [r15 + 0], rax
    mov [r15 + 8], rsi
    mov qword ptr [r15 + 16], BAR_ACTIVE_FG     /* fg = active white (#FFFFFF), bg = 0 */

    /* GC 1: Inactive text + background cell (24 bytes) */
    inc ecx
    mov eax, ecx
    shl rax, 32
    or rax, (6 << 16) | 55
    mov [r15 + 24], rax
    mov [r15 + 32], rsi
    mov qword ptr [r15 + 40], BAR_INACTIVE_FG   /* fg = inactive gray (#808080), bg = 0 */

    /* 4. SelectInput and set background color on root window (20 bytes) */
    mov eax, [rip + root_win]
    shl rax, 32
    or rax, (5 << 16) | 2                       /* Opcode 2: ChangeWindowAttributes (len=5) */
    mov [r15 + 48], rax
    mov qword ptr [r15 + 56], 0x00000802        /* CWBackPixel (0x2) | CWEventMask (0x800), pixel 0 */
    mov dword ptr [r15 + 64], 0x00180001        /* SubstructureRedirect | SubstructureNotify | KeyPress */
    add r15, 68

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
     * Batch QueryExtension "XINERAMA" (16 B) + 2x InternAtom (44 B) = 60 bytes in 1 atomic sys_write!
     * Eliminates an entire roundtrip and 2 syscalls during cold start.
     */
    mov dword ptr [rip + out_buf + 0], (4 << 16) | 98     /* Opcode 98, len 4 words */
    mov dword ptr [rip + out_buf + 4], 8                  /* name_len = 8 */
    mov rax, 0x414d4152454e4958                     /* "XINERAMA" */
    mov [rip + out_buf + 8], rax

    mov dword ptr [rip + out_buf + 16], (5 << 16) | 16    /* Opcode 16, only_if_exists=0, len=5 */
    mov dword ptr [rip + out_buf + 20], 12                /* name_len = 12 */
    mov rax, 0x4f544f52505f4d57                     /* "WM_PROTO" */
    mov [rip + out_buf + 24], rax
    mov dword ptr [rip + out_buf + 32], 0x534c4f43        /* "COLS" */

    mov dword ptr [rip + out_buf + 36], (6 << 16) | 16    /* Opcode 16, only_if_exists=0, len=6 */
    mov dword ptr [rip + out_buf + 40], 16                /* name_len = 16 */
    mov rax, 0x54454c45445f4d57                     /* "WM_DELET" */
    mov [rip + out_buf + 44], rax
    mov rax, 0x574f444e49575f45                     /* "E_WINDOW" */
    mov [rip + out_buf + 52], rax

    push SYS_WRITE
    pop rax
    mov edi, r13d
    mov esi, offset out_buf
    push 60
    pop rdx
    syscall

    /* Read all 3 replies (32 + 32 + 32 = 96 bytes) with full drain */
    mov edi, r13d
    xor ebx, ebx
pipe_replies_loop:
    xor eax, eax                /* SYS_READ = 0 */
    lea rsi, [in_buf + rbx]
    mov edx, 96
    sub edx, ebx
    syscall
    test eax, eax
    jle mon_detect_done
    add ebx, eax
    cmp ebx, 96
    jl pipe_replies_loop

    /* Store ICCCM atoms immediately */
    mov eax, [rip + in_buf + 40]
    mov [rip + atom_wm_proto], eax
    mov eax, [rip + in_buf + 72]
    mov [rip + atom_wm_del], eax

    cmp byte ptr [rip + in_buf], 1            /* QueryExtension Success? */
    jne mon_detect_done
    cmp byte ptr [rip + in_buf + 8], 0        /* present? */
    je mon_detect_done

    movzx r12d, byte ptr [rip + in_buf + 9]    /* opcode base */

    /* Send XineramaQueryScreens (opcode, minor 5, len 1 word) */
    /* byte 0 = opcode (ebx), byte 1 = minor (5), byte 2..3 = len (1) */
    mov eax, (1 << 16) | (5 << 8)
    or eax, r12d
    mov [rip + out_buf + 0], eax

    push SYS_WRITE
    pop rax
    mov esi, offset out_buf
    mov dl, 4                   /* rdi still == r13d, edx was 96 (< 256)! */
    syscall

    /* Read reply header + screens (up to 48 bytes) in ONE atomic syscall! */
    xor ebx, ebx
qscreens_read_loop:
    xor eax, eax                /* SYS_READ = 0 */
    lea rsi, [in_buf + rbx]
    mov edx, 48
    sub edx, ebx
    syscall
    test eax, eax
    jle mon_detect_done
    add ebx, eax
    cmp ebx, 32
    jl qscreens_read_loop

    cmp byte ptr [rip + in_buf], 1            /* Success reply? */
    jne mon_detect_done

    mov ecx, [rip + in_buf + 8]               /* number of screens */
    cmp ecx, 2
    jl mon_detect_done                  /* 0 or 1 screen: default mon_geom already set */

    /* If num_screens >= 2, ensure we have all 48 bytes (32 header + 16 screens) */
    cmp ebx, 48
    jl qscreens_read_loop

    /* Monitor 0 (at in_buf + 32) */
    movsx eax, word ptr [rip + in_buf + 32]   /* x_org */
    movsx edx, word ptr [rip + in_buf + 34]   /* y_org */
    shl rdx, 32
    or rax, rdx
    mov [rip + mon_geom + 0], rax             /* writes x and y in 1 64-bit store */

    movzx eax, word ptr [rip + in_buf + 36]   /* width */
    movzx edx, word ptr [rip + in_buf + 38]   /* height */
    shl rdx, 32
    or rax, rdx
    mov [rip + mon_geom + 8], rax             /* writes w and h in 1 64-bit store */

    /* Monitor 1 (at in_buf + 40) */
    movsx eax, word ptr [rip + in_buf + 40]   /* x_org */
    movsx edx, word ptr [rip + in_buf + 42]   /* y_org */
    shl rdx, 32
    or rax, rdx
    mov [rip + mon_geom + 16], rax            /* writes x and y in 1 64-bit store */

    movzx eax, word ptr [rip + in_buf + 44]   /* width */
    movzx edx, word ptr [rip + in_buf + 46]   /* height */
    shl rdx, 32
    or rax, rdx
    mov [rip + mon_geom + 24], rax            /* writes w and h in 1 64-bit store */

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
    mov rax, [rip + free_node_head]
    test rax, rax
    jz hm_no_space
    cmp qword ptr [rax + NODE_FIRST], 0
    jne 2f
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
    mov ecx, [mon_geom + rax + 0]   /* mon_x */
    mov esi, [mon_geom + rax + 4]   /* mon_y */
    mov r8d, [mon_geom + rax + 8]   /* mon_w */
    mov r9d, [mon_geom + rax + 12]  /* mon_h */

    /* Desired floating menu size: 400 x 300 centered on active monitor */
    sub r8d, MENU_W
    shr r8d, 1
    add ecx, r8d                    /* ecx = fx */
    sub r9d, MENU_H
    shr r9d, 1
    add esi, r9d                    /* esi = fy */

    shl rsi, 32
    mov ecx, ecx
    or rcx, rsi
    movq xmm0, rcx
    mov rax, (MENU_H << 32) | MENU_W
    movq xmm1, rax
    punpcklqdq xmm0, xmm1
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
    mov rdi, [bsp_focuses + 8*r14]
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

    mov rdi, [bsp_roots + 8*r8]
    test rdi, rdi
    jnz ws_split_leaf

    /* First window on this workspace becomes root */
    mov [bsp_roots + 8*r8], r9
    jmp ws_insert_done

ws_split_leaf:
    mov r10, [bsp_focuses + 8*r8]
    test r10, r10
    jnz ws_has_focus
    call bsp_first_leaf
    mov r10, rax
ws_has_focus:
    call alloc_node
    mov r11, rax               /* r11 = new split node */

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
    mov rax, [r10 + NODE_PARENT]
    test rax, rax
    jz ws_apply_split
    movzx ecx, byte ptr [rax + NODE_INFO]
    xor ecx, 1
    and ecx, 1

ws_apply_split:
    lea edx, [r8 + r8]          /* ws_idx << 1 */
    or cl, dl                   /* pack (ws_idx << 1) | split_type into 1 byte! */
    mov [r11 + NODE_INFO], cl
    mov rax, [r10 + NODE_PARENT]
    mov [r11 + NODE_PARENT], rax

    mov [r11 + NODE_FIRST], r10
    mov [r11 + NODE_SECOND], r9
    mov [r10 + NODE_PARENT], r11
    mov [r9 + NODE_PARENT], r11

    /* Branchless parent / root slot selection */
    lea rcx, [bsp_roots + 8*r8] /* Default target: &bsp_roots[ws_idx] */

    test rax, rax
    jz ws_link_done             /* If no parent, r11 becomes new root */

    /* Parent exists: select first or second child slot branchlessly via cmove */
    lea rdx, [rax + NODE_FIRST]
    lea rcx, [rax + NODE_SECOND]
    cmp [rdx], r10
    cmove rcx, rdx              /* If first == r10, rcx = &parent->first, else &parent->second */

ws_link_done:
    mov [rcx], r11              /* Link new split node into parent or root slot */

ws_insert_done:
    mov [bsp_focuses + 8*r8], r9
    mov rdi, r9
    call bsp_update_history

    /* Eager O(1) Cache Registration */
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

    /* Eager Invalidation from MRU and Hash Table */
    mov edi, [r8 + NODE_WIN]
    call win_cache_evict
    mov dword ptr [r8 + NODE_WIN], 0    /* Clear window ID so free/detached nodes never match linear scan */

    mov r10, [r8 + NODE_PARENT]
    test r10, r10
    jnz td_has_parent

    /* Removing root: push leaf node (r8) onto O(1) free-list! (r10 == 0) */
    mov rax, [rip + free_node_head]
    mov [r8 + NODE_FIRST], rax
    mov [rip + free_node_head], r8

    mov [bsp_roots + 8*r9], r10
    mov [bsp_focuses + 8*r9], r10
    ret

td_has_parent:
    /* Branchless sibling selection: if (first == r8) sibling = second */
    mov r11, [r10 + NODE_FIRST]
    mov rax, [r10 + NODE_SECOND]
    cmp r11, r8
    cmove r11, rax

    mov rax, [r10 + NODE_PARENT]
    mov [r11 + NODE_PARENT], rax

    /* Branchless grandparent / root slot selection */
    lea rcx, [bsp_roots + 8*r9] /* Default target: &bsp_roots[ws_idx] */

    test rax, rax
    jz td_store_sib             /* If no grandparent, update bsp_roots directly */

    /* Grandparent exists: select first or second child slot branchlessly */
    lea rdx, [rax + NODE_FIRST]
    lea rcx, [rax + NODE_SECOND]
    cmp [rdx], r10
    cmove rcx, rdx

td_store_sib:
    mov [rcx], r11              /* Relink promoted sibling */
    mov rdi, r11
    call bsp_first_leaf
    cmp [bsp_focuses + 8*r9], r8            /* only move focus if the detached leaf was focused */
    jne td_done
    mov [bsp_focuses + 8*r9], rax

td_done:
    /* Push both detached leaf (r8) and split parent (r10) onto O(1) free-list! */
    mov rax, [rip + free_node_head]
    mov [r10 + NODE_FIRST], rax
    mov [r8 + NODE_FIRST], r10
    mov [rip + free_node_head], r8
    ret

/*
 * alloc_node() -> rax = pointer to new 32-byte aligned node
 * Zero-Overhead Fast-Path Allocator:
 * - Fresh nodes: Bump allocator in zero-initialized .bss pool (5 instructions, 0 zeroing stalls)
 * - Recycled nodes: O(1) L1-hot Free-List pop with atomic vector reset
 */
alloc_node:
    mov rax, [rip + free_node_head]
    test rax, rax
    jnz 1f
    mov eax, [rip + node_idx]
    inc dword ptr [rip + node_idx]
    shl rax, 5
    lea rax, [node_pool + rax]
    ret
1:
    mov rdx, [rax + NODE_FIRST]
    mov [rip + free_node_head], rdx
    pxor xmm0, xmm0
    movdqa [rax + 0], xmm0
    movdqa [rax + 16], xmm0
    ret

bsp_first_leaf:
    test rdi, rdi
    jz bfl_null
bfl_loop:
    cmp dword ptr [rdi + NODE_WIN], 0
    jne bfl_found
    mov rdi, [rdi + NODE_FIRST]
    test rdi, rdi
    jnz bfl_loop
bfl_null:
    xor eax, eax
    ret
bfl_found:
    mov rax, rdi
    ret

/*
 * win_cache_put(edi = win_id, rsi = node_ptr)
 * Atomically registers window in 1-cycle MRU cache and 32-entry Direct Hash Table.
 * Clobbers: edx, rcx. Preserves all other registers.
 */
win_cache_put:
    test edi, edi
    jz 1f
    mov [rip + win_mru_id], edi
    mov [rip + win_mru_node], rsi
    mov edx, edi
    shr edx, 21
    xor edx, edi
    and edx, 31
    lea rcx, [win_hash_tab + 8*rdx]
    mov [rcx + 0], edi
    mov edx, esi
    sub edx, offset node_pool
    mov [rcx + 4], edx
1:  ret

/*
 * win_cache_evict(edi = win_id)
 * Atomically invalidates window from MRU and Hash Table.
 * Clobbers: edx, rcx. Preserves all other registers.
 */
win_cache_evict:
    test edi, edi
    jz 1f
    cmp edi, [rip + win_mru_id]
    jne 2f
    mov dword ptr [rip + win_mru_id], 0
2:
    mov edx, edi
    shr edx, 21
    xor edx, edi
    and edx, 31
    lea rcx, [win_hash_tab + 8*rdx]
    cmp [rcx + 0], edi
    jne 1f
    mov dword ptr [rcx + 0], 0
1:  ret

/*
 * bsp_find_win_global(esi = win_id) -> rax = leaf_node, ecx = ws_idx (or rax=0 if not found)
 * Ultra-fast O(1) global window lookup across all workspaces.
 */
bsp_find_win_global:
    test esi, esi
    jz bfwg_null

    /* 1. Fast Path: 1-entry MRU Cache (~1 cycle) */
    cmp esi, [rip + win_mru_id]
    jne bfwg_check_hash
    mov rax, [rip + win_mru_node]
    cmp [rax + NODE_WIN], esi
    je bfwg_ret
    mov dword ptr [rip + win_mru_id], 0

    /* 2. O(1) Path: 32-entry Compact 8-byte Direct Hash Table (~3 cycles, 256 B) */
bfwg_check_hash:
    mov eax, esi
    shr eax, 21
    xor eax, esi
    and eax, 31
    lea rdx, [win_hash_tab + 8*rax]
    cmp [rdx + 0], esi
    jne bfwg_scan_fallback
    mov eax, [rdx + 4]
    lea rax, [node_pool + rax]
    cmp [rax + NODE_WIN], esi
    jne bfwg_hash_inv
    /* HIT: Promote to MRU */
    mov [rip + win_mru_id], esi
    mov [rip + win_mru_node], rax
bfwg_ret:
    movzx ecx, byte ptr [rax + NODE_INFO]
    shr ecx, 1
    and ecx, 0xF
    ret

bfwg_hash_inv:
    mov dword ptr [rdx + 0], 0

    /* 3. Fallback: Flat L1 linear scan of node_pool (zero stack, zero recursion) */
bfwg_scan_fallback:
    mov ecx, [rip + node_idx]         /* total nodes allocated so far (<= 128) */
    test ecx, ecx
    jz bfwg_null
    mov edx, offset node_pool

bfwg_scan_loop:
    cmp [rdx + NODE_WIN], esi
    je bfwg_found
    add rdx, 32                 /* 32 bytes per node */
    dec ecx
    jnz bfwg_scan_loop

bfwg_not_found:
bfwg_null:
    xor eax, eax
    ret

bfwg_found:
    mov edi, esi
    mov rsi, rdx                /* rsi = leaf node pointer */
    call win_cache_put
    mov rax, rsi
    jmp bfwg_ret

/*
 * bsp_update_history(rdi = focused_leaf_node)
 * Ascends from leaf to root, recording which child branch was active in bit 7 of parent's NODE_INFO:
 * bit 7 = 0 if FIRST child was active, bit 7 = 1 (0x80) if SECOND child was active.
 */
bsp_update_history:
    test rdi, rdi
    jz buh_ret
buh_loop:
    mov rax, [rdi + NODE_PARENT]
    test rax, rax
    jz buh_ret
    /* Branchless bit-setting: bit 7 = (child != FIRST) << 7 */
    cmp [rax + NODE_FIRST], rdi
    setne cl
    shl cl, 7
    and byte ptr [rax + NODE_INFO], 0x7F    /* Clear bit 7 */
    or byte ptr [rax + NODE_INFO], cl       /* Set bit 7 branchlessly */
    mov rdi, rax
    jmp buh_loop
buh_ret:
    ret

/*
 * bsp_arrange_ws_buf(edi = ws_idx, r15 = write cursor)
 * Appends ConfigureWindow (32 bytes) packets for all windows in ws_idx to [r15].
 * Frameless Zero-Stack tail dispatch into bsp_arrange_node.
 */
bsp_arrange_ws_buf:
    cmp dword ptr [rip + arrange_only], 0
    jne 1f
    lea ecx, [rdi + 8]
    btr ebp, ecx                /* workspace geometry will now be clean */
1:  mov r8, [bsp_roots + 8*rdi] /* r8 = root node */
    test r8, r8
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
 * Writes 32-byte ConfigureWindow packets to [r15] cursor.
 * Vectorized layout engine: all 4 spatial dimensions [x, y, w, h] packed in 128-bit XMM.
 */
bsp_arrange_node:
    mov edx, [rdi + NODE_WIN]
    test edx, edx
    jz do_ws_split
    cmp byte ptr [rdi + NODE_FLAGS], 0
    jne arrange_ws_done                      /* fullscreen/floating leaf: keeps own geometry */
    mov eax, [rip + arrange_only]
    test eax, eax
    jz 1f
    cmp eax, edx
    jne arrange_ws_done                      /* targeted arrange: skip every other window */
1:
    call flush_if_full
    movdqu [rdi + NODE_FIRST], xmm0          /* cache [x, y, w, h] in leaf node */

    /* 1. Leaf window: 32 bytes ConfigureWindow */
    mov eax, edx
    shl rax, 32
    or rax, (8 << 16) | 12                   /* Opcode 12, len = 8 words */
    mov [r15 + 0], rax                       /* 64-bit store: header + win_id */
    mov dword ptr [r15 + 8], 31              /* value_mask: CWX|CWY|CWWidth|CWHeight|CWBorderWidth */
    movups [r15 + 12], xmm0                  /* SIMD 128-bit store: [x, y, w, h] written all at once! */
    mov dword ptr [r15 + 28], BORDER_PX       /* border_width */
    cmp edx, [rip + warp_win]
    jne 3f
    mov eax, [r15 + 20]                      /* record center of this window (root coords) */
    shr eax, 1
    add eax, [r15 + 12]
    mov [rip + warp_x], eax
    mov eax, [r15 + 24]
    shr eax, 1
    add eax, [r15 + 16]
    mov [rip + warp_y], eax
3:
    /* 2. ICCCM Synthetic ConfigureNotify via X_SendEvent (44 bytes) */
    mov rax, rdx
    shl rax, 32
    or rax, (11 << 16) | 25                  /* Opcode 25: X_SendEvent (len=11 words) */
    mov [r15 + 32], rax                      /* destination = win_id */
    mov rcx, (22 << 32) | 0x00020000
    mov [r15 + 40], rcx                      /* event_mask = StructureNotifyMask, type = 22 */
    mov rax, rdx
    shl rax, 32
    or rax, rdx
    mov [r15 + 48], rax                      /* event = win_id, window = win_id */
    mov dword ptr [r15 + 56], 0              /* aboveSibling = None (0) */
    packssdw xmm0, xmm0                      /* Pack 4x INT32 [x, y, w, h] to 4x INT16 */
    movq [r15 + 60], xmm0                    /* Store [x, y, w, h] (8 bytes) */
    mov qword ptr [r15 + 68], BORDER_PX       /* border_width, override = 0, pad = 0 */
    add r15, 76
    ret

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
    mov rdi, [rdi + NODE_FIRST]
    call bsp_arrange_node

    /* Dispatch Child 2 (zero recomputation!) */
    mov rdi, [rsp + 16]                      /* Parent node */
    mov rdi, [rdi + NODE_SECOND]
    movups xmm0, [rsp]                       /* Child 2 rect */
    add rsp, 24                              /* Clean up frame + parent (16 + 8) */
    jmp bsp_arrange_node                     /* Pure Tail Call! */


/*
 * bsp_node_in_direction(rdi = start_leaf, esi = orient, edx = dir)
 * True 2D BSP Tree Directional Traversal (Zero-Stack Frameless)
 * orient: 0 = Vertical (h/l), 1 = Horizontal (k/j)
 * dir:    0 = Left / Up (first), 1 = Right / Down (second)
 * Scratch registers used: rdi, esi, edx, r8, r9, rax
 */
bsp_node_in_direction:
    test rdi, rdi
    jz nid_null
    cmp dword ptr [rdi + NODE_WIN], 0
    je nid_null

nid_climb:
    mov r8, [rdi + NODE_PARENT]
    test r8, r8
    jz nid_null                 /* Reached root without finding matching split */

    /* Check parent split orientation (bit 0 of NODE_INFO) */
    movzx eax, byte ptr [r8 + NODE_INFO]
    and eax, 1
    cmp eax, esi
    jne nid_climb_next

    /* Branchless check: on_first == (dir != 0) -> crosses boundary */
    cmp [r8 + NODE_FIRST], rdi
    sete al
    cmp al, dl
    je nid_found_branch

nid_climb_next:
    mov rdi, r8
    jmp nid_climb

nid_found_branch:
    /* Branchless child selection: edx == 0 ? first : second */
    mov r9, [r8 + NODE_SECOND]
    mov rax, [r8 + NODE_FIRST]
    test edx, edx
    cmovz r9, rax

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
    test byte ptr [r9 + NODE_INFO], 0x80
    mov rax, [r9 + NODE_SECOND]
    mov r9, [r9 + NODE_FIRST]
    cmovnz r9, rax
    jmp dive_down

dive_same_orient:
    /* Same orientation: take opposite side of dir to land on closest neighbor branchlessly */
    mov rax, [r9 + NODE_FIRST]
    mov r9, [r9 + NODE_SECOND]
    test edx, edx
    cmovnz r9, rax
    jmp dive_down

nid_success:
    mov rax, r9
    ret

nid_null:
    xor eax, eax
    ret

exit_clean:
    xor edi, edi
    jmp do_exit

exit_fail:
    push 1
    pop rdi

do_exit:
    push rdi
    call kill_xorg
    pop rdi
    push SYS_EXIT
    pop rax
    syscall

/* kill_xorg: if we spawned Xorg, SIGTERM it and reap it */
kill_xorg:
    mov rdi, [rip + xorg_pid]
    test rdi, rdi
    jle 1f
    push 62                     /* SYS_KILL */
    pop rax
    push 15                     /* SIGTERM */
    pop rsi
    syscall
    mov rdi, [rip + xorg_pid]
    push SYS_WAIT4
    pop rax
    xor esi, esi
    xor edx, edx
    xor r10d, r10d
    syscall
    mov qword ptr [rip + xorg_pid], 0
1:  ret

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
2:  push SYS_FORK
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

cmd_menu:
    .asciz "f=$HOME/dotfiles/scripts/nviciod.sh;[ -x \"$f\" ]||f=$HOME/dotfile/dmenuscript;[ -x \"$f\" ]&&exec \"$f\";exec fiftasm"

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
mon_geom:       .space 32
bsp_roots:      .space 72       /* 9 x 8 bytes pointers */
bsp_focuses:    .space 72       /* 9 x 8 bytes pointers */
free_node_head: .quad 0         /* O(1) recycled BSP node free-list head */
win_mru_node:   .quad 0
saved_envp:     .quad 0
saved_path:     .quad 0
term_path_hint: .quad 0         /* O(1) cached PATH entry for fiftasm */
xorg_pid:       .quad 0
drag_last_coords: .quad 0       /* Last rendered (Y<<32)|X or (H<<32)|W for Zero-Delta filtering */
drag_node:      .quad 0         /* Leaf node pointer of window being dragged */
win_hash_tab:   .space 256      /* 32 entries * 8 bytes (win_id, node_pool byte offset) */
env_buf:        .space 152      /* Up to 18 env vars + DISPLAY=:0 + NULL for TTY login */

root_win:       .long 0
bar_win:        .long 0, 0      /* bar_win for Monitor 0 and Monitor 1 */
bar_gc:         .long 0         /* base GC ID (bar_gc+0=active, +1=inactive) */
atom_wm_proto:  .long 0         /* WM_PROTOCOLS atom */
atom_wm_del:    .long 0         /* WM_DELETE_WINDOW atom */
last_focused_win: .long 0       /* Last window with active border (for de-focus) */
last_unmapped_win: .long 0      /* Last detached XID for O(1) DestroyNotify deduplication */
win_mru_id:     .long 0
node_idx:       .long 0
ev_q_head:      .long 0         /* Current read offset in event_queue */
ev_q_tail:      .long 0         /* Total bytes available in event_queue */
last_kill_win:  .long 0         /* Last window where kill was requested */
menu_win:       .long 0         /* Floating menu window XID spawned by Mod+d */
warp_win:       .long 0         /* != 0: bsp_arrange_node records this window's center */
warp_x:         .long 0
warp_y:         .long 0
arrange_only:   .long 0         /* != 0: bsp_arrange_node only emits for this window */
drag_win:       .long 0         /* Target window being moved or resized */
drag_btn:       .long 0         /* 1 = Move (Button 1), 3 = Resize (Button 3) */
drag_off_x:     .long 0         /* Relative click X offset inside window */
drag_off_y:     .long 0         /* Relative click Y offset inside window */
drag_orig_w:    .long 0         /* Window W at drag start */
drag_orig_h:    .long 0         /* Window H at drag start */
drag_start_x:   .long 0         /* Mouse Root X at drag start */
drag_start_y:   .long 0         /* Mouse Root Y at drag start */
menu_pending:   .byte 0         /* 1 when next MapRequest belongs to Mod+d launcher */
mon_cur_ws:     .byte 0, 0      /* Currently visible workspace index per monitor */

/*
 * Shared I/O Buffer (768 B) + event_queue (384 B = 12 events) + node_pool (2048 B = 64 nodes):
 * Setup reads up to 1024 B into in_buf safely overflow into adjacent event_queue before event_loop!
 * Strict W^X ELF: 2 R-X pages (code+rodata) + 1 single 4 KB RW- page (.data + ALL .bss <= 4096 B)!
 */
.align 16
out_buf:
in_buf:         .space 768
event_queue:    .space 384      /* Buffer for up to 12 X11 events (32 bytes each) */

/* 64 nodes of 32 bytes = 2048 bytes (16-byte aligned for movdqa!) */
.align 16
node_pool:      .space 2048
