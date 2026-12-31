/*
 * fimenuasm.asm - Pure x86_64 Assembly dmenu-5.4 rewrite
 *
 * Zero C, zero libc, zero external libraries.
 * Speaks raw X11 wire protocol over /tmp/.X11-unix/X<N> using Linux syscalls.
 *
 * Supported flags (dmenu-5.4 compatible):
 *   -b          appear at the bottom of the screen
 *   -i          match menu items case-insensitively
 *   -l <lines>  list items vertically with the given number of lines
 *   -p <prompt> prompt to be displayed to the left of the input field
 *   -v          print version and exit
 */

.global _start
.intel_syntax noprefix

/* Linux x86_64 syscalls */
.equ SYS_READ,    0
.equ SYS_WRITE,   1
.equ SYS_CLOSE,   3
.equ SYS_POLL,    7
.equ SYS_MMAP,    9
.equ SYS_SOCKET,  41
.equ SYS_CONNECT, 42
.equ SYS_EXIT,    60

.equ AF_UNIX,     1
.equ SOCK_STREAM, 1
.equ PROT_READ,   1
.equ PROT_WRITE,  2
.equ MAP_PRIVATE, 2
.equ MAP_ANON,    0x20

/* X11 constants */
.equ X_CREATE_WINDOW,   1
.equ X_MAP_WINDOW,      8
.equ X_GRAB_KEYBOARD,   31
.equ X_UNGRAB_KEYBOARD, 32
.equ X_OPEN_FONT,       45
.equ X_CREATE_GC,       55
.equ X_POLY_FILL_RECT,  70
.equ X_IMAGE_TEXT8,     76
.equ X_GET_KBD_MAPPING, 101

.equ EV_KEY_PRESS,      2
.equ EV_EXPOSE,         12

/* Colors (dmenu-5.4 defaults + white border) */
.equ COL_NORM_FG, 0xbbbbbb
.equ COL_NORM_BG, 0x222222
.equ COL_SEL_FG,  0xeeeeee
.equ COL_SEL_BG,  0x005577
.equ COL_BORDER,  0xffffff

/* Editable window geometry (centered) & layout constants */
.equ MENU_W,      500
.equ MENU_H,      300
.equ BORDER_PX,   2
.equ CHAR_W,      6
.equ CHAR_H,      13
.equ LINE_H,      20
.equ TEXT_Y_OFF,  14
.equ PAD_X,       8

/* Buffer sizes */
.equ STDIN_CAP,   (1024 * 1024)     /* 1 MB stdin buffer */
.equ MAX_ITEMS,   65536             /* max 65536 lines */
.equ INPUT_CAP,   1024

/* X11 KeySyms */
.equ XK_BackSpace, 0xff08
.equ XK_Tab,       0xff09
.equ XK_Return,    0xff0d
.equ XK_Escape,    0xff1b
.equ XK_Home,      0xff50
.equ XK_Left,      0xff51
.equ XK_Up,        0xff52
.equ XK_Right,     0xff53
.equ XK_Down,      0xff54
.equ XK_End,       0xff57
.equ XK_KP_Enter,  0xff8d

.section .rodata
str_version:    .ascii "fimenuasm-5.4\n"
.equ str_version_len, . - str_version

str_x11_prefix: .ascii "/tmp/.X11-unix/X"
.equ str_x11_prefix_len, . - str_x11_prefix

str_font:       .ascii "fixed"
.equ str_font_len, . - str_font

str_display:    .ascii "DISPLAY="

.section .data
.align 4
x_fd:           .long -1
x_screen_w:     .long 800
x_screen_h:     .long 600
x_min_keycode:  .long 8
x_max_keycode:  .long 255
x_win_w:        .long MENU_W
x_win_h:        .long MENU_H

.section .bss
.align 8
argc:           .quad 0
argv:           .quad 0
envp:           .quad 0

/* CLI options */
opt_bottom:     .byte 0
opt_icase:      .byte 0
.align 4
opt_lines:      .long 0
.align 8
opt_prompt:     .quad 0
opt_prompt_len: .long 0
.align 4

/* X11 connection state */
x_rid_base:     .long 0
x_rid_next:     .long 0
x_root:         .long 0
x_visual:       .long 0
x_syms_per_kc:  .long 0

x_win:          .long 0
x_font:         .long 0
x_gc_norm:      .long 0
x_gc_sel:       .long 0

/* Data pointers */
.align 8
stdin_buf:      .quad 0
stdin_len:      .quad 0
items_ptr:      .quad 0             /* array of char* */
items_cnt:      .long 0
.align 8
matches_ptr:    .quad 0             /* array of char* */
matches_cnt:    .long 0
sel_idx:        .long 0
scroll_idx:     .long 0

/* Input line */
input_buf:      .space INPUT_CAP
input_len:      .long 0
cursor_pos:     .long 0

/* X11 Keymap (256 * 8 * 4 bytes = 8192 bytes) */
.align 4
keymap:         .space 8192

/* X11 I/O scratch buffers */
.align 4
x_req_buf:      .space 4096
x_rep_buf:      .space 16384
sockaddr_un:    .space 110

.section .text

