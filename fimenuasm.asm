/*
 * fimenuasm.asm - Pure x86_64 Assembly dmenu-5.4 rewrite & script launcher
 *
 * Zero C, zero libc, zero external libraries.
 * Speaks raw X11 wire protocol over /tmp/.X11-unix/X<N> using Linux syscalls.
 *
 * Features:
 *   - Centered on the active monitor (Xinerama + QueryPointer aware)
 *   - Editable MENU_W / MENU_H and 1px white border
 *   - Top search bar with white cursor & 1px separator, vertical matches below
 *   - Automatic $HOME/dotfiles/scripts/*.sh loader (excluding nviciod.sh) when
 *     no items are piped on stdin; executes selected script detached via setsid.
 *   - Standard dmenu mode when items are piped on stdin (prints selection to stdout).
 *
 * Supported flags:
 *   -i          match menu items case-insensitively (default on in script mode)
 *   -l <lines>  override number of visible match lines
 *   -p <prompt> prompt displayed on the left of the search field
 *   -v          print version and exit
 */

.global _start
.intel_syntax noprefix

/* Linux x86_64 syscalls */
.equ SYS_READ,       0
.equ SYS_WRITE,      1
.equ SYS_OPEN,       2
.equ SYS_CLOSE,      3
.equ SYS_MMAP,       9
.equ SYS_IOCTL,      16
.equ SYS_DUP2,       33
.equ SYS_SOCKET,     41
.equ SYS_CONNECT,    42
.equ SYS_FORK,       57
.equ SYS_EXECVE,     59
.equ SYS_EXIT,       60
.equ SYS_SETSID,     112
.equ SYS_GETDENTS64, 217

.equ O_RDONLY,       0
.equ O_RDWR,         2
.equ O_DIRECTORY,    0x10000
.equ TCGETS,         0x5401

.equ AF_UNIX,        1
.equ SOCK_STREAM,    1
.equ PROT_READ,      1
.equ PROT_WRITE,     2
.equ MAP_PRIVATE,    2
.equ MAP_ANON,       0x20

/* X11 opcodes */
.equ X_CREATE_WINDOW,   1
.equ X_MAP_WINDOW,      8
.equ X_GRAB_KEYBOARD,   31
.equ X_QUERY_POINTER,   38
.equ X_SET_INPUT_FOCUS, 42
.equ X_OPEN_FONT,       45
.equ X_CREATE_PIXMAP,   53
.equ X_CREATE_GC,       55
.equ X_COPY_AREA,       62
.equ X_POLY_FILL_RECT,  70
.equ X_IMAGE_TEXT8,     76
.equ X_QUERY_EXTENSION, 98
.equ X_GET_KBD_MAPPING, 101

.equ EV_KEY_PRESS,      2
.equ EV_BUTTON_PRESS,   4
.equ EV_EXPOSE,         12

/* ============================================================================
 * Editable Geometry & Theme Configuration
 * ============================================================================ */
.equ MENU_W,         400            /* window width in pixels */
.equ MENU_H,         300            /* window height in pixels */
.equ BORDER_PX,      1              /* 1px white border */
.equ COL_BORDER,     0xffffff       /* border & separator color */

.equ COL_NORM_BG,    0x000000       /* list background */
.equ COL_NORM_FG,    0xd0d0d0       /* list text */
.equ COL_INPUT_BG,   0x000000       /* top search bar background */
.equ COL_INPUT_FG,   0xffffff       /* search input text */
.equ COL_SEL_BG,     0xffffff       /* selected item background */
.equ COL_SEL_FG,     0x000000       /* selected item text */

/* Font & row metrics (core X11 "fixed" 6x13 font) */
.equ CHAR_W,         6
.equ LINE_H,         16
.equ INPUT_H,        22             /* top search field height */
.equ TEXT_Y_OFF,     12
.equ INPUT_Y_OFF,    15
.equ PAD_X,          8

/* Buffer sizes */
.equ STDIN_CAP,      (1024 * 1024)
.equ MAX_ITEMS,      65536
.equ INPUT_CAP,      1024

/* X11 KeySyms */
.equ XK_BackSpace,   0xff08
.equ XK_Tab,         0xff09
.equ XK_Return,      0xff0d
.equ XK_Escape,      0xff1b
.equ XK_Home,        0xff50
.equ XK_Left,        0xff51
.equ XK_Up,          0xff52
.equ XK_Right,       0xff53
.equ XK_Down,        0xff54
.equ XK_End,         0xff57
.equ XK_KP_Enter,    0xff8d

.section .rodata
str_version:       .ascii "fimenuasm-5.4\n"
.equ str_version_len, . - str_version

str_x11_prefix:    .ascii "/tmp/.X11-unix/X"
.equ str_x11_prefix_len, . - str_x11_prefix

str_font:          .ascii "fixed"
.equ str_font_len, . - str_font

str_xinerama:      .ascii "XINERAMA"
.equ str_xinerama_len, . - str_xinerama

str_display:       .ascii "DISPLAY="
str_home:          .ascii "HOME="
str_scripts_1:     .asciz "/dotfiles/scripts"
str_scripts_2:     .asciz "/.config/i3/scripts"
str_nviciod:       .asciz "nviciod.sh"
str_devnull:       .asciz "/dev/null"
str_def_prompt:    .ascii "> "
.equ str_def_prompt_len, . - str_def_prompt

.section .data
.align 4
x_fd:              .long -1
x_screen_w:        .long 800
x_screen_h:        .long 600
x_mon_x:           .long 0
x_mon_y:           .long 0
x_mon_w:           .long 800
x_mon_h:           .long 600
x_min_keycode:     .long 8
x_max_keycode:     .long 255
x_win_w:           .long MENU_W
x_win_h:           .long MENU_H