/* ============================================================================
 * _start(argc, argv, envp)
 * ============================================================================ */
_start:
    mov     rax, [rsp]
    mov     [rip + argc], rax
    lea     rbx, [rsp + 8]
    mov     [rip + argv], rbx
    lea     rcx, [rbx + rax*8 + 8]
    mov     [rip + envp], rcx

    call    parse_args
    call    read_stdin
    call    x11_connect
    call    x11_setup_ui
    call    x11_load_keymap
    call    x11_grab_keyboard
    call    match_items
    call    draw_menu

event_loop:
    /* Read 32-byte X11 event */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 32
    call    read_exact
    test    rax, rax
    js      exit_fail

    movzx   eax, byte ptr [rip + x_rep_buf]
    and     eax, 0x7f
    cmp     eax, EV_EXPOSE
    je      .L_on_expose
    cmp     eax, EV_KEY_PRESS
    je      .L_on_key
    jmp     event_loop

.L_on_expose:
    cmp     byte ptr [rip + x_rep_buf + 30], 0  /* count == 0? */
    jne     event_loop
    call    draw_menu
    jmp     event_loop

.L_on_key:
    call    handle_keypress
    jmp     event_loop

/* ============================================================================
 * parse_args
 * ============================================================================ */
parse_args:
    mov     r12, 1                      /* i = 1 */
    mov     r13, [rip + argc]
    mov     r14, [rip + argv]
.L_arg_loop:
    cmp     r12, r13
    jge     .L_arg_done
    mov     rdi, [r14 + r12*8]
    cmp     byte ptr [rdi], '-'
    jne     .L_arg_next
    movzx   eax, byte ptr [rdi + 1]
    cmp     byte ptr [rdi + 2], 0
    jne     .L_arg_next

    cmp     al, 'b'
    je      .L_flag_b
    cmp     al, 'i'
    je      .L_flag_i
    cmp     al, 'v'
    je      .L_flag_v
    cmp     al, 'l'
    je      .L_flag_l
    cmp     al, 'p'
    je      .L_flag_p
    jmp     .L_arg_next

.L_flag_b:
    mov     byte ptr [rip + opt_bottom], 1
    jmp     .L_arg_next
.L_flag_i:
    mov     byte ptr [rip + opt_icase], 1
    jmp     .L_arg_next
.L_flag_v:
    mov     eax, SYS_WRITE
    mov     edi, 1
    lea     rsi, [rip + str_version]
    mov     edx, str_version_len
    syscall
    xor     edi, edi
    mov     eax, SYS_EXIT
    syscall
.L_flag_l:
    inc     r12
    cmp     r12, r13
    jge     .L_arg_done
    mov     rdi, [r14 + r12*8]
    call    parse_uint
    mov     [rip + opt_lines], eax
    jmp     .L_arg_next
.L_flag_p:
    inc     r12
    cmp     r12, r13
    jge     .L_arg_done
    mov     rdi, [r14 + r12*8]
    mov     [rip + opt_prompt], rdi
    call    strlen
    mov     [rip + opt_prompt_len], eax
.L_arg_next:
    inc     r12
    jmp     .L_arg_loop
.L_arg_done:
    ret

/* ============================================================================
 * read_stdin - mmap buffers, read all of fd 0, split by '\n'
 * ============================================================================ */
read_stdin:
    /* mmap stdin_buf (1 MB) */
    xor     edi, edi
    mov     esi, STDIN_CAP
    mov     edx, PROT_READ | PROT_WRITE
    mov     r10d, MAP_PRIVATE | MAP_ANON
    mov     r8d, -1
    xor     r9d, r9d
    mov     eax, SYS_MMAP
    syscall
    mov     [rip + stdin_buf], rax

    /* mmap items_ptr (512 KB) */
    xor     edi, edi
    mov     esi, MAX_ITEMS * 8
    mov     edx, PROT_READ | PROT_WRITE
    mov     r10d, MAP_PRIVATE | MAP_ANON
    mov     r8d, -1
    xor     r9d, r9d
    mov     eax, SYS_MMAP
    syscall
    mov     [rip + items_ptr], rax

    /* mmap matches_ptr (512 KB) */
    xor     edi, edi
    mov     esi, MAX_ITEMS * 8
    mov     edx, PROT_READ | PROT_WRITE
    mov     r10d, MAP_PRIVATE | MAP_ANON
    mov     r8d, -1
    xor     r9d, r9d
    mov     eax, SYS_MMAP
    syscall
    mov     [rip + matches_ptr], rax

    /* read loop */
    mov     r12, [rip + stdin_buf]
    xor     r13, r13                    /* total bytes */
.L_read_loop:
    mov     eax, STDIN_CAP - 1
    sub     eax, r13d
    jle     .L_read_eof
    mov     edx, eax
    lea     rsi, [r12 + r13]
    xor     edi, edi                    /* fd 0 */
    mov     eax, SYS_READ
    syscall
    test    rax, rax
    jle     .L_read_eof
    add     r13, rax
    jmp     .L_read_loop

.L_read_eof:
    mov     byte ptr [r12 + r13], 0
    mov     [rip + stdin_len], r13

    /* Split into lines */
    xor     ebx, ebx                    /* count */
    mov     r14, [rip + items_ptr]
    test    r13, r13
    jz      .L_split_done

    mov     rsi, r12                    /* current line start */
    xor     rcx, rcx                    /* idx */
.L_split_loop:
    cmp     rcx, r13
    jge     .L_split_tail
    cmp     byte ptr [r12 + rcx], '\n'
    jne     .L_split_next
    mov     byte ptr [r12 + rcx], 0
    cmp     ebx, MAX_ITEMS
    jge     .L_split_done
    mov     [r14 + rbx*8], rsi
    inc     ebx
    lea     rsi, [r12 + rcx + 1]
.L_split_next:
    inc     rcx
    jmp     .L_split_loop

.L_split_tail:
    cmp     rsi, r12
    jb      .L_split_done
    lea     rax, [r12 + r13]
    cmp     rsi, rax
    jae     .L_split_done
    cmp     ebx, MAX_ITEMS
    jge     .L_split_done
    mov     [r14 + rbx*8], rsi
    inc     ebx
.L_split_done:
    mov     [rip + items_cnt], ebx
    ret

/* ============================================================================
 * x11_connect - connect to /tmp/.X11-unix/X<N> and read setup reply
 * ============================================================================ */
x11_connect:
    /* Find DISPLAY= in envp */
    mov     r12, [rip + envp]
    xor     r13d, r13d                  /* default display = "0" */
.L_env_loop:
    mov     rdi, [r12]
    test    rdi, rdi
    jz      .L_env_done
    lea     rsi, [rip + str_display]
    mov     ecx, 8
    repe    cmpsb
    je      .L_env_found
    add     r12, 8
    jmp     .L_env_loop
.L_env_found:
    /* rdi points right after "DISPLAY=" */
.L_find_colon:
    movzx   eax, byte ptr [rdi]
    test    al, al
    jz      .L_env_done
    cmp     al, ':'
    je      .L_got_colon
    inc     rdi
    jmp     .L_find_colon
.L_got_colon:
    inc     rdi
    mov     r13, rdi                    /* display number string */
.L_env_done:

    /* Build sockaddr_un */
    lea     rdi, [rip + sockaddr_un]
    mov     word ptr [rdi], AF_UNIX
    add     rdi, 2
    lea     rsi, [rip + str_x11_prefix]
    mov     ecx, str_x11_prefix_len
    rep     movsb
    test    r13, r13
    jz      .L_disp_zero
.L_copy_disp:
    movzx   eax, byte ptr [r13]
    cmp     al, '.'
    je      .L_disp_end
    test    al, al
    jz      .L_disp_end
    stosb
    inc     r13
    jmp     .L_copy_disp
.L_disp_zero:
    mov     al, '0'
    stosb
.L_disp_end:
    mov     byte ptr [rdi], 0
    lea     rax, [rip + sockaddr_un]
    sub     rdi, rax
    mov     r14, rdi                    /* addrlen */

    /* socket(AF_UNIX, SOCK_STREAM, 0) */
    mov     edi, AF_UNIX
    mov     esi, SOCK_STREAM
    xor     edx, edx
    mov     eax, SYS_SOCKET
    syscall
    test    rax, rax
    js      exit_fail
    mov     [rip + x_fd], eax

    /* connect */
    mov     edi, eax
    lea     rsi, [rip + sockaddr_un]
    mov     rdx, r14
    mov     eax, SYS_CONNECT
    syscall
    test    rax, rax
    js      exit_fail

    /* Send X11 setup request (12 bytes: 'l', 0, 11, 0, 0, 0, 0, 0, 0, 0, 0, 0) */
    lea     rdi, [rip + x_req_buf]
    mov     dword ptr [rdi], 0x000b006c /* 'l', 0, major=11 */
    mov     qword ptr [rdi + 4], 0
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 12
    call    write_exact

    /* Read 8-byte setup header */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 8
    call    read_exact
    cmp     byte ptr [rip + x_rep_buf], 1
    jne     exit_fail

    /* Read remaining setup data: word at +6 is length in 4-byte units */
    movzx   edx, word ptr [rip + x_rep_buf + 6]
    shl     edx, 2
    cmp     edx, 16384
    jg      exit_fail
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf + 8]
    call    read_exact

    /* Parse setup fields (offsets relative to x_rep_buf + 8) */
    lea     rbx, [rip + x_rep_buf + 8]
    mov     eax, [rbx + 4]              /* resource_id_base */
    mov     [rip + x_rid_base], eax
    mov     [rip + x_rid_next], eax
    movzx   eax, byte ptr [rbx + 26]    /* min_keycode */
    mov     [rip + x_min_keycode], eax
    movzx   eax, byte ptr [rbx + 27]    /* max_keycode */
    mov     [rip + x_max_keycode], eax

    /* Skip vendor (len at +16, padded to 4) + formats (num at +21 * 8) */
    movzx   ecx, word ptr [rbx + 16]
    add     ecx, 3
    and     ecx, ~3
    movzx   eax, byte ptr [rbx + 21]
    shl     eax, 3
    lea     rsi, [rbx + 32 + rcx]
    add     rsi, rax                    /* rsi -> Screen[0] */

    mov     eax, [rsi + 0]              /* root */
    mov     [rip + x_root], eax
    movzx   eax, word ptr [rsi + 20]    /* width_in_pixels */
    mov     [rip + x_screen_w], eax
    movzx   eax, word ptr [rsi + 22]    /* height_in_pixels */
    mov     [rip + x_screen_h], eax
    mov     eax, [rsi + 32]             /* root_visual */
    mov     [rip + x_visual], eax
    ret