.section .bss
.align 8
argc:              .quad 0
argv:              .quad 0
envp:              .quad 0
home_dir:          .quad 0

/* CLI & mode state */
opt_icase:         .byte 0
script_mode:       .byte 0
.align 4
opt_lines:         .long 0
.align 8
opt_prompt:        .quad 0
opt_prompt_len:    .long 0
.align 4

/* X11 state */
x_rid_base:        .long 0
x_rid_next:        .long 0
x_root:            .long 0
x_visual:          .long 0
x_root_depth:      .long 0
x_syms_per_kc:     .long 0
x_win:             .long 0
x_pix:             .long 0
x_font:            .long 0
x_gc_bg_norm:      .long 0
x_gc_bg_input:     .long 0
x_gc_bg_sel:       .long 0
x_gc_border:       .long 0
x_gc_txt_norm:     .long 0
x_gc_txt_input:    .long 0
x_gc_txt_sel:      .long 0

/* Items & matches */
.align 8
stdin_buf:         .quad 0
stdin_len:         .quad 0
items_ptr:         .quad 0
items_cnt:         .long 0
.align 8
matches_ptr:       .quad 0
matches_cnt:       .long 0
sel_idx:           .long 0
scroll_idx:        .long 0

/* Input buffer */
input_buf:         .space INPUT_CAP
input_len:         .long 0
cursor_pos:        .long 0
counter_buf:       .space 32

/* Script directory & exec path buffers */
scripts_dir:       .space 512
exec_path:         .space 1024
exec_argv:         .space 24
termios_tmp:       .space 64
getdents_buf:      .space 8192

/* X11 Keymap (up to 32 KB in .bss) */
.align 4
keymap:            .space 32768

/* X11 I/O buffers */
.align 4
x_out_len:         .long 0
x_out_buf:         .space 16384
x_req_buf:         .space 4096
x_rep_buf:         .space 16384
sockaddr_un:       .space 110

.section .text

/* ============================================================================
 * _start
 * ============================================================================ */
_start:
    mov     rax, [rsp]
    mov     [rip + argc], rax
    lea     rbx, [rsp + 8]
    mov     [rip + argv], rbx
    lea     rcx, [rbx + rax*8 + 8]
    mov     [rip + envp], rcx

    call    parse_args
    call    alloc_buffers
    call    load_items
    call    x11_connect
    call    x11_detect_active_monitor
    call    x11_load_keymap
    call    x11_setup_ui
    call    x11_focus_and_grab
    call    match_items
    call    draw_menu

event_loop:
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
    cmp     eax, EV_BUTTON_PRESS
    je      .L_on_button
    jmp     event_loop

.L_on_button:
    call    x11_focus_and_grab
    jmp     event_loop

.L_on_expose:
    cmp     byte ptr [rip + x_rep_buf + 30], 0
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
    mov     r12, 1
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

    cmp     al, 'i'
    je      .L_flag_i
    cmp     al, 'v'
    je      .L_flag_v
    cmp     al, 'l'
    je      .L_flag_l
    cmp     al, 'p'
    je      .L_flag_p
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
 * alloc_buffers - mmap stdin/string pool, items_ptr, matches_ptr
 * ============================================================================ */
alloc_buffers:
    xor     edi, edi
    mov     esi, STDIN_CAP
    mov     edx, PROT_READ | PROT_WRITE
    mov     r10d, MAP_PRIVATE | MAP_ANON
    mov     r8d, -1
    xor     r9d, r9d
    mov     eax, SYS_MMAP
    syscall
    mov     [rip + stdin_buf], rax

    xor     edi, edi
    mov     esi, MAX_ITEMS * 8
    mov     edx, PROT_READ | PROT_WRITE
    mov     r10d, MAP_PRIVATE | MAP_ANON
    mov     r8d, -1
    xor     r9d, r9d
    mov     eax, SYS_MMAP
    syscall
    mov     [rip + items_ptr], rax

    xor     edi, edi
    mov     esi, MAX_ITEMS * 8
    mov     edx, PROT_READ | PROT_WRITE
    mov     r10d, MAP_PRIVATE | MAP_ANON
    mov     r8d, -1
    xor     r9d, r9d
    mov     eax, SYS_MMAP
    syscall
    mov     [rip + matches_ptr], rax
    ret

/* ============================================================================
 * load_items - if stdin is a pipe with data, read it; else load $HOME/dotfiles/scripts
 * ============================================================================ */
load_items:
    /* Check if fd 0 is a TTY via ioctl(0, TCGETS, &termios_tmp) */
    xor     edi, edi
    mov     esi, TCGETS
    lea     rdx, [rip + termios_tmp]
    mov     eax, SYS_IOCTL
    syscall
    test    rax, rax
    jz      load_scripts_dir            /* fd 0 is a TTY -> script launcher mode */

    /* Read from stdin pipe */
    mov     r12, [rip + stdin_buf]
    xor     r13, r13
.L_read_loop:
    mov     eax, STDIN_CAP - 1
    sub     eax, r13d
    jle     .L_read_eof
    mov     edx, eax
    lea     rsi, [r12 + r13]
    xor     edi, edi
    mov     eax, SYS_READ
    syscall
    test    rax, rax
    jle     .L_read_eof
    add     r13, rax
    jmp     .L_read_loop

.L_read_eof:
    test    r13, r13
    jz      load_scripts_dir            /* empty stdin (e.g. /dev/null) -> script launcher mode */

    mov     byte ptr [r12 + r13], 0
    mov     [rip + stdin_len], r13

    /* Split lines */
    xor     ebx, ebx
    mov     r14, [rip + items_ptr]
    mov     rsi, r12
    xor     rcx, rcx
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
 * load_scripts_dir - scan $HOME/dotfiles/scripts (or ~/.config/i3/scripts)
 * ============================================================================ */