/* ============================================================================
 * x11_alloc_id -> eax
 * ============================================================================ */
x11_alloc_id:
    mov     eax, [rip + x_rid_next]
    inc     dword ptr [rip + x_rid_next]
    ret

/* ============================================================================
 * x11_setup_ui - OpenFont, CreateWindow, CreateGC (norm & sel), MapWindow
 * ============================================================================ */
x11_setup_ui:
    /* 1. OpenFont("fixed") */
    call    x11_alloc_id
    mov     [rip + x_font], eax
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_OPEN_FONT
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 5       /* (12 + 5 + 3)/4 = 5 dwords */
    mov     [rdi + 4], eax
    mov     word ptr [rdi + 8], str_font_len
    mov     word ptr [rdi + 10], 0
    lea     rsi, [rip + str_font]
    lea     rcx, [rdi + 12]
    mov     edx, str_font_len
    xchg    rcx, rdi
    push    rcx
    mov     ecx, edx
    rep     movsb
    pop     rdi
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 20
    call    write_exact

    /* 2. Compute centered window geometry & vertical lines */
    mov     eax, [rip + opt_lines]
    test    eax, eax
    jg      .L_lines_set
    mov     eax, (MENU_H - LINE_H) / LINE_H
    mov     [rip + opt_lines], eax
    mov     dword ptr [rip + x_win_h], MENU_H
    jmp     .L_geom_ok
.L_lines_set:
    inc     eax
    imul    eax, LINE_H
    mov     [rip + x_win_h], eax
.L_geom_ok:
    mov     r11d, [rip + x_screen_w]
    sub     r11d, MENU_W
    shr     r11d, 1                     /* x = (screen_w - MENU_W) / 2 */
    mov     r12d, [rip + x_screen_h]
    sub     r12d, [rip + x_win_h]
    shr     r12d, 1                     /* y = (screen_h - x_win_h) / 2 */

    /* 3. CreateWindow (centered, white border, override_redirect=1) */
    call    x11_alloc_id
    mov     [rip + x_win], eax
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_CREATE_WINDOW
    mov     byte ptr [rdi + 1], 0       /* CopyFromParent depth */
    mov     word ptr [rdi + 2], 12      /* 8 + 4 value dwords = 12 */
    mov     [rdi + 4], eax              /* wid */
    mov     ecx, [rip + x_root]
    mov     [rdi + 8], ecx              /* parent */
    mov     [rdi + 12], r11w            /* x */
    mov     [rdi + 14], r12w            /* y */
    mov     word ptr [rdi + 16], MENU_W /* width */
    mov     ecx, [rip + x_win_h]
    mov     [rdi + 18], cx              /* height */
    mov     word ptr [rdi + 20], BORDER_PX /* border_width */
    mov     word ptr [rdi + 22], 1      /* InputOutput */
    mov     ecx, [rip + x_visual]
    mov     [rdi + 24], ecx             /* visual */
    /* value-mask: BackPixel(2) | BorderPixel(8) | OverrideRedirect(0x200) | EventMask(0x800) = 0x0a0a */
    mov     dword ptr [rdi + 28], 0x0a0a
    mov     dword ptr [rdi + 32], COL_NORM_BG
    mov     dword ptr [rdi + 36], COL_BORDER
    mov     dword ptr [rdi + 40], 1     /* override_redirect = True */
    mov     dword ptr [rdi + 44], 0x8001 /* KeyPressMask(1) | ExposureMask(0x8000) */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 48
    call    write_exact

    /* 4. CreateGC norm (fg=COL_NORM_FG, bg=COL_NORM_BG, font=x_font) */
    call    x11_alloc_id
    mov     [rip + x_gc_norm], eax
    mov     esi, COL_NORM_FG
    mov     edx, COL_NORM_BG
    call    x11_create_gc

    /* 5. CreateGC sel (fg=COL_SEL_FG, bg=COL_SEL_BG, font=x_font) */
    call    x11_alloc_id
    mov     [rip + x_gc_sel], eax
    mov     esi, COL_SEL_FG
    mov     edx, COL_SEL_BG
    call    x11_create_gc

    /* 6. MapWindow */
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_MAP_WINDOW
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 2
    mov     eax, [rip + x_win]
    mov     [rdi + 4], eax
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 8
    call    write_exact
    ret

/* x11_create_gc(eax=gc_id, esi=fg, edx=bg) */
x11_create_gc:
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_CREATE_GC
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 7       /* 4 + 3 value dwords */
    mov     [rdi + 4], eax
    mov     ecx, [rip + x_win]
    mov     [rdi + 8], ecx
    /* mask: Foreground(4) | Background(8) | Font(0x4000) = 0x400c */
    mov     dword ptr [rdi + 12], 0x400c
    mov     [rdi + 16], esi
    mov     [rdi + 20], edx
    mov     ecx, [rip + x_font]
    mov     [rdi + 24], ecx
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 28
    call    write_exact
    ret