load_scripts_dir:
    mov     byte ptr [rip + script_mode], 1
    mov     byte ptr [rip + opt_icase], 1
    cmp     qword ptr [rip + opt_prompt], 0
    jne     .L_lsd_find_home
    lea     rax, [rip + str_def_prompt]
    mov     [rip + opt_prompt], rax
    mov     dword ptr [rip + opt_prompt_len], str_def_prompt_len

.L_lsd_find_home:
    mov     r12, [rip + envp]
.L_home_loop:
    mov     rdi, [r12]
    test    rdi, rdi
    jz      .L_lsd_done
    lea     rsi, [rip + str_home]
    mov     ecx, 5
    repe    cmpsb
    je      .L_home_found
    add     r12, 8
    jmp     .L_home_loop

.L_home_found:
    mov     [rip + home_dir], rdi

    /* Try $HOME/dotfiles/scripts */
    lea     rdi, [rip + scripts_dir]
    mov     rsi, [rip + home_dir]
    call    strcpy_end
    lea     rsi, [rip + str_scripts_1]
    call    strcpy_end

    lea     rdi, [rip + scripts_dir]
    mov     esi, O_RDONLY | O_DIRECTORY
    xor     edx, edx
    mov     eax, SYS_OPEN
    syscall
    test    rax, rax
    jns     .L_dir_open_ok

    /* Fallback $HOME/.config/i3/scripts */
    lea     rdi, [rip + scripts_dir]
    mov     rsi, [rip + home_dir]
    call    strcpy_end
    lea     rsi, [rip + str_scripts_2]
    call    strcpy_end

    lea     rdi, [rip + scripts_dir]
    mov     esi, O_RDONLY | O_DIRECTORY
    xor     edx, edx
    mov     eax, SYS_OPEN
    syscall
    test    rax, rax
    js      .L_lsd_done

.L_dir_open_ok:
    mov     r12d, eax                   /* dir_fd */
    mov     r13, [rip + stdin_buf]      /* string pool write ptr */
    mov     r14, [rip + items_ptr]
    xor     r15d, r15d                  /* count */

.L_getdents_loop:
    mov     edi, r12d
    lea     rsi, [rip + getdents_buf]
    mov     edx, 8192
    mov     eax, SYS_GETDENTS64
    syscall
    test    rax, rax
    jle     .L_getdents_done

    mov     rcx, rax                    /* bytes read */
    xor     rbx, rbx                    /* offset */
.L_ent_loop:
    cmp     rbx, rcx
    jge     .L_getdents_loop
    lea     rsi, [rip + getdents_buf]
    add     rsi, rbx
    movzx   edx, word ptr [rsi + 16]    /* d_reclen */
    push    rcx
    push    rdx
    lea     rdi, [rsi + 19]             /* d_name */

    /* Skip "." and ".." */
    cmp     byte ptr [rdi], '.'
    je      .L_ent_skip

    /* Check ends with ".sh" */
    push    rdi
    call    strlen
    pop     rdi
    cmp     eax, 4
    jl      .L_ent_skip
    cmp     byte ptr [rdi + rax - 3], '.'
    jne     .L_ent_skip
    cmp     byte ptr [rdi + rax - 2], 's'
    jne     .L_ent_skip
    cmp     byte ptr [rdi + rax - 1], 'h'
    jne     .L_ent_skip

    /* Skip "nviciod.sh" */
    push    rdi
    lea     rsi, [rip + str_nviciod]
    call    strcmp
    pop     rdi
    test    eax, eax
    jz      .L_ent_skip

    /* Copy name into string pool */
    cmp     r15d, MAX_ITEMS
    jge     .L_ent_skip
    mov     [r14 + r15*8], r13
    inc     r15d
    mov     rsi, rdi
    mov     rdi, r13
    call    strcpy_end
    inc     rdi                         /* past NUL */
    mov     r13, rdi

.L_ent_skip:
    pop     rdx
    pop     rcx
    add     rbx, rdx
    jmp     .L_ent_loop

.L_getdents_done:
    mov     edi, r12d
    mov     eax, SYS_CLOSE
    syscall
    mov     [rip + items_cnt], r15d

    /* Sort items alphabetically (insertion sort) */
    cmp     r15d, 2
    jl      .L_lsd_done
    mov     rbx, 1                      /* i = 1 */
.L_sort_outer:
    cmp     ebx, r15d
    jge     .L_lsd_done
    mov     r12, [r14 + rbx*8]          /* key */
    lea     rcx, [rbx - 1]              /* j = i - 1 (64-bit signed) */
.L_sort_inner:
    test    rcx, rcx
    js      .L_sort_place
    mov     rdi, [r14 + rcx*8]
    mov     rsi, r12
    push    rcx
    call    strcmp
    pop     rcx
    test    eax, eax
    jle     .L_sort_place
    mov     rdx, [r14 + rcx*8]
    mov     [r14 + rcx*8 + 8], rdx
    dec     rcx
    jmp     .L_sort_inner
.L_sort_place:
    mov     [r14 + rcx*8 + 8], r12
    inc     rbx
    jmp     .L_sort_outer

.L_lsd_done:
    ret

/* ============================================================================
 * x11_connect
 * ============================================================================ */
x11_connect:
    mov     r12, [rip + envp]
    xor     r13d, r13d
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
    mov     r13, rdi
.L_env_done:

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
    mov     r14, rdi

    mov     edi, AF_UNIX
    mov     esi, SOCK_STREAM
    xor     edx, edx
    mov     eax, SYS_SOCKET
    syscall
    test    rax, rax
    js      exit_fail
    mov     [rip + x_fd], eax

    mov     edi, eax
    lea     rsi, [rip + sockaddr_un]
    mov     rdx, r14
    mov     eax, SYS_CONNECT
    syscall
    test    rax, rax
    js      exit_fail

    lea     rdi, [rip + x_req_buf]
    mov     dword ptr [rdi], 0x000b006c
    mov     qword ptr [rdi + 4], 0
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 12
    call    write_exact

    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 8
    call    read_exact
    cmp     byte ptr [rip + x_rep_buf], 1
    jne     exit_fail

    movzx   edx, word ptr [rip + x_rep_buf + 6]
    shl     edx, 2
    cmp     edx, 16384
    jg      exit_fail
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf + 8]
    call    read_exact

    lea     rbx, [rip + x_rep_buf + 8]
    mov     eax, [rbx + 4]
    mov     [rip + x_rid_base], eax
    mov     [rip + x_rid_next], eax
    movzx   eax, byte ptr [rbx + 26]
    mov     [rip + x_min_keycode], eax
    movzx   eax, byte ptr [rbx + 27]
    mov     [rip + x_max_keycode], eax

    movzx   ecx, word ptr [rbx + 16]
    add     ecx, 3
    and     ecx, ~3
    movzx   eax, byte ptr [rbx + 21]
    shl     eax, 3
    lea     rsi, [rbx + 32 + rcx]
    add     rsi, rax

    mov     eax, [rsi + 0]
    mov     [rip + x_root], eax
    movzx   eax, word ptr [rsi + 20]
    mov     [rip + x_screen_w], eax
    mov     [rip + x_mon_w], eax
    movzx   eax, word ptr [rsi + 22]
    mov     [rip + x_screen_h], eax
    mov     [rip + x_mon_h], eax
    mov     eax, [rsi + 32]
    mov     [rip + x_visual], eax
    movzx   eax, byte ptr [rsi + 38]
    mov     [rip + x_root_depth], eax
    ret

/* ============================================================================
 * x11_detect_active_monitor - Xinerama + QueryPointer to center on active monitor
 * ============================================================================ */
x11_detect_active_monitor:
    /* 1. QueryPointer(root) */
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_QUERY_POINTER
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 2
    mov     eax, [rip + x_root]
    mov     [rdi + 4], eax
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 8
    call    write_exact

    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 32
    call    read_exact
    movsx   r12d, word ptr [rip + x_rep_buf + 20] /* ptr_x */
    movsx   r13d, word ptr [rip + x_rep_buf + 22] /* ptr_y */

    /* 2. QueryExtension("XINERAMA") */
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_QUERY_EXTENSION
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 4       /* (8 + 8)/4 = 4 dwords */
    mov     word ptr [rdi + 4], str_xinerama_len
    mov     word ptr [rdi + 6], 0
    mov     rax, qword ptr [rip + str_xinerama]
    mov     [rdi + 8], rax
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 16
    call    write_exact

    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 32
    call    read_exact
    cmp     byte ptr [rip + x_rep_buf + 8], 1     /* present? */
    jne     .L_mon_done
    movzx   eax, byte ptr [rip + x_rep_buf + 9]   /* major_opcode */

    /* 3. XineramaQueryScreens (minor = 5) */
    lea     rdi, [rip + x_req_buf]
    mov     [rdi], al
    mov     byte ptr [rdi + 1], 5
    mov     word ptr [rdi + 2], 1
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 4
    call    write_exact

    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 32
    call    read_exact
    mov     r14d, [rip + x_rep_buf + 8]           /* number of screens */
    mov     edx, [rip + x_rep_buf + 4]            /* reply extra dwords */
    shl     edx, 2
    test    edx, edx
    jle     .L_mon_done
    cmp     edx, 4096
    jg      .L_mon_done
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf + 32]
    call    read_exact

    /* Find screen containing (ptr_x, ptr_y) */
    xor     ebx, ebx
    lea     rsi, [rip + x_rep_buf + 32]
.L_mon_loop:
    cmp     ebx, r14d
    jge     .L_mon_fallback
    movsx   eax, word ptr [rsi + 0]     /* mx */
    movsx   ecx, word ptr [rsi + 2]     /* my */
    movzx   edx, word ptr [rsi + 4]     /* mw */
    movzx   r8d, word ptr [rsi + 6]     /* mh */
    cmp     r12d, eax
    jl      .L_mon_next
    lea     r9d, [eax + edx]
    cmp     r12d, r9d
    jge     .L_mon_next
    cmp     r13d, ecx
    jl      .L_mon_next
    lea     r9d, [ecx + r8d]
    cmp     r13d, r9d
    jge     .L_mon_next
    mov     [rip + x_mon_x], eax
    mov     [rip + x_mon_y], ecx
    mov     [rip + x_mon_w], edx
    mov     [rip + x_mon_h], r8d
    ret
.L_mon_next:
    add     rsi, 8
    inc     ebx
    jmp     .L_mon_loop

.L_mon_fallback:
    test    r14d, r14d
    jle     .L_mon_done
    lea     rsi, [rip + x_rep_buf + 32]
    movsx   eax, word ptr [rsi + 0]
    movsx   ecx, word ptr [rsi + 2]
    movzx   edx, word ptr [rsi + 4]
    movzx   r8d, word ptr [rsi + 6]
    mov     [rip + x_mon_x], eax
    mov     [rip + x_mon_y], ecx
    mov     [rip + x_mon_w], edx
    mov     [rip + x_mon_h], r8d
.L_mon_done:
    ret

/* ============================================================================
 * x11_alloc_id -> eax
 * ============================================================================ */
x11_alloc_id:
    mov     eax, [rip + x_rid_next]
    inc     dword ptr [rip + x_rid_next]
    ret

/* ============================================================================
 * x11_setup_ui
 * ============================================================================ */