/* ============================================================================
 * x11_load_keymap - GetKeyboardMapping
 * ============================================================================ */
x11_load_keymap:
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_GET_KBD_MAPPING
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 2
    mov     eax, [rip + x_min_keycode]
    mov     [rdi + 4], al
    mov     ecx, [rip + x_max_keycode]
    sub     ecx, eax
    inc     ecx
    mov     [rdi + 5], cl
    mov     word ptr [rdi + 6], 0
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 8
    call    write_exact

    /* Read 32-byte reply header */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 32
    call    read_exact

    movzx   eax, byte ptr [rip + x_rep_buf + 1] /* keysyms_per_keycode */
    mov     [rip + x_syms_per_kc], eax
    mov     edx, [rip + x_rep_buf + 4]          /* length in dwords */
    shl     edx, 2
    cmp     edx, 8192
    jle     .L_km_read
    mov     edx, 8192
.L_km_read:
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + keymap]
    call    read_exact
    ret

/* ============================================================================
 * x11_grab_keyboard
 * ============================================================================ */
x11_grab_keyboard:
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_GRAB_KEYBOARD
    mov     byte ptr [rdi + 1], 1       /* owner_events = True */
    mov     word ptr [rdi + 2], 4
    mov     eax, [rip + x_win]
    mov     [rdi + 4], eax              /* grab_window */
    mov     dword ptr [rdi + 8], 0      /* CurrentTime */
    mov     byte ptr [rdi + 12], 1      /* pointer_mode = Async */
    mov     byte ptr [rdi + 13], 1      /* keyboard_mode = Async */
    mov     word ptr [rdi + 14], 0
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 16
    call    write_exact

    /* Consume 32-byte GrabKeyboard reply */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 32
    call    read_exact
    ret

/* ============================================================================
 * match_items - filter items_ptr by space-separated tokens in input_buf
 * ============================================================================ */
match_items:
    mov     r12, [rip + items_ptr]
    mov     r13, [rip + matches_ptr]
    mov     r14d, [rip + items_cnt]
    xor     r15d, r15d                  /* matches_cnt = 0 */
    xor     ebx, ebx                    /* i = 0 */

.L_match_loop:
    cmp     ebx, r14d
    jge     .L_match_done
    mov     rdi, [r12 + rbx*8]          /* item */
    call    item_matches_input
    test    eax, eax
    jz      .L_match_next
    mov     rax, [r12 + rbx*8]
    mov     [r13 + r15*8], rax
    inc     r15d
.L_match_next:
    inc     ebx
    jmp     .L_match_loop

.L_match_done:
    mov     [rip + matches_cnt], r15d
    mov     dword ptr [rip + sel_idx], 0
    mov     dword ptr [rip + scroll_idx], 0
    ret

/* item_matches_input(rdi = item) -> eax (1 or 0) */
item_matches_input:
    cmp     dword ptr [rip + input_len], 0
    je      .L_imi_yes
    push    rbx
    push    r12
    mov     r12, rdi                    /* item */
    lea     rbx, [rip + input_buf]      /* token scanner */
.L_imi_tok:
    movzx   eax, byte ptr [rbx]
    test    al, al
    jz      .L_imi_yes_pop
    cmp     al, ' '
    jne     .L_imi_find_end
    inc     rbx
    jmp     .L_imi_tok
.L_imi_find_end:
    mov     rsi, rbx                    /* token start */
    xor     edx, edx                    /* token len */
.L_imi_len:
    movzx   eax, byte ptr [rbx + rdx]
    test    al, al
    jz      .L_imi_check
    cmp     al, ' '
    je      .L_imi_check
    inc     rdx
    jmp     .L_imi_len
.L_imi_check:
    add     rbx, rdx
    mov     rdi, r12
    call    contains_substr
    test    eax, eax
    jz      .L_imi_no_pop
    jmp     .L_imi_tok
.L_imi_yes_pop:
    pop     r12
    pop     rbx
.L_imi_yes:
    mov     eax, 1
    ret
.L_imi_no_pop:
    pop     r12
    pop     rbx
    xor     eax, eax
    ret

/* contains_substr(rdi = haystack, rsi = needle, edx = needle_len) -> eax */
contains_substr:
    movzx   r8d, byte ptr [rip + opt_icase]
.L_cs_outer:
    cmp     byte ptr [rdi], 0
    je      .L_cs_no
    xor     ecx, ecx
.L_cs_inner:
    cmp     ecx, edx
    je      .L_cs_yes
    movzx   eax, byte ptr [rdi + rcx]
    test    al, al
    jz      .L_cs_no
    movzx   r9d, byte ptr [rsi + rcx]
    test    r8d, r8d
    jz      .L_cs_cmp
    /* lowercase both if A..Z */
    cmp     al, 'A'
    jb      .L_cs_c2
    cmp     al, 'Z'
    ja      .L_cs_c2
    add     al, 32