x11_setup_ui:
    /* 1. OpenFont("fixed") */
    call    x11_alloc_id
    mov     [rip + x_font], eax
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_OPEN_FONT
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 5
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
    mov     eax, (MENU_H - INPUT_H - 1) / LINE_H
    mov     [rip + opt_lines], eax
    mov     dword ptr [rip + x_win_h], MENU_H
    jmp     .L_geom_ok
.L_lines_set:
    imul    eax, LINE_H
    add     eax, INPUT_H + 1
    mov     [rip + x_win_h], eax
.L_geom_ok:
    mov     r11d, [rip + x_mon_w]
    sub     r11d, MENU_W
    sar     r11d, 1
    add     r11d, [rip + x_mon_x]       /* win_x */
    mov     r12d, [rip + x_mon_h]
    sub     r12d, [rip + x_win_h]
    sar     r12d, 1
    add     r12d, [rip + x_mon_y]       /* win_y */

    /* 3. CreateWindow (centered, 1px white border, override_redirect=1) */
    call    x11_alloc_id
    mov     [rip + x_win], eax
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_CREATE_WINDOW
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 12
    mov     [rdi + 4], eax
    mov     ecx, [rip + x_root]
    mov     [rdi + 8], ecx
    mov     [rdi + 12], r11w
    mov     [rdi + 14], r12w
    mov     word ptr [rdi + 16], MENU_W
    mov     ecx, [rip + x_win_h]
    mov     [rdi + 18], cx
    mov     word ptr [rdi + 20], BORDER_PX
    mov     word ptr [rdi + 22], 1      /* InputOutput */
    mov     ecx, [rip + x_visual]
    mov     [rdi + 24], ecx
    mov     dword ptr [rdi + 28], 0x0a0a /* BackPixel|BorderPixel|OverrideRedirect|EventMask */
    mov     dword ptr [rdi + 32], COL_NORM_BG
    mov     dword ptr [rdi + 36], COL_BORDER
    mov     dword ptr [rdi + 40], 1
    mov     dword ptr [rdi + 44], 0x8005 /* KeyPressMask(1) | ButtonPressMask(4) | ExposureMask(0x8000) */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 48
    call    write_exact

    /* 3b. CreatePixmap for tear-free double-buffering */
    call    x11_alloc_id
    mov     [rip + x_pix], eax
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_CREATE_PIXMAP
    mov     ecx, [rip + x_root_depth]
    mov     [rdi + 1], cl
    mov     word ptr [rdi + 2], 4       /* 4 dwords = 16 bytes */
    mov     [rdi + 4], eax              /* pid */
    mov     ecx, [rip + x_win]
    mov     [rdi + 8], ecx              /* drawable */
    mov     word ptr [rdi + 12], MENU_W
    mov     ecx, [rip + x_win_h]
    mov     [rdi + 14], cx
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 16
    call    write_exact

    /* 4. Create GCs for fills (PolyFillRectangle uses Foreground!) */
    call    x11_alloc_id
    mov     [rip + x_gc_bg_norm], eax
    mov     esi, COL_NORM_BG
    mov     edx, COL_NORM_BG
    call    x11_create_gc

    call    x11_alloc_id
    mov     [rip + x_gc_bg_input], eax
    mov     esi, COL_INPUT_BG
    mov     edx, COL_INPUT_BG
    call    x11_create_gc

    call    x11_alloc_id
    mov     [rip + x_gc_bg_sel], eax
    mov     esi, COL_SEL_BG
    mov     edx, COL_SEL_BG
    call    x11_create_gc

    call    x11_alloc_id
    mov     [rip + x_gc_border], eax
    mov     esi, COL_BORDER
    mov     edx, COL_BORDER
    call    x11_create_gc

    /* 5. Create GCs for text (ImageText8 uses Foreground + Background + Font) */
    call    x11_alloc_id
    mov     [rip + x_gc_txt_norm], eax
    mov     esi, COL_NORM_FG
    mov     edx, COL_NORM_BG
    call    x11_create_gc

    call    x11_alloc_id
    mov     [rip + x_gc_txt_input], eax
    mov     esi, COL_INPUT_FG
    mov     edx, COL_INPUT_BG
    call    x11_create_gc

    call    x11_alloc_id
    mov     [rip + x_gc_txt_sel], eax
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
    mov     word ptr [rdi + 2], 8       /* 4 + 4 value dwords = 32 bytes */
    mov     [rdi + 4], eax
    mov     ecx, [rip + x_win]
    mov     [rdi + 8], ecx
    mov     dword ptr [rdi + 12], 0x1400c /* Foreground|Background|Font|GraphicsExposures */
    mov     [rdi + 16], esi
    mov     [rdi + 20], edx
    mov     ecx, [rip + x_font]
    mov     [rdi + 24], ecx
    mov     dword ptr [rdi + 28], 0     /* graphics_exposures = False */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 32
    call    write_exact
    ret

/* ============================================================================
 * x11_load_keymap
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

    call    x11_read_reply
    test    rax, rax
    js      exit_fail

    movzx   eax, byte ptr [rip + x_rep_buf + 1]
    mov     [rip + x_syms_per_kc], eax
    mov     edx, [rip + x_rep_buf + 4]
    shl     edx, 2
    cmp     edx, 32768
    jle     .L_km_read
    mov     edx, 32768
.L_km_read:
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + keymap]
    call    read_exact
    ret

/* ============================================================================
 * x11_read_reply - read 32-byte packets until a Reply (type == 1) arrives
 * ============================================================================ */
x11_read_reply:
.L_rr_loop:
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    mov     edx, 32
    call    read_exact
    test    rax, rax
    js      .L_rr_err
    movzx   eax, byte ptr [rip + x_rep_buf]
    cmp     eax, 1
    je      .L_rr_ok
    cmp     eax, 0
    je      .L_rr_err
    jmp     .L_rr_loop