.L_cs_c2:
    cmp     r9b, 'A'
    jb      .L_cs_cmp
    cmp     r9b, 'Z'
    ja      .L_cs_cmp
    add     r9b, 32
.L_cs_cmp:
    cmp     al, r9b
    jne     .L_cs_adv
    inc     ecx
    jmp     .L_cs_inner
.L_cs_adv:
    inc     rdi
    jmp     .L_cs_outer
.L_cs_yes:
    mov     eax, 1
    ret
.L_cs_no:
    xor     eax, eax
    ret

/* ============================================================================
 * draw_menu - clear window, draw prompt, input + cursor, and matches
 * ============================================================================ */
draw_menu:
    /* 1. Clear entire window with gc_norm */
    mov     eax, [rip + x_gc_norm]
    xor     esi, esi
    xor     edx, edx
    mov     ecx, MENU_W
    mov     r8d, [rip + x_win_h]
    call    x11_fill_rect

    mov     r12d, 0                     /* cur_x = 0 */

    /* 2. Draw prompt if opt_prompt != NULL */
    cmp     qword ptr [rip + opt_prompt], 0
    je      .L_draw_input
    mov     edx, [rip + opt_prompt_len]
    imul    edx, CHAR_W
    add     edx, PAD_X * 2
    push    rdx
    mov     eax, [rip + x_gc_sel]
    xor     esi, esi
    xor     edx, edx
    mov     ecx, [rsp]
    mov     r8d, LINE_H
    call    x11_fill_rect

    mov     eax, [rip + x_gc_sel]
    mov     esi, PAD_X
    mov     edx, TEXT_Y_OFF
    mov     rcx, [rip + opt_prompt]
    mov     r8d, [rip + opt_prompt_len]
    call    x11_draw_text
    pop     r12                         /* cur_x = prompt_w */

.L_draw_input:
    /* 3. Draw input text */
    mov     r8d, [rip + input_len]
    test    r8d, r8d
    jz      .L_draw_cursor
    mov     eax, [rip + x_gc_norm]
    lea     esi, [r12d + PAD_X]
    mov     edx, TEXT_Y_OFF
    lea     rcx, [rip + input_buf]
    call    x11_draw_text

.L_draw_cursor:
    mov     eax, [rip + cursor_pos]
    imul    eax, CHAR_W
    lea     esi, [r12d + PAD_X]
    add     esi, eax
    mov     eax, [rip + x_gc_sel]
    mov     edx, 3
    mov     ecx, 2
    mov     r8d, LINE_H - 6
    call    x11_fill_rect

    /* Advance cur_x past input area (at least 200px or input_len + 2 chars) */
    mov     eax, [rip + input_len]
    add     eax, 4
    imul    eax, CHAR_W
    cmp     eax, 200
    jge     .L_inp_w_ok
    mov     eax, 200
.L_inp_w_ok:
    add     r12d, eax

    /* 4. Draw matches (vertical if opt_lines > 0, else horizontal) */
    cmp     dword ptr [rip + opt_lines], 0
    jg      .L_draw_vertical

    /* Horizontal mode */
    mov     r13d, [rip + scroll_idx]    /* idx */
    mov     r14, [rip + matches_ptr]
    mov     r15d, [rip + matches_cnt]
.L_horiz_loop:
    cmp     r13d, r15d
    jge     .L_draw_done
    cmp     r12d, [rip + x_screen_w]
    jge     .L_draw_done

    mov     rdi, [r14 + r13*8]
    call    strlen
    mov     ebx, eax                    /* item_len */
    imul    eax, CHAR_W
    add     eax, PAD_X * 2              /* item_w */
    push    rax

    mov     eax, [rip + x_gc_norm]
    cmp     r13d, [rip + sel_idx]
    jne     .L_h_gc_ok
    mov     eax, [rip + x_gc_sel]
.L_h_gc_ok:
    push    rax
    mov     esi, r12d
    xor     edx, edx
    mov     ecx, [rsp + 8]
    mov     r8d, LINE_H
    call    x11_fill_rect

    pop     rax                         /* gc */
    lea     esi, [r12d + PAD_X]
    mov     edx, TEXT_Y_OFF
    mov     rcx, [r14 + r13*8]
    mov     r8d, ebx
    call    x11_draw_text

    pop     rax
    add     r12d, eax
    inc     r13d
    jmp     .L_horiz_loop

.L_draw_vertical:
    mov     r13d, [rip + scroll_idx]
    mov     r14, [rip + matches_ptr]
    mov     r15d, [rip + matches_cnt]
    mov     r12d, 1                     /* row = 1..opt_lines */
.L_vert_loop:
    cmp     r13d, r15d
    jge     .L_draw_done
    mov     eax, [rip + opt_lines]
    cmp     r12d, eax
    jg      .L_draw_done

    mov     rdi, [r14 + r13*8]
    call    strlen
    mov     ebx, eax

    mov     eax, [rip + x_gc_norm]
    cmp     r13d, [rip + sel_idx]
    jne     .L_v_gc_ok
    mov     eax, [rip + x_gc_sel]