.L_rr_ok:
    xor     eax, eax
    ret
.L_rr_err:
    mov     rax, -1
    ret

/* ============================================================================
 * x11_focus_and_grab - SetInputFocus + GrabKeyboard (skipping stray events)
 * ============================================================================ */
x11_focus_and_grab:
    /* SetInputFocus(revert_to=PointerRoot(1), focus=x_win, time=CurrentTime(0)) */
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_SET_INPUT_FOCUS
    mov     byte ptr [rdi + 1], 1       /* RevertToPointerRoot */
    mov     word ptr [rdi + 2], 3       /* 3 dwords = 12 bytes */
    mov     eax, [rip + x_win]
    mov     [rdi + 4], eax
    mov     dword ptr [rdi + 8], 0      /* CurrentTime */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 12
    call    write_exact

    /* GrabKeyboard(owner_events=1, grab_window=x_win, CurrentTime, Async, Async) */
    lea     rdi, [rip + x_req_buf]
    mov     byte ptr [rdi], X_GRAB_KEYBOARD
    mov     byte ptr [rdi + 1], 1
    mov     word ptr [rdi + 2], 4
    mov     eax, [rip + x_win]
    mov     [rdi + 4], eax
    mov     dword ptr [rdi + 8], 0
    mov     byte ptr [rdi + 12], 1
    mov     byte ptr [rdi + 13], 1
    mov     word ptr [rdi + 14], 0
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_req_buf]
    mov     edx, 16
    call    write_exact

    call    x11_read_reply
    ret

/* ============================================================================
 * match_items
 * ============================================================================ */
match_items:
    mov     r12, [rip + items_ptr]
    mov     r13, [rip + matches_ptr]
    mov     r14d, [rip + items_cnt]
    xor     r15d, r15d
    xor     ebx, ebx
.L_match_loop:
    cmp     ebx, r14d
    jge     .L_match_done
    mov     rdi, [r12 + rbx*8]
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

item_matches_input:
    cmp     dword ptr [rip + input_len], 0
    je      .L_imi_yes
    push    rbx
    push    r12
    mov     r12, rdi
    lea     rbx, [rip + input_buf]
.L_imi_tok:
    movzx   eax, byte ptr [rbx]
    test    al, al
    jz      .L_imi_yes_pop
    cmp     al, ' '
    jne     .L_imi_find_end
    inc     rbx
    jmp     .L_imi_tok
.L_imi_find_end:
    mov     rsi, rbx
    xor     edx, edx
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
 * draw_menu - top search bar + 1px white separator + vertical match list below
 * ============================================================================ */
draw_menu:
    /* 1. Clear entire window with COL_NORM_BG */
    mov     eax, [rip + x_gc_bg_norm]
    xor     esi, esi
    xor     edx, edx
    mov     ecx, MENU_W
    mov     r8d, [rip + x_win_h]
    call    x11_fill_rect

    /* 2. Draw top search field background (y = 0..INPUT_H) */
    mov     eax, [rip + x_gc_bg_input]
    xor     esi, esi
    xor     edx, edx
    mov     ecx, MENU_W
    mov     r8d, INPUT_H
    call    x11_fill_rect

    /* 3. Draw 1px white separator line at y = INPUT_H */
    mov     eax, [rip + x_gc_border]
    xor     esi, esi
    mov     edx, INPUT_H
    mov     ecx, MENU_W
    mov     r8d, 1
    call    x11_fill_rect

    /* 4. Draw prompt inside search field */
    mov     r12d, PAD_X                 /* text_x */
    cmp     qword ptr [rip + opt_prompt], 0
    je      .L_draw_input
    mov     eax, [rip + x_gc_txt_input]
    mov     esi, r12d
    mov     edx, INPUT_Y_OFF
    mov     rcx, [rip + opt_prompt]
    mov     r8d, [rip + opt_prompt_len]
    call    x11_draw_text
    mov     eax, [rip + opt_prompt_len]
    imul    eax, CHAR_W
    add     r12d, eax

.L_draw_input:
    /* 5. Draw typed search text */
    mov     r8d, [rip + input_len]
    test    r8d, r8d
    jz      .L_draw_cursor
    mov     eax, [rip + x_gc_txt_input]
    mov     esi, r12d
    mov     edx, INPUT_Y_OFF
    lea     rcx, [rip + input_buf]
    call    x11_draw_text

.L_draw_cursor:
    /* 6. Draw white vertical cursor bar */
    mov     eax, [rip + cursor_pos]
    imul    eax, CHAR_W
    lea     esi, [r12d + eax]
    mov     eax, [rip + x_gc_border]
    mov     edx, 5
    mov     ecx, 2
    mov     r8d, INPUT_H - 10
    call    x11_fill_rect

    /* 6b. Draw right-aligned counter "cur/total" in top search bar */
    lea     rdi, [rip + counter_buf]
    mov     eax, [rip + matches_cnt]
    test    eax, eax
    jz      .L_cnt_zero
    mov     eax, [rip + sel_idx]
    inc     eax
.L_cnt_zero:
    call    format_uint
    mov     byte ptr [rdi], '/'
    inc     rdi
    mov     eax, [rip + matches_cnt]
    call    format_uint
    lea     rcx, [rip + counter_buf]
    mov     r8, rdi
    sub     r8, rcx                     /* r8d = counter_len */
    mov     eax, r8d
    imul    eax, CHAR_W
    mov     esi, MENU_W - PAD_X
    sub     esi, eax
    mov     eax, [rip + x_gc_txt_norm]
    mov     edx, INPUT_Y_OFF
    call    x11_draw_text

    /* 7. Draw vertical list of matches below the separator */
    mov     r13d, [rip + scroll_idx]
    mov     r14, [rip + matches_ptr]
    mov     r15d, [rip + matches_cnt]
    xor     r12d, r12d                  /* row = 0..opt_lines-1 */