.L_v_gc_ok:
    push    rax
    mov     edx, r12d
    imul    edx, LINE_H
    push    rdx
    xor     esi, esi
    mov     ecx, MENU_W
    mov     r8d, LINE_H
    call    x11_fill_rect

    pop     rdx
    add     edx, TEXT_Y_OFF
    pop     rax
    mov     esi, PAD_X
    mov     rcx, [r14 + r13*8]
    mov     r8d, ebx
    call    x11_draw_text

    inc     r12d
    inc     r13d
    jmp     .L_vert_loop

.L_draw_done:
    ret

/* x11_fill_rect(eax=gc, esi=x, edx=y, ecx=w, r8d=h) */
x11_fill_rect:
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_POLY_FILL_RECT
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 5
    mov     r9d, [rip + x_win]
    mov     [rdi + 4], r9d
    mov     [rdi + 8], eax
    mov     [rdi + 12], si
    mov     [rdi + 14], dx
    mov     [rdi + 16], cx
    mov     [rdi + 18], r8w
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 20
    call    write_exact
    ret

/* x11_draw_text(eax=gc, esi=x, edx=y, rcx=str, r8d=len) */
x11_draw_text:
    test    r8d, r8d
    jle     .L_dt_ret
    cmp     r8d, 255
    jle     .L_dt_len_ok
    mov     r8d, 255
.L_dt_len_ok:
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_IMAGE_TEXT8
    mov     [rdi + 1], r8b
    /* req_len = (16 + len + 3) / 4 */
    lea     r9d, [r8d + 19]
    shr     r9d, 2
    mov     [rdi + 2], r9w
    mov     r10d, [rip + x_win]
    mov     [rdi + 4], r10d
    mov     [rdi + 8], eax
    mov     [rdi + 12], si
    mov     [rdi + 14], dx

    push    r9
    add     rdi, 16
    mov     rsi, rcx
    mov     ecx, r8d
    rep     movsb
    pop     rdx
    shl     edx, 2
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    call    write_exact
.L_dt_ret:
    ret

/* ============================================================================
 * handle_keypress
 * ============================================================================ */
handle_keypress:
    movzx   eax, byte ptr [rip + x_rep_buf + 1] /* keycode */
    movzx   ecx, word ptr [rip + x_rep_buf + 28] /* state */
    sub     eax, [rip + x_min_keycode]
    jb      .L_hk_ret
    imul    eax, [rip + x_syms_per_kc]
    /* Shift (1) -> column 1 if available */
    test    ecx, 1
    jz      .L_hk_noshift
    cmp     dword ptr [rip + x_syms_per_kc], 2
    jl      .L_hk_noshift
    inc     eax
.L_hk_noshift:
    lea     rsi, [rip + keymap]
    mov     eax, [rsi + rax*4]          /* keysym */

    /* Ctrl+... */
    test    ecx, 4
    jz      .L_hk_noctrl
    cmp     eax, 'c'
    je      exit_fail
    cmp     eax, 'g'
    je      exit_fail
    cmp     eax, 'h'
    je      .L_hk_bs
    cmp     eax, 'a'
    je      .L_hk_home
    cmp     eax, 'e'
    je      .L_hk_end
    cmp     eax, 'n'
    je      .L_hk_next
    cmp     eax, 'p'
    je      .L_hk_prev
    cmp     eax, 'u'
    je      .L_hk_clear
    jmp     .L_hk_ret

.L_hk_noctrl:
    cmp     eax, XK_Escape
    je      exit_fail
    cmp     eax, XK_Return
    je      .L_hk_return
    cmp     eax, XK_KP_Enter
    je      .L_hk_return
    cmp     eax, XK_BackSpace
    je      .L_hk_bs
    cmp     eax, XK_Left
    je      .L_hk_prev
    cmp     eax, XK_Up
    je      .L_hk_prev
    cmp     eax, XK_Right
    je      .L_hk_next
    cmp     eax, XK_Down
    je      .L_hk_next
    cmp     eax, XK_Tab
    je      .L_hk_next
    cmp     eax, XK_Home
    je      .L_hk_home
    cmp     eax, XK_End
    je      .L_hk_end

    /* Printable ASCII 0x20..0x7e */
    cmp     eax, 0x20
    jb      .L_hk_ret
    cmp     eax, 0x7e
    ja      .L_hk_ret

    mov     edx, [rip + input_len]
    cmp     edx, INPUT_CAP - 2
    jge     .L_hk_ret
    mov     ecx, [rip + cursor_pos]
    /* Shift tail right */
    lea     rdi, [rip + input_buf]
    mov     r8d, edx
.L_ins_shift:
    cmp     r8d, ecx
    jle     .L_ins_put
    mov     r9b, [rdi + r8 - 1]
    mov     [rdi + r8], r9b
    dec     r8d
    jmp     .L_ins_shift
.L_ins_put:
    mov     [rdi + rcx], al
    inc     dword ptr [rip + input_len]
    inc     dword ptr [rip + cursor_pos]
    mov     edx, [rip + input_len]
    mov     byte ptr [rdi + rdx], 0
    call    match_items
    call    draw_menu
.L_hk_ret:
    ret