.L_vert_loop:
    cmp     r13d, r15d
    jge     .L_draw_done
    cmp     r12d, [rip + opt_lines]
    jge     .L_draw_done

    mov     rdi, [r14 + r13*8]
    call    strlen
    mov     ebx, eax

    /* row_y = INPUT_H + 1 + row * LINE_H */
    mov     edx, r12d
    imul    edx, LINE_H
    add     edx, INPUT_H + 1
    push    rdx

    cmp     r13d, [rip + sel_idx]
    jne     .L_row_norm

    /* Selected row: fill with COL_SEL_BG, draw with x_gc_txt_sel */
    mov     eax, [rip + x_gc_bg_sel]
    xor     esi, esi
    mov     ecx, MENU_W
    mov     r8d, LINE_H
    call    x11_fill_rect

    pop     rdx
    add     edx, TEXT_Y_OFF
    mov     eax, [rip + x_gc_txt_sel]
    mov     esi, PAD_X
    mov     rcx, [r14 + r13*8]
    mov     r8d, ebx
    call    x11_draw_text
    jmp     .L_row_next

.L_row_norm:
    pop     rdx
    add     edx, TEXT_Y_OFF
    mov     eax, [rip + x_gc_txt_norm]
    mov     esi, PAD_X
    mov     rcx, [r14 + r13*8]
    mov     r8d, ebx
    call    x11_draw_text

.L_row_next:
    inc     r12d
    inc     r13d
    jmp     .L_vert_loop

.L_draw_done:
    /* 8. Atomic blit: CopyArea(x_pix -> x_win) + single flush syscall */
    mov     edx, 28
    call    x11_out_reserve
    mov     byte ptr [rdi], X_COPY_AREA
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 7
    mov     eax, [rip + x_pix]
    mov     [rdi + 4], eax
    mov     eax, [rip + x_win]
    mov     [rdi + 8], eax
    mov     eax, [rip + x_gc_bg_norm]
    mov     [rdi + 12], eax
    mov     dword ptr [rdi + 16], 0     /* src_x=0, src_y=0 */
    mov     dword ptr [rdi + 20], 0     /* dst_x=0, dst_y=0 */
    mov     word ptr [rdi + 24], MENU_W
    mov     eax, [rip + x_win_h]
    mov     [rdi + 26], ax
    call    x11_flush
    ret

/* x11_out_reserve(edx = bytes) -> rdi = write pointer inside x_out_buf */
x11_out_reserve:
    mov     r11d, [rip + x_out_len]
    lea     r10d, [r11d + edx]
    cmp     r10d, 16384
    jle     .L_res_ok
    push    rax
    push    rcx
    push    rdx
    push    rsi
    push    r8
    call    x11_flush
    pop     r8
    pop     rsi
    pop     rdx
    pop     rcx
    pop     rax
    xor     r11d, r11d
    mov     r10d, edx
.L_res_ok:
    mov     [rip + x_out_len], r10d
    lea     rdi, [rip + x_out_buf]
    add     rdi, r11
    ret

x11_flush:
    mov     edx, [rip + x_out_len]
    test    edx, edx
    jle     .L_fl_ret
    mov     dword ptr [rip + x_out_len], 0
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_out_buf]
    call    write_exact
.L_fl_ret:
    ret

/* x11_fill_rect(eax=gc, esi=x, edx=y, ecx=w, r8d=h) -> draws to offscreen x_pix */
x11_fill_rect:
    push    rdx
    mov     edx, 20
    call    x11_out_reserve
    pop     rdx
    mov     byte ptr [rdi], X_POLY_FILL_RECT
    mov     byte ptr [rdi + 1], 0
    mov     word ptr [rdi + 2], 5
    mov     r9d, [rip + x_pix]
    mov     [rdi + 4], r9d
    mov     [rdi + 8], eax
    mov     [rdi + 12], si
    mov     [rdi + 14], dx
    mov     [rdi + 16], cx
    mov     [rdi + 18], r8w
    ret

/* x11_draw_text(eax=gc, esi=x, edx=y, rcx=str, r8d=len) -> draws to offscreen x_pix */
x11_draw_text:
    test    r8d, r8d
    jle     .L_dt_ret
    cmp     r8d, 255
    jle     .L_dt_len_ok
    mov     r8d, 255
.L_dt_len_ok:
    /* req_len in dwords = (16 + len + 3) / 4; bytes = req_len * 4 */
    lea     r9d, [r8d + 19]
    shr     r9d, 2
    push    rdx
    mov     edx, r9d
    shl     edx, 2
    call    x11_out_reserve
    pop     rdx
    mov     byte ptr [rdi], X_IMAGE_TEXT8
    mov     [rdi + 1], r8b
    mov     [rdi + 2], r9w
    mov     r10d, [rip + x_pix]
    mov     [rdi + 4], r10d
    mov     [rdi + 8], eax
    mov     [rdi + 12], si
    mov     [rdi + 14], dx

    add     rdi, 16
    mov     rsi, rcx
    mov     ecx, r8d
    rep     movsb
.L_dt_ret:
    ret

/* ============================================================================
 * handle_keypress
 * ============================================================================ */
handle_keypress:
    movzx   eax, byte ptr [rip + x_rep_buf + 1]
    movzx   ecx, word ptr [rip + x_rep_buf + 28]
    sub     eax, [rip + x_min_keycode]
    jb      .L_hk_ret
    imul    eax, [rip + x_syms_per_kc]
    test    ecx, 1
    jz      .L_hk_noshift
    cmp     dword ptr [rip + x_syms_per_kc], 2
    jl      .L_hk_noshift
    inc     eax