.L_hk_bs:
    mov     ecx, [rip + cursor_pos]
    test    ecx, ecx
    jle     .L_hk_ret
    lea     rdi, [rip + input_buf]
    mov     edx, [rip + input_len]
    mov     r8d, ecx
.L_bs_shift:
    cmp     r8d, edx
    jge     .L_bs_done
    mov     r9b, [rdi + r8]
    mov     [rdi + r8 - 1], r9b
    inc     r8d
    jmp     .L_bs_shift
.L_bs_done:
    dec     dword ptr [rip + input_len]
    dec     dword ptr [rip + cursor_pos]
    mov     edx, [rip + input_len]
    mov     byte ptr [rdi + rdx], 0
    call    match_items
    call    draw_menu
    ret

.L_hk_clear:
    mov     dword ptr [rip + input_len], 0
    mov     dword ptr [rip + cursor_pos], 0
    mov     byte ptr [rip + input_buf], 0
    call    match_items
    call    draw_menu
    ret

.L_hk_home:
    mov     dword ptr [rip + cursor_pos], 0
    call    draw_menu
    ret

.L_hk_end:
    mov     eax, [rip + input_len]
    mov     [rip + cursor_pos], eax
    call    draw_menu
    ret

.L_hk_prev:
    mov     eax, [rip + sel_idx]
    test    eax, eax
    jle     .L_hk_ret
    dec     eax
    mov     [rip + sel_idx], eax
    cmp     eax, [rip + scroll_idx]
    jge     .L_hk_redraw
    mov     [rip + scroll_idx], eax
.L_hk_redraw:
    call    draw_menu
    ret

.L_hk_next:
    mov     eax, [rip + sel_idx]
    inc     eax
    cmp     eax, [rip + matches_cnt]
    jge     .L_hk_ret
    mov     [rip + sel_idx], eax
    mov     ecx, [rip + opt_lines]
    test    ecx, ecx
    jle     .L_hk_redraw
    mov     edx, [rip + scroll_idx]
    add     edx, ecx
    cmp     eax, edx
    jl      .L_hk_redraw
    inc     dword ptr [rip + scroll_idx]
    jmp     .L_hk_redraw

.L_hk_return:
    /* Print selected match (or input_buf if no matches) + '\n', exit 0 */
    cmp     dword ptr [rip + matches_cnt], 0
    je      .L_ret_input
    mov     rax, [rip + matches_ptr]
    mov     ecx, [rip + sel_idx]
    mov     rdi, [rax + rcx*8]
    jmp     .L_ret_print
.L_ret_input:
    lea     rdi, [rip + input_buf]
.L_ret_print:
    push    rdi
    call    strlen
    mov     edx, eax
    pop     rsi
    mov     edi, 1
    mov     eax, SYS_WRITE
    syscall
    /* write '\n' */
    mov     byte ptr [rip + x_req_buf], '\n'
    mov     edi, 1
    lea     rsi, [rip + x_req_buf]
    mov     edx, 1
    mov     eax, SYS_WRITE
    syscall
    xor     edi, edi
    mov     eax, SYS_EXIT
    syscall

exit_fail:
    mov     edi, 1
    mov     eax, SYS_EXIT
    syscall

/* ============================================================================
 * Helpers: strlen, parse_uint, read_exact, write_exact
 * ============================================================================ */
strlen:
    xor     eax, eax
.L_sl:
    cmp     byte ptr [rdi + rax], 0
    je      .L_sl_done
    inc     eax
    jmp     .L_sl
.L_sl_done:
    ret

parse_uint:
    xor     eax, eax
.L_pu:
    movzx   ecx, byte ptr [rdi]
    sub     ecx, '0'
    cmp     ecx, 9
    ja      .L_pu_done
    imul    eax, 10
    add     eax, ecx
    inc     rdi
    jmp     .L_pu
.L_pu_done:
    ret

read_exact:
    push    rbx
    push    r12
    push    r13
    mov     ebx, edi
    mov     r12, rsi
    mov     r13d, edx
.L_re_loop:
    test    r13d, r13d
    jle     .L_re_ok
    mov     edi, ebx
    mov     rsi, r12
    mov     edx, r13d
    mov     eax, SYS_READ
    syscall
    test    rax, rax
    jle     .L_re_err
    add     r12, rax
    sub     r13d, eax
    jmp     .L_re_loop
.L_re_ok:
    xor     eax, eax
    pop     r13
    pop     r12
    pop     rbx
    ret
.L_re_err:
    mov     rax, -1
    pop     r13
    pop     r12
    pop     rbx
    ret

write_exact:
    push    rbx
    push    r12
    push    r13
    mov     ebx, edi
    mov     r12, rsi
    mov     r13d, edx
.L_we_loop:
    test    r13d, r13d
    jle     .L_we_ok
    mov     edi, ebx
    mov     rsi, r12
    mov     edx, r13d
    mov     eax, SYS_WRITE
    syscall
    test    rax, rax
    jle     .L_we_err
    add     r12, rax
    sub     r13d, eax
    jmp     .L_we_loop
.L_we_ok:
    xor     eax, eax
    pop     r13
    pop     r12
    pop     rbx
    ret
.L_we_err:
    mov     rax, -1
    pop     r13
    pop     r12
    pop     rbx
    ret