.L_hk_noshift:
    lea     rsi, [rip + keymap]
    mov     eax, [rsi + rax*4]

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

    cmp     eax, 0x20
    jb      .L_hk_ret
    cmp     eax, 0x7e
    ja      .L_hk_ret

    mov     edx, [rip + input_len]
    cmp     edx, INPUT_CAP - 2
    jge     .L_hk_ret
    mov     ecx, [rip + cursor_pos]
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
    mov     edx, [rip + scroll_idx]
    add     edx, ecx
    cmp     eax, edx
    jl      .L_hk_redraw
    inc     dword ptr [rip + scroll_idx]
    jmp     .L_hk_redraw

.L_hk_return:
    cmp     dword ptr [rip + matches_cnt], 0
    je      .L_ret_input
    mov     rax, [rip + matches_ptr]
    mov     ecx, [rip + sel_idx]
    mov     rdi, [rax + rcx*8]
    jmp     .L_ret_have
.L_ret_input:
    cmp     byte ptr [rip + script_mode], 0
    jne     exit_fail                   /* in script mode, no match -> exit without exec */
    lea     rdi, [rip + input_buf]
.L_ret_have:
    cmp     byte ptr [rip + script_mode], 0
    jne     exec_selected_script

    /* Pipe/dmenu mode: write selected string + '\n' to stdout */
    push    rdi
    call    strlen
    mov     edx, eax
    pop     rsi
    mov     edi, 1
    mov     eax, SYS_WRITE
    syscall
    mov     byte ptr [rip + x_req_buf], '\n'
    mov     edi, 1
    lea     rsi, [rip + x_req_buf]
    mov     edx, 1
    mov     eax, SYS_WRITE
    syscall
    xor     edi, edi
    mov     eax, SYS_EXIT
    syscall

/* exec_selected_script(rdi = script filename) */
exec_selected_script:
    mov     r12, rdi
    /* Build full path: scripts_dir + "/" + filename */
    lea     rdi, [rip + exec_path]
    lea     rsi, [rip + scripts_dir]
    call    strcpy_end
    mov     byte ptr [rdi], '/'
    inc     rdi
    mov     rsi, r12
    call    strcpy_end

    /* Close X11 socket before fork */
    mov     edi, [rip + x_fd]
    mov     eax, SYS_CLOSE
    syscall

    /* fork() */
    mov     eax, SYS_FORK
    syscall
    test    rax, rax
    jnz     .L_parent_exit

    /* Child: setsid(), redirect stdio to /dev/null, execve */
    mov     eax, SYS_SETSID
    syscall

    lea     rdi, [rip + str_devnull]
    mov     esi, O_RDWR
    xor     edx, edx
    mov     eax, SYS_OPEN
    syscall
    test    rax, rax
    js      .L_do_exec
    mov     r13d, eax
    mov     edi, r13d
    xor     esi, esi
    mov     eax, SYS_DUP2
    syscall
    mov     edi, r13d
    mov     esi, 1
    mov     eax, SYS_DUP2
    syscall
    mov     edi, r13d
    mov     esi, 2
    mov     eax, SYS_DUP2
    syscall
    cmp     r13d, 2
    jle     .L_do_exec
    mov     edi, r13d
    mov     eax, SYS_CLOSE
    syscall

.L_do_exec:
    lea     rdi, [rip + exec_path]
    lea     rsi, [rip + exec_argv]
    mov     [rsi], rdi
    mov     qword ptr [rsi + 8], 0
    mov     rdx, [rip + envp]
    mov     eax, SYS_EXECVE
    syscall
    mov     edi, 127
    mov     eax, SYS_EXIT
    syscall

.L_parent_exit:
    xor     edi, edi
    mov     eax, SYS_EXIT
    syscall

exit_fail:
    mov     edi, 1
    mov     eax, SYS_EXIT
    syscall

/* ============================================================================
 * Helpers: strlen, strcpy_end, strcmp, parse_uint, read_exact, write_exact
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

/* strcpy_end(rdi = dst, rsi = src) -> rdi points to NUL terminator */
strcpy_end:
.L_sc:
    movzx   eax, byte ptr [rsi]
    mov     [rdi], al
    test    al, al
    jz      .L_sc_done
    inc     rdi
    inc     rsi
    jmp     .L_sc
.L_sc_done:
    ret

/* strcmp(rdi = a, rsi = b) -> eax */
strcmp:
.L_cmp:
    movzx   eax, byte ptr [rdi]
    movzx   ecx, byte ptr [rsi]
    cmp     al, cl
    jne     .L_cmp_diff
    test    al, al
    jz      .L_cmp_eq
    inc     rdi
    inc     rsi
    jmp     .L_cmp
.L_cmp_diff:
    sub     eax, ecx
    ret
.L_cmp_eq:
    xor     eax, eax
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

/* format_uint(eax = val, rdi = dst) -> rdi advanced past last digit */
format_uint:
    push    rbx
    push    rcx
    push    rdx
    mov     ecx, 10
    mov     rbx, rdi
    test    eax, eax
    jnz     .L_fu_div
    mov     byte ptr [rdi], '0'
    inc     rdi
    jmp     .L_fu_done
.L_fu_div:
    xor     edx, edx
    div     ecx
    add     dl, '0'
    mov     [rdi], dl
    inc     rdi
    test    eax, eax
    jnz     .L_fu_div
    /* Reverse digits in [rbx .. rdi-1] */
    lea     rcx, [rdi - 1]
.L_fu_rev:
    cmp     rbx, rcx
    jge     .L_fu_done
    mov     al, [rbx]
    mov     dl, [rcx]
    mov     [rbx], dl
    mov     [rcx], al
    inc     rbx
    dec     rcx
    jmp     .L_fu_rev
.L_fu_done:
    pop     rdx
    pop     rcx
    pop     rbx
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
