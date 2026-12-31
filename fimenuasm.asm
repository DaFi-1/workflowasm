/*
 * fimenuasm.asm - Ultra-Compact Pure x86_64 Assembly dmenu-5.4 & Script Launcher
 *
 * Zero C, zero libc, zero external libraries, zero .data section.
 * Speaks raw X11 wire protocol over /tmp/.X11-unix/X<N> via Linux syscalls.
 *
 * Performance & Architecture:
 *   - Pipelined X11 startup (QueryPointer + Xinerama + GetKeyboardMapping in 1 write)
 *   - Single-write batched UI creation (4 GCs, Pixmap double-buffering, SetInputFocus, GrabKeyboard)
 *   - Tear-free offscreen Pixmap + single-write atomic CopyArea frame swap
 *   - Pre-tokenized multi-term matcher with O(M) incremental narrowing on append
 *   - In-place Shellsort (O(N log N) avg, O(1) space) for script directory listing
 *   - Table-driven key dispatch (low cyclomatic complexity)
 *   - Single right-sized SYS_MMAP (64 KB script mode / 1 MB pipe mode) + overlaid .bss
 *
 * Supported flags:
 *   -i          match items case-insensitively (default on in script mode)
 *   -l <lines>  override visible match lines
 *   -g <x,y,w,h> display menu centered on monitor rect x,y,w,h
 *   -m <mon>    display menu on Xinerama monitor index <mon>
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
.equ SYS_NANOSLEEP,  35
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
.equ PROT_RW,        3              /* PROT_READ | PROT_WRITE */
.equ MAP_PRIV_ANON,  0x22           /* MAP_PRIVATE | MAP_ANON */

/* X11 opcodes & events */
.equ X_CREATE_WINDOW,   1
.equ X_MAP_WINDOW,      8
.equ X_GRAB_KEYBOARD,   31
.equ X_QUERY_POINTER,   38
.equ X_TRANSLATE_COORDS, 40
.equ X_SET_INPUT_FOCUS, 42
.equ X_GET_INPUT_FOCUS, 43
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
.equ COL_BORDER,     0xffffff       /* border, separator & cursor color */

.equ COL_NORM_BG,    0x000000       /* window & search bar background */
.equ COL_NORM_FG,    0xd0d0d0       /* list text & counter */
.equ COL_SEL_BG,     0xffffff       /* selected item background */
.equ COL_SEL_FG,     0x000000       /* selected item text */

/* Font & row metrics (core X11 "fixed" 6x13 font) */
.equ CHAR_W,         6
.equ LINE_H,         16
.equ INPUT_H,        22
.equ TEXT_Y_OFF,     12
.equ INPUT_Y_OFF,    15
.equ PAD_X,          8

/* Arena & buffer limits */
.equ SCRIPT_ARENA,   (64 * 1024)    /* 64 KB single arena for script mode */
.equ PIPE_ARENA,     (1024 * 1024)  /* 1 MB single arena for stdin pipe mode */
.equ SCRIPT_MAX_IT,  2048
.equ PIPE_MAX_IT,    32768
.equ INPUT_CAP,      512
.equ MAX_TOKENS,     16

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
str_display:       .ascii "DISPLAY="
str_home:          .ascii "HOME="
str_scripts_1:     .asciz "/dotfiles/scripts"
str_scripts_2:     .asciz "/.config/i3/scripts"
str_nviciod:       .asciz "nviciod.sh"
str_devnull:       .asciz "/dev/null"
str_def_prompt:    .ascii "> "
.equ str_def_prompt_len, . - str_def_prompt

/* Table-driven key dispatch: (uint16 keysym, int16 rel_offset from key_disp_base) */
.align 2
ctrl_key_tbl:
    .word 'c', exit_fail - key_disp_base
    .word 'g', exit_fail - key_disp_base
    .word 'h', .L_hk_bs - key_disp_base
    .word 'a', .L_hk_home - key_disp_base
    .word 'e', .L_hk_end - key_disp_base
    .word 'n', .L_hk_next - key_disp_base
    .word 'p', .L_hk_prev - key_disp_base
    .word 'u', .L_hk_clear - key_disp_base
    .word 0,   0

special_key_tbl:
    .word XK_Escape,    exit_fail - key_disp_base
    .word XK_Return,    .L_hk_return - key_disp_base
    .word XK_KP_Enter,  .L_hk_return - key_disp_base
    .word XK_BackSpace, .L_hk_bs - key_disp_base
    .word XK_Left,      .L_hk_prev - key_disp_base
    .word XK_Up,        .L_hk_prev - key_disp_base
    .word XK_Right,     .L_hk_next - key_disp_base
    .word XK_Down,      .L_hk_next - key_disp_base
    .word XK_Tab,       .L_hk_next - key_disp_base
    .word XK_Home,      .L_hk_home - key_disp_base
    .word XK_End,       .L_hk_end - key_disp_base
    .word 0,            0

/* Zero .data section -> saves a full 4 KB ELF page on disk! */
.section .bss
.align 8
argc:              .quad 0
argv:              .quad 0
envp:              .quad 0
home_dir:          .quad 0

opt_prompt:        .quad 0
opt_prompt_len:    .long 0
opt_lines:         .long 0
opt_mon:           .long 0
opt_icase:         .byte 0
opt_mon_set:       .byte 0
opt_geom_set:      .byte 0
script_mode:       .byte 0

.align 4
x_fd:              .long 0
x_rid_next:        .long 0
x_root:            .long 0
x_visual:          .long 0
x_root_depth:      .long 0
x_mon_x:           .long 0
x_mon_y:           .long 0
x_mon_w:           .long 0
x_mon_h:           .long 0
x_min_keycode:     .long 0
x_max_keycode:     .long 0
x_syms_per_kc:     .long 0
x_win:             .long 0
x_pix:             .long 0
x_font:            .long 0
x_win_h:           .long 0
/* Only 4 GCs total (down from 7) */
x_gc_bg:           .long 0          /* fg=0x000000, bg=0x000000 (clear & CopyArea) */
x_gc_white:        .long 0          /* fg=0xffffff, bg=0x000000 (input, sep, cursor, sel fill) */
x_gc_norm:         .long 0          /* fg=0xd0d0d0, bg=0x000000 (normal text & counter) */
x_gc_sel_txt:      .long 0          /* fg=0x000000, bg=0xffffff (selected text) */

/* Arena pointers (carved from 1 single SYS_MMAP) */
.align 8
arena_str:         .quad 0
items_ptr:         .quad 0
matches_ptr:       .quad 0
items_cnt:         .long 0
matches_cnt:       .long 0
sel_idx:           .long 0
scroll_idx:        .long 0

/* Pre-tokenized input state */
.align 8
tok_ptrs:          .space MAX_TOKENS * 8
tok_lens:          .space MAX_TOKENS * 4
tok_cnt:           .long 0

/* Input & path buffers */
input_buf:         .space INPUT_CAP
input_len:         .long 0
cursor_pos:        .long 0
counter_buf:       .space 24
scripts_dir:       .space 256
exec_path:         .space 512
exec_argv:         .space 16
sockaddr_un:       .space 110

/* X11 I/O buffers (x_rep_buf also overlays getdents64 & termios during startup!) */
.align 4
x_out_len:         .long 0
x_out_buf:         .space 4096
x_rep_buf:         .space 16384
keymap:            .space 32768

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
    call    load_items
    call    x11_connect
    call    x11_startup_pipeline        /* QueryPointer + Xinerama + Keymap in 1 RT */
    call    x11_setup_ui                /* OpenFont + Window + Pixmap + 4 GCs + Map + Focus + Grab in 1 write */
    xor     edi, edi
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
    cmp     eax, EV_KEY_PRESS
    je      .L_on_key
    cmp     eax, EV_EXPOSE
    je      .L_on_expose
    cmp     eax, EV_BUTTON_PRESS
    jne     event_loop
    call    x11_focus_and_grab
    call    x11_flush
    call    x11_read_reply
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
    push    1
    pop     r12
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
    jne     1f
    mov     byte ptr [rip + opt_icase], 1
    jmp     .L_arg_next
1:  cmp     al, 'v'
    jne     2f
    push    SYS_WRITE
    pop     rax
    push    1
    pop     rdi
    lea     rsi, [rip + str_version]
    push    str_version_len
    pop     rdx
    syscall
    jmp     exit_ok
2:  cmp     al, 'l'
    jne     3f
    inc     r12
    cmp     r12, r13
    jge     .L_arg_done
    mov     rdi, [r14 + r12*8]
    call    parse_uint
    mov     [rip + opt_lines], eax
    jmp     .L_arg_next
3:  cmp     al, 'g'
    jne     4f
    inc     r12
    cmp     r12, r13
    jge     .L_arg_done
    mov     rdi, [r14 + r12*8]
    call    parse_int
    mov     r8d, eax
    cmp     byte ptr [rdi], ','
    jne     .L_arg_next
    inc     rdi
    call    parse_int
    mov     r9d, eax
    cmp     byte ptr [rdi], ','
    jne     .L_arg_next
    inc     rdi
    call    parse_int
    mov     r10d, eax
    cmp     byte ptr [rdi], ','
    jne     .L_arg_next
    inc     rdi
    call    parse_int
    test    r10d, r10d
    jle     .L_arg_next
    test    eax, eax
    jle     .L_arg_next
    mov     [rip + x_mon_x], r8d
    mov     [rip + x_mon_y], r9d
    mov     [rip + x_mon_w], r10d
    mov     [rip + x_mon_h], eax
    mov     byte ptr [rip + opt_geom_set], 1
    jmp     .L_arg_next
4:  cmp     al, 'm'
    jne     5f
    inc     r12
    cmp     r12, r13
    jge     .L_arg_done
    mov     rdi, [r14 + r12*8]
    call    parse_uint
    mov     [rip + opt_mon], eax
    mov     byte ptr [rip + opt_mon_set], 1
    jmp     .L_arg_next
5:  cmp     al, 'p'
    jne     .L_arg_next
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
 * mmap_arena(esi = total_bytes, r8d = max_items) -> carves items, matches, str pool
 * Single SYS_MMAP call instead of 3!
 * ============================================================================ */
mmap_arena:
    push    r8
    xor     edi, edi
    push    PROT_RW
    pop     rdx
    push    MAP_PRIV_ANON
    pop     r10
    push    -1
    pop     r8
    xor     r9d, r9d
    push    SYS_MMAP
    pop     rax
    syscall
    pop     r8
    mov     [rip + items_ptr], rax
    lea     rcx, [rax + r8*8]
    mov     [rip + matches_ptr], rcx
    lea     rcx, [rcx + r8*8]
    mov     [rip + arena_str], rcx
    ret

/* ============================================================================
 * load_items - TTY/empty -> 64 KB script arena; pipe -> 1 MB pipe arena
 * ============================================================================ */
load_items:
    xor     edi, edi
    mov     esi, TCGETS
    lea     rdx, [rip + x_rep_buf]      /* overlay termios on x_rep_buf */
    push    SYS_IOCTL
    pop     rax
    syscall
    test    rax, rax
    jz      load_scripts_dir

    /* Pipe mode: single 1 MB arena (512 KB pointers + 512 KB string pool) */
    mov     esi, PIPE_ARENA
    mov     r8d, PIPE_MAX_IT
    call    mmap_arena

    mov     r12, [rip + arena_str]
    xor     r13d, r13d
.L_read_loop:
    mov     edx, (PIPE_ARENA - PIPE_MAX_IT * 16 - 1)
    sub     edx, r13d
    jle     .L_read_eof
    lea     rsi, [r12 + r13]
    xor     edi, edi
    xor     eax, eax                    /* SYS_READ = 0 */
    syscall
    test    rax, rax
    jle     .L_read_eof
    add     r13, rax
    jmp     .L_read_loop

.L_read_eof:
    test    r13, r13
    jz      load_scripts_dir_reused

    mov     byte ptr [r12 + r13], 0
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
    cmp     ebx, PIPE_MAX_IT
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
    cmp     ebx, PIPE_MAX_IT
    jge     .L_split_done
    mov     [r14 + rbx*8], rsi
    inc     ebx
.L_split_done:
    mov     [rip + items_cnt], ebx
    ret

/* ============================================================================
 * load_scripts_dir - 64 KB single arena, overlaid getdents64, Shellsort O(N log N)
 * ============================================================================ */
load_scripts_dir:
    mov     esi, SCRIPT_ARENA
    mov     r8d, SCRIPT_MAX_IT
    call    mmap_arena

load_scripts_dir_reused:
    mov     byte ptr [rip + script_mode], 1
    mov     byte ptr [rip + opt_icase], 1
    cmp     qword ptr [rip + opt_prompt], 0
    jne     1f
    lea     rax, [rip + str_def_prompt]
    mov     [rip + opt_prompt], rax
    mov     dword ptr [rip + opt_prompt_len], str_def_prompt_len
1:
    lea     rsi, [rip + str_home]
    push    5
    pop     rcx
    call    find_env
    test    rax, rax
    jz      .L_lsd_done
    mov     [rip + home_dir], rax

    /* Try $HOME/dotfiles/scripts, fallback $HOME/.config/i3/scripts */
    lea     rsi, [rip + str_scripts_1]
    call    open_home_dir
    test    eax, eax
    jns     .L_dir_ok
    lea     rsi, [rip + str_scripts_2]
    call    open_home_dir
    test    eax, eax
    js      .L_lsd_done

.L_dir_ok:
    mov     r12d, eax
    mov     r13, [rip + arena_str]
    mov     r14, [rip + items_ptr]
    xor     r15d, r15d

.L_gd_loop:
    mov     edi, r12d
    lea     rsi, [rip + x_rep_buf]      /* overlay getdents64 on x_rep_buf */
    mov     edx, 8192
    mov     eax, SYS_GETDENTS64
    syscall
    test    rax, rax
    jle     .L_gd_done

    mov     rcx, rax
    xor     rbx, rbx
.L_ent_loop:
    cmp     rbx, rcx
    jge     .L_gd_loop
    lea     rsi, [rip + x_rep_buf]
    add     rsi, rbx
    movzx   edx, word ptr [rsi + 16]
    push    rcx
    push    rdx
    lea     rdi, [rsi + 19]

    cmp     byte ptr [rdi], '.'
    je      .L_ent_skip
    push    rdi
    call    strlen
    pop     rdi
    cmp     eax, 4
    jl      .L_ent_skip
    cmp     byte ptr [rdi + rax - 3], '.'
    jne     .L_ent_skip
    cmp     word ptr [rdi + rax - 2], 0x6873 /* "sh" little-endian */
    jne     .L_ent_skip

    push    rdi
    lea     rsi, [rip + str_nviciod]
    call    strcmp
    pop     rdi
    test    eax, eax
    jz      .L_ent_skip

    cmp     r15d, SCRIPT_MAX_IT
    jge     .L_ent_skip
    mov     [r14 + r15*8], r13
    inc     r15d
    mov     rsi, rdi
    mov     rdi, r13
    call    strcpy_end
    lea     r13, [rdi + 1]

.L_ent_skip:
    pop     rdx
    pop     rcx
    add     rbx, rdx
    jmp     .L_ent_loop

.L_gd_done:
    mov     edi, r12d
    push    SYS_CLOSE
    pop     rax
    syscall
    mov     [rip + items_cnt], r15d

    /* In-place Shellsort (Knuth gaps: 1, 4, 13, 40, ... -> O(N^1.25) / O(N log N) avg) */
    cmp     r15d, 2
    jl      .L_lsd_done
    push    1
    pop     r8                          /* gap = 1 */
.L_gap_init:
    lea     rax, [r8 + r8*2 + 1]
    cmp     eax, r15d
    jge     .L_gap_loop
    mov     r8, rax
    jmp     .L_gap_init

.L_gap_loop:
    mov     rbx, r8                     /* i = gap */
.L_sh_outer:
    cmp     ebx, r15d
    jge     .L_gap_next
    mov     r12, [r14 + rbx*8]          /* key */
    mov     rcx, rbx                    /* j = i */
.L_sh_inner:
    cmp     rcx, r8
    jl      .L_sh_place
    mov     r9, rcx
    sub     r9, r8                      /* j - gap */
    mov     rdi, [r14 + r9*8]
    mov     rsi, r12
    push    rcx
    push    r8
    push    r9
    call    strcmp
    pop     r9
    pop     r8
    pop     rcx
    test    eax, eax
    jle     .L_sh_place
    mov     rdx, [r14 + r9*8]
    mov     [r14 + rcx*8], rdx
    mov     rcx, r9
    jmp     .L_sh_inner
.L_sh_place:
    mov     [r14 + rcx*8], r12
    inc     rbx
    jmp     .L_sh_outer

.L_gap_next:
    cmp     r8, 1
    jle     .L_lsd_done
    mov     rax, r8
    xor     edx, edx
    push    3
    pop     rcx
    div     rcx                         /* gap /= 3 */
    mov     r8, rax
    jmp     .L_gap_loop
.L_lsd_done:
    ret

/* open_home_dir(rsi = suffix) -> eax = fd or negative */
open_home_dir:
    push    rsi
    lea     rdi, [rip + scripts_dir]
    mov     rsi, [rip + home_dir]
    call    strcpy_end
    pop     rsi
    call    strcpy_end
    lea     rdi, [rip + scripts_dir]
    mov     esi, O_RDONLY | O_DIRECTORY
    xor     edx, edx
    push    SYS_OPEN
    pop     rax
    syscall
    ret

/* ============================================================================
 * x11_connect
 * ============================================================================ */
x11_connect:
    lea     rsi, [rip + str_display]
    push    8
    pop     rcx
    call    find_env
    xor     r13d, r13d
    test    rax, rax
    jz      .L_env_done
.L_find_colon:
    movzx   ecx, byte ptr [rax]
    test    cl, cl
    jz      .L_env_done
    cmp     cl, ':'
    je      .L_got_colon
    inc     rax
    jmp     .L_find_colon
.L_got_colon:
    lea     r13, [rax + 1]
.L_env_done:
    lea     rdi, [rip + sockaddr_un]
    mov     word ptr [rdi], AF_UNIX
    add     rdi, 2
    lea     rsi, [rip + str_x11_prefix]
    push    str_x11_prefix_len
    pop     rcx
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

    push    AF_UNIX
    pop     rdi
    push    SOCK_STREAM
    pop     rsi
    xor     edx, edx
    push    SYS_SOCKET
    pop     rax
    syscall
    test    rax, rax
    js      exit_fail
    mov     [rip + x_fd], eax

    mov     edi, eax
    lea     rsi, [rip + sockaddr_un]
    mov     rdx, r14
    push    SYS_CONNECT
    pop     rax
    syscall
    test    rax, rax
    js      exit_fail

    /* X11 Setup Request (12 bytes) */
    push    12
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], 0x000b006c
    mov     qword ptr [rdi + 4], 0
    call    x11_flush

    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    push    8
    pop     rdx
    call    read_exact
    cmp     byte ptr [rip + x_rep_buf], 1
    jne     exit_fail

    movzx   r12d, word ptr [rip + x_rep_buf + 6]
    shl     r12d, 2
    mov     edx, r12d
    cmp     edx, 16376
    jle     1f
    mov     edx, 16376
1:  sub     r12d, edx                   /* remaining setup bytes to drain */
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf + 8]
    call    read_exact
    test    rax, rax
    js      exit_fail
2:  test    r12d, r12d
    jle     3f
    mov     edx, r12d
    cmp     edx, 4096
    jle     4f
    mov     edx, 4096
4:  sub     r12d, edx
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_out_buf]      /* reuse empty 4 KB out buf to drain */
    call    read_exact
    test    rax, rax
    js      exit_fail
    jmp     2b
3:

    lea     rbx, [rip + x_rep_buf + 8]
    mov     eax, [rbx + 4]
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
    cmp     byte ptr [rip + opt_geom_set], 0
    jne     1f
    movzx   eax, word ptr [rsi + 20]
    mov     [rip + x_mon_w], eax
    movzx   eax, word ptr [rsi + 22]
    mov     [rip + x_mon_h], eax
1:  mov     eax, [rsi + 32]
    mov     [rip + x_visual], eax
    movzx   eax, byte ptr [rsi + 38]
    mov     [rip + x_root_depth], eax
    ret

/* ============================================================================
 * x11_startup_pipeline - Pipeline QueryPointer + QueryExtension + GetKeyboardMapping
 * Collapses 3 serial X11 round-trips into 1 single SYS_WRITE!
 * ============================================================================ */
x11_startup_pipeline:
    /* 1. Queue QueryPointer(root) (8B) */
    push    8
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (2 << 16) | X_QUERY_POINTER
    mov     eax, [rip + x_root]
    mov     [rdi + 4], eax

    /* 2. Queue GetInputFocus() (4B) */
    push    4
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (1 << 16) | X_GET_INPUT_FOCUS

    /* 3. Queue QueryExtension("XINERAMA") (16B) */
    push    16
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (4 << 16) | X_QUERY_EXTENSION
    mov     dword ptr [rdi + 4], 8
    mov     rax, qword ptr [rip + str_xinerama]
    mov     [rdi + 8], rax

    /* 4. Queue GetKeyboardMapping (8B) */
    push    8
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (2 << 16) | X_GET_KBD_MAPPING
    mov     eax, [rip + x_min_keycode]
    mov     [rdi + 4], al
    mov     ecx, [rip + x_max_keycode]
    sub     ecx, eax
    inc     ecx
    mov     [rdi + 5], cl
    mov     word ptr [rdi + 6], 0

    /* Flush all 4 requests in 1 syscall! */
    call    x11_flush

    /* Reply 1: QueryPointer (root_x @ +16, root_y @ +18) */
    call    x11_read_reply
    movsx   r12d, word ptr [rip + x_rep_buf + 16] /* ptr_x */
    movsx   r13d, word ptr [rip + x_rep_buf + 18] /* ptr_y */

    /* Reply 2: GetInputFocus (focus window @ +8) */
    call    x11_read_reply
    mov     r15d, [rip + x_rep_buf + 8]

    /* Reply 3: QueryExtension("XINERAMA") */
    call    x11_read_reply
    xor     r14d, r14d
    cmp     byte ptr [rip + x_rep_buf + 8], 1
    jne     .L_pipe_km
    movzx   r14d, byte ptr [rip + x_rep_buf + 9]  /* xinerama major_opcode */

.L_pipe_km:
    /* Reply 4: GetKeyboardMapping */
    call    x11_read_reply
    test    rax, rax
    js      exit_fail
    movzx   eax, byte ptr [rip + x_rep_buf + 1]
    mov     [rip + x_syms_per_kc], eax
    mov     edx, [rip + x_rep_buf + 4]
    shl     edx, 2
    cmp     edx, 32768
    jle     1f
    mov     edx, 32768
1:  mov     edi, [rip + x_fd]
    lea     rsi, [rip + keymap]
    call    read_exact

    /* Explicit -g x,y,w,h skips Xinerama/focus/pointer detection completely */
    cmp     byte ptr [rip + opt_geom_set], 0
    jne     .L_mon_done

    /* Optional XineramaQueryScreens if extension present */
    test    r14d, r14d
    jz      .L_mon_done

    /* If -m was not passed and a client window has focus, prefer its monitor over pointer */
    cmp     byte ptr [rip + opt_mon_set], 0
    jne     .L_mon_query_screens
    cmp     r15d, 1
    jbe     .L_mon_query_screens
    cmp     r15d, [rip + x_root]
    je      .L_mon_query_screens

    push    16
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (4 << 16) | X_TRANSLATE_COORDS
    mov     [rdi + 4], r15d
    mov     eax, [rip + x_root]
    mov     [rdi + 8], eax
    mov     dword ptr [rdi + 12], 0             /* src_x=0, src_y=0 */
    call    x11_flush
    call    x11_read_reply
    test    rax, rax
    js      .L_mon_query_screens
    cmp     byte ptr [rip + x_rep_buf + 1], 1   /* same_screen */
    jne     .L_mon_query_screens
    movsx   r12d, word ptr [rip + x_rep_buf + 12] /* focus_x */
    movsx   r13d, word ptr [rip + x_rep_buf + 14] /* focus_y */

.L_mon_query_screens:
    push    4
    pop     rdx
    call    x11_out_reserve
    mov     [rdi], r14b
    mov     byte ptr [rdi + 1], 5
    mov     word ptr [rdi + 2], 1
    call    x11_flush

    call    x11_read_reply
    mov     r14d, [rip + x_rep_buf + 8]
    mov     edx, [rip + x_rep_buf + 4]
    shl     edx, 2
    test    edx, edx
    jle     .L_mon_done
    cmp     edx, 4096
    jg      .L_mon_done
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf + 32]
    call    read_exact

    /* Explicit -m <mon> takes precedence over focus/pointer detection */
    cmp     byte ptr [rip + opt_mon_set], 0
    je      .L_mon_auto
    mov     eax, [rip + opt_mon]
    cmp     eax, r14d
    jae     .L_mon_fallback
    lea     rsi, [rip + x_rep_buf + 32]
    lea     rsi, [rsi + rax*8]
    movsx   eax, word ptr [rsi + 0]
    movsx   ecx, word ptr [rsi + 2]
    movzx   edx, word ptr [rsi + 4]
    movzx   r8d, word ptr [rsi + 6]
    jmp     .L_mon_store

.L_mon_auto:
    xor     ebx, ebx
    lea     rsi, [rip + x_rep_buf + 32]
.L_mon_loop:
    cmp     ebx, r14d
    jge     .L_mon_fallback
    movsx   eax, word ptr [rsi + 0]
    movsx   ecx, word ptr [rsi + 2]
    movzx   edx, word ptr [rsi + 4]
    movzx   r8d, word ptr [rsi + 6]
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
    jmp     .L_mon_store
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
.L_mon_store:
    mov     [rip + x_mon_x], eax
    mov     [rip + x_mon_y], ecx
    mov     [rip + x_mon_w], edx
    mov     [rip + x_mon_h], r8d
.L_mon_done:
    ret

/* ============================================================================
 * x11_setup_ui - Batches ALL UI setup + Focus + Grab into 1 single SYS_WRITE!
 * ============================================================================ */
x11_alloc_id:
    mov     eax, [rip + x_rid_next]
    inc     dword ptr [rip + x_rid_next]
    ret

x11_setup_ui:
    /* 1. OpenFont("fixed") (20B) */
    call    x11_alloc_id
    mov     [rip + x_font], eax
    push    20
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (5 << 16) | X_OPEN_FONT
    mov     [rdi + 4], eax
    mov     dword ptr [rdi + 8], str_font_len
    mov     eax, dword ptr [rip + str_font]
    mov     [rdi + 12], eax
    mov     byte ptr [rdi + 16], 'd'

    /* 2. Centered window geometry */
    mov     eax, [rip + opt_lines]
    test    eax, eax
    jg      1f
    mov     eax, (MENU_H - INPUT_H - 1) / LINE_H
    mov     [rip + opt_lines], eax
    mov     dword ptr [rip + x_win_h], MENU_H
    jmp     2f
1:  imul    eax, LINE_H
    add     eax, INPUT_H + 1
    mov     [rip + x_win_h], eax
2:  mov     r13d, [rip + x_mon_w]
    sub     r13d, MENU_W
    sar     r13d, 1
    add     r13d, [rip + x_mon_x]
    mov     r12d, [rip + x_mon_h]
    sub     r12d, [rip + x_win_h]
    sar     r12d, 1
    add     r12d, [rip + x_mon_y]

    /* 3. CreateWindow (48B) */
    call    x11_alloc_id
    mov     [rip + x_win], eax
    push    48
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (12 << 16) | X_CREATE_WINDOW
    mov     [rdi + 4], eax
    mov     ecx, [rip + x_root]
    mov     [rdi + 8], ecx
    mov     [rdi + 12], r13w
    mov     [rdi + 14], r12w
    mov     word ptr [rdi + 16], MENU_W
    mov     ecx, [rip + x_win_h]
    mov     [rdi + 18], cx
    mov     dword ptr [rdi + 20], (1 << 16) | BORDER_PX
    mov     ecx, [rip + x_visual]
    mov     [rdi + 24], ecx
    mov     dword ptr [rdi + 28], 0x0a0a
    mov     dword ptr [rdi + 32], COL_NORM_BG
    mov     dword ptr [rdi + 36], COL_BORDER
    mov     dword ptr [rdi + 40], 1
    mov     dword ptr [rdi + 44], 0x8005

    /* 4. CreatePixmap (16B) */
    call    x11_alloc_id
    mov     [rip + x_pix], eax
    push    16
    pop     rdx
    call    x11_out_reserve
    mov     byte ptr [rdi], X_CREATE_PIXMAP
    mov     ecx, [rip + x_root_depth]
    mov     [rdi + 1], cl
    mov     word ptr [rdi + 2], 4
    mov     [rdi + 4], eax
    mov     ecx, [rip + x_win]
    mov     [rdi + 8], ecx
    mov     word ptr [rdi + 12], MENU_W
    mov     ecx, [rip + x_win_h]
    mov     [rdi + 14], cx

    /* 5. Create 4 GCs (down from 7) */
    call    x11_alloc_id
    mov     [rip + x_gc_bg], eax
    mov     esi, COL_NORM_BG
    mov     edx, COL_NORM_BG
    call    x11_queue_gc

    call    x11_alloc_id
    mov     [rip + x_gc_white], eax
    mov     esi, COL_BORDER
    mov     edx, COL_NORM_BG
    call    x11_queue_gc

    call    x11_alloc_id
    mov     [rip + x_gc_norm], eax
    mov     esi, COL_NORM_FG
    mov     edx, COL_NORM_BG
    call    x11_queue_gc

    call    x11_alloc_id
    mov     [rip + x_gc_sel_txt], eax
    mov     esi, COL_SEL_FG
    mov     edx, COL_SEL_BG
    call    x11_queue_gc

    /* 6. MapWindow (8B) */
    push    8
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (2 << 16) | X_MAP_WINDOW
    mov     eax, [rip + x_win]
    mov     [rdi + 4], eax

    /* 7. SetInputFocus + GrabKeyboard (retry up to 200x 1ms if WM still holds key grab) */
    call    x11_focus_and_grab
    call    x11_flush
    call    x11_read_reply
    cmp     byte ptr [rip + x_rep_buf + 1], 0   /* GrabSuccess == 0? */
    je      .L_grab_ok
    push    200
    pop     rbx
.L_grab_retry:
    push    1000000                             /* tv_nsec = 1 ms */
    push    0                                   /* tv_sec = 0 */
    mov     rdi, rsp
    xor     esi, esi
    push    SYS_NANOSLEEP
    pop     rax
    syscall
    add     rsp, 16
    call    x11_focus_and_grab
    call    x11_flush
    call    x11_read_reply
    cmp     byte ptr [rip + x_rep_buf + 1], 0
    je      .L_grab_ok
    dec     rbx
    jnz     .L_grab_retry
.L_grab_ok:
    ret

/* x11_queue_gc(eax=gc_id, esi=fg, edx=bg) */
x11_queue_gc:
    push    rdx
    push    32
    pop     rdx
    call    x11_out_reserve
    pop     rdx
    mov     dword ptr [rdi], (8 << 16) | X_CREATE_GC
    mov     [rdi + 4], eax
    mov     ecx, [rip + x_win]
    mov     [rdi + 8], ecx
    mov     dword ptr [rdi + 12], 0x1400c
    mov     [rdi + 16], esi
    mov     [rdi + 20], edx
    mov     ecx, [rip + x_font]
    mov     [rdi + 24], ecx
    mov     dword ptr [rdi + 28], 0
    ret

/* x11_focus_and_grab - queues SetInputFocus(12B) + GrabKeyboard(16B) */
x11_focus_and_grab:
    push    28
    pop     rdx
    call    x11_out_reserve
    /* SetInputFocus */
    mov     dword ptr [rdi], (3 << 16) | (1 << 8) | X_SET_INPUT_FOCUS
    mov     eax, [rip + x_win]
    mov     [rdi + 4], eax
    mov     dword ptr [rdi + 8], 0
    /* GrabKeyboard */
    mov     dword ptr [rdi + 12], (4 << 16) | (1 << 8) | X_GRAB_KEYBOARD
    mov     [rdi + 16], eax
    mov     dword ptr [rdi + 20], 0
    mov     dword ptr [rdi + 24], 0x00000101
    ret

/* ============================================================================
 * match_items(edi = 0 full scan | 1 incremental narrow on matches_ptr)
 * Pre-tokenizes input_buf ONCE, then filters O(M) on append or O(N) on edit!
 * ============================================================================ */
match_items:
    /* Pre-tokenize input_buf into tok_ptrs / tok_lens */
    lea     rbx, [rip + input_buf]
    lea     r10, [rip + tok_ptrs]
    lea     r11, [rip + tok_lens]
    xor     r8d, r8d                    /* tok_cnt = 0 */
.L_tok_skip:
    movzx   eax, byte ptr [rbx]
    test    al, al
    jz      .L_tok_done
    cmp     al, ' '
    jne     .L_tok_start
    inc     rbx
    jmp     .L_tok_skip
.L_tok_start:
    cmp     r8d, MAX_TOKENS
    jge     .L_tok_done
    mov     [r10 + r8*8], rbx
    xor     ecx, ecx
.L_tok_len:
    movzx   eax, byte ptr [rbx + rcx]
    test    al, al
    jz      .L_tok_save
    cmp     al, ' '
    je      .L_tok_save
    inc     rcx
    jmp     .L_tok_len
.L_tok_save:
    mov     [r11 + r8*4], ecx
    inc     r8d
    add     rbx, rcx
    jmp     .L_tok_skip
.L_tok_done:
    mov     [rip + tok_cnt], r8d

    /* Choose source array: matches_ptr (incremental) or items_ptr (full) */
    mov     r13, [rip + matches_ptr]
    test    edi, edi
    jnz     .L_src_incr
    mov     r12, [rip + items_ptr]
    mov     r14d, [rip + items_cnt]
    jmp     .L_src_go
.L_src_incr:
    mov     r12, r13
    mov     r14d, [rip + matches_cnt]
.L_src_go:
    xor     r15d, r15d
    xor     ebx, ebx
.L_match_loop:
    cmp     ebx, r14d
    jge     .L_match_done
    mov     rdi, [r12 + rbx*8]
    call    item_matches_tokens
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

/* item_matches_tokens(rdi = item) -> eax (1/0) */
item_matches_tokens:
    mov     r10d, [rip + tok_cnt]
    test    r10d, r10d
    jz      .L_imt_yes
    push    rbx
    push    r12
    mov     r12, rdi
    xor     ebx, ebx
.L_imt_loop:
    cmp     ebx, r10d
    jge     .L_imt_yes_pop
    lea     rax, [rip + tok_ptrs]
    mov     rsi, [rax + rbx*8]
    lea     rax, [rip + tok_lens]
    mov     edx, [rax + rbx*4]
    mov     rdi, r12
    call    contains_substr
    test    eax, eax
    jz      .L_imt_no_pop
    inc     ebx
    jmp     .L_imt_loop
.L_imt_yes_pop:
    pop     r12
    pop     rbx
.L_imt_yes:
    push    1
    pop     rax
    ret
.L_imt_no_pop:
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
    lea     r11d, [eax - 'A']
    cmp     r11b, 25
    ja      1f
    or      al, 0x20
1:  lea     r11d, [r9d - 'A']
    cmp     r11b, 25
    ja      .L_cs_cmp
    or      r9b, 0x20
.L_cs_cmp:
    cmp     al, r9b
    jne     .L_cs_adv
    inc     ecx
    jmp     .L_cs_inner
.L_cs_adv:
    inc     rdi
    jmp     .L_cs_outer
.L_cs_yes:
    push    1
    pop     rax
    ret
.L_cs_no:
    xor     eax, eax
    ret

/* ============================================================================
 * draw_menu - Offscreen Pixmap render + single atomic CopyArea flush
 * ============================================================================ */
draw_menu:
    /* 1. Clear Pixmap to #000000 */
    mov     eax, [rip + x_gc_bg]
    xor     esi, esi
    xor     edx, edx
    mov     ecx, MENU_W
    mov     r8d, [rip + x_win_h]
    call    x11_fill_rect

    /* 2. 1px white separator under top search bar */
    mov     eax, [rip + x_gc_white]
    xor     esi, esi
    mov     edx, INPUT_H
    mov     ecx, MENU_W
    push    1
    pop     r8
    call    x11_fill_rect

    /* 3. Prompt */
    mov     r12d, PAD_X
    cmp     qword ptr [rip + opt_prompt], 0
    je      .L_draw_input
    mov     eax, [rip + x_gc_white]
    mov     esi, r12d
    mov     edx, INPUT_Y_OFF
    mov     rcx, [rip + opt_prompt]
    mov     r8d, [rip + opt_prompt_len]
    call    x11_draw_text
    mov     eax, [rip + opt_prompt_len]
    imul    eax, CHAR_W
    add     r12d, eax

.L_draw_input:
    /* 4. Input text */
    mov     r8d, [rip + input_len]
    test    r8d, r8d
    jz      .L_draw_cursor
    mov     eax, [rip + x_gc_white]
    mov     esi, r12d
    mov     edx, INPUT_Y_OFF
    lea     rcx, [rip + input_buf]
    call    x11_draw_text

.L_draw_cursor:
    /* 5. White cursor */
    mov     eax, [rip + cursor_pos]
    imul    eax, CHAR_W
    lea     esi, [r12d + eax]
    mov     eax, [rip + x_gc_white]
    push    4
    pop     rdx
    push    2
    pop     rcx
    mov     r8d, INPUT_H - 8
    call    x11_fill_rect

    /* 6. Right-aligned "cur/total" counter */
    lea     rdi, [rip + counter_buf]
    mov     eax, [rip + matches_cnt]
    test    eax, eax
    jz      1f
    mov     eax, [rip + sel_idx]
    inc     eax
1:  call    format_uint
    mov     byte ptr [rdi], '/'
    inc     rdi
    mov     eax, [rip + matches_cnt]
    call    format_uint
    lea     rcx, [rip + counter_buf]
    mov     r8, rdi
    sub     r8, rcx
    mov     eax, r8d
    imul    eax, CHAR_W
    mov     esi, MENU_W - PAD_X
    sub     esi, eax
    mov     eax, [rip + x_gc_norm]
    mov     edx, INPUT_Y_OFF
    call    x11_draw_text

    /* 7. Vertical match list */
    mov     r13d, [rip + scroll_idx]
    mov     r14, [rip + matches_ptr]
    mov     r15d, [rip + matches_cnt]
    xor     r12d, r12d
.L_vert_loop:
    cmp     r13d, r15d
    jge     .L_draw_done
    cmp     r12d, [rip + opt_lines]
    jge     .L_draw_done

    mov     rdi, [r14 + r13*8]
    call    strlen
    mov     ebx, eax

    mov     edx, r12d
    imul    edx, LINE_H
    add     edx, INPUT_H + 1
    push    rdx

    cmp     r13d, [rip + sel_idx]
    jne     .L_row_norm
    mov     eax, [rip + x_gc_white]
    xor     esi, esi
    mov     ecx, MENU_W
    mov     r8d, LINE_H
    call    x11_fill_rect
    mov     eax, [rip + x_gc_sel_txt]
    jmp     .L_row_text
.L_row_norm:
    mov     eax, [rip + x_gc_norm]
.L_row_text:
    pop     rdx
    add     edx, TEXT_Y_OFF
    mov     esi, PAD_X
    mov     rcx, [r14 + r13*8]
    mov     r8d, ebx
    call    x11_draw_text

    inc     r12d
    inc     r13d
    jmp     .L_vert_loop

.L_draw_done:
    /* 8. Atomic CopyArea(x_pix -> x_win) + single flush */
    push    28
    pop     rdx
    call    x11_out_reserve
    mov     dword ptr [rdi], (7 << 16) | X_COPY_AREA
    mov     eax, [rip + x_pix]
    mov     [rdi + 4], eax
    mov     eax, [rip + x_win]
    mov     [rdi + 8], eax
    mov     eax, [rip + x_gc_bg]
    mov     [rdi + 12], eax
    mov     qword ptr [rdi + 16], 0     /* src_x=0, src_y=0, dst_x=0, dst_y=0 */
    mov     word ptr [rdi + 24], MENU_W
    mov     eax, [rip + x_win_h]
    mov     [rdi + 26], ax
    call    x11_flush
    ret

x11_fill_rect:
    push    rdx
    push    20
    pop     rdx
    call    x11_out_reserve
    pop     rdx
    mov     dword ptr [rdi], (5 << 16) | X_POLY_FILL_RECT
    mov     r9d, [rip + x_pix]
    mov     [rdi + 4], r9d
    mov     [rdi + 8], eax
    mov     [rdi + 12], si
    mov     [rdi + 14], dx
    mov     [rdi + 16], cx
    mov     [rdi + 18], r8w
    ret

x11_draw_text:
    test    r8d, r8d
    jle     .L_dt_ret
    cmp     r8d, 255
    jle     1f
    mov     r8d, 255
1:  lea     r9d, [r8d + 19]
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
 * handle_keypress - Table-driven dispatch (low cyclomatic complexity)
 * ============================================================================ */
handle_keypress:
    movzx   eax, byte ptr [rip + x_rep_buf + 1]
    movzx   ecx, word ptr [rip + x_rep_buf + 28]
    sub     eax, [rip + x_min_keycode]
    jb      .L_hk_ret
    imul    eax, [rip + x_syms_per_kc]
    test    ecx, 1
    jz      1f
    cmp     dword ptr [rip + x_syms_per_kc], 2
    jl      1f
    inc     eax
1:  lea     rsi, [rip + keymap]
    mov     eax, [rsi + rax*4]

    /* Alt (Mod1) held: Alt+q closes menu, ignore other Alt keys */
    test    ecx, 8
    jz      .L_hk_no_alt
    cmp     eax, 'q'
    je      exit_fail
    cmp     eax, 'Q'
    je      exit_fail
    ret
.L_hk_no_alt:

    /* Select dispatch table: ctrl_key_tbl if Ctrl held, else special_key_tbl */
    lea     rsi, [rip + ctrl_key_tbl]
    test    ecx, 4
    jnz     .L_tbl_scan
    lea     rsi, [rip + special_key_tbl]
.L_tbl_scan:
    movzx   edx, word ptr [rsi]
    test    edx, edx
    jz      .L_tbl_miss
    cmp     eax, edx
    je      .L_tbl_hit
    add     rsi, 4
    jmp     .L_tbl_scan
.L_tbl_hit:
    movsx   rdx, word ptr [rsi + 2]
    lea     rax, [rip + key_disp_base]
    add     rax, rdx
    jmp     rax

.L_tbl_miss:
    test    ecx, 4
    jnz     .L_hk_ret
    cmp     eax, 0x20
    jb      .L_hk_ret
    cmp     eax, 0x7e
    ja      .L_hk_ret

    mov     edx, [rip + input_len]
    cmp     edx, INPUT_CAP - 2
    jge     .L_hk_ret
    mov     ecx, [rip + cursor_pos]
    /* Incremental narrowing if appending at end of input! */
    xor     edi, edi
    cmp     ecx, edx
    sete    dil
    push    rdi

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
    pop     rdi                         /* 1 = incremental O(M), 0 = full O(N) */
    call    match_items
    jmp     draw_menu
.L_hk_ret:
    ret

key_disp_base:
.L_hk_bs:
    mov     ecx, [rip + cursor_pos]
    test    ecx, ecx
    jle     .L_hk_ret
    lea     rdi, [rip + input_buf]
    mov     edx, [rip + input_len]
    mov     r8d, ecx
1:  cmp     r8d, edx
    jge     2f
    mov     r9b, [rdi + r8]
    mov     [rdi + r8 - 1], r9b
    inc     r8d
    jmp     1b
2:  dec     dword ptr [rip + input_len]
    dec     dword ptr [rip + cursor_pos]
    mov     edx, [rip + input_len]
    mov     byte ptr [rdi + rdx], 0
    xor     edi, edi
    call    match_items
    jmp     draw_menu

.L_hk_clear:
    mov     dword ptr [rip + input_len], 0
    mov     dword ptr [rip + cursor_pos], 0
    mov     byte ptr [rip + input_buf], 0
    xor     edi, edi
    call    match_items
    jmp     draw_menu

.L_hk_home:
    mov     dword ptr [rip + cursor_pos], 0
    jmp     draw_menu

.L_hk_end:
    mov     eax, [rip + input_len]
    mov     [rip + cursor_pos], eax
    jmp     draw_menu

.L_hk_prev:
    mov     eax, [rip + sel_idx]
    test    eax, eax
    jle     .L_hk_ret
    dec     eax
    mov     [rip + sel_idx], eax
    cmp     eax, [rip + scroll_idx]
    jge     draw_menu
    mov     [rip + scroll_idx], eax
    jmp     draw_menu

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
    jl      draw_menu
    inc     dword ptr [rip + scroll_idx]
    jmp     draw_menu

.L_hk_return:
    cmp     dword ptr [rip + matches_cnt], 0
    je      .L_ret_input
    mov     rax, [rip + matches_ptr]
    mov     ecx, [rip + sel_idx]
    mov     rdi, [rax + rcx*8]
    jmp     .L_ret_have
.L_ret_input:
    cmp     byte ptr [rip + script_mode], 0
    jne     exit_fail
    lea     rdi, [rip + input_buf]
.L_ret_have:
    cmp     byte ptr [rip + script_mode], 0
    jne     exec_selected_script

    push    rdi
    call    strlen
    mov     edx, eax
    pop     rsi
    push    1
    pop     rdi
    push    SYS_WRITE
    pop     rax
    syscall
    mov     byte ptr [rip + counter_buf], '\n'
    lea     rsi, [rip + counter_buf]
    push    1
    pop     rdx
    push    SYS_WRITE
    pop     rax
    syscall
    jmp     exit_ok

exec_selected_script:
    mov     r12, rdi
    lea     rdi, [rip + exec_path]
    lea     rsi, [rip + scripts_dir]
    call    strcpy_end
    mov     byte ptr [rdi], '/'
    inc     rdi
    mov     rsi, r12
    call    strcpy_end

    mov     edi, [rip + x_fd]
    push    SYS_CLOSE
    pop     rax
    syscall

    push    SYS_FORK
    pop     rax
    syscall
    test    rax, rax
    jnz     exit_ok

    push    SYS_SETSID
    pop     rax
    syscall
    lea     rdi, [rip + str_devnull]
    push    O_RDWR
    pop     rsi
    xor     edx, edx
    push    SYS_OPEN
    pop     rax
    syscall
    test    rax, rax
    js      .L_do_exec
    mov     r13d, eax
    xor     esi, esi
1:  mov     edi, r13d
    push    SYS_DUP2
    pop     rax
    syscall
    inc     esi
    cmp     esi, 3
    jl      1b
    cmp     r13d, 2
    jle     .L_do_exec
    mov     edi, r13d
    push    SYS_CLOSE
    pop     rax
    syscall
.L_do_exec:
    lea     rdi, [rip + exec_path]
    lea     rsi, [rip + exec_argv]
    mov     [rsi], rdi
    mov     qword ptr [rsi + 8], 0
    mov     rdx, [rip + envp]
    push    SYS_EXECVE
    pop     rax
    syscall
    push    127
    pop     rdi
    jmp     exit_code

exit_ok:
    xor     edi, edi
    jmp     exit_code
exit_fail:
    push    1
    pop     rdi
exit_code:
    push    SYS_EXIT
    pop     rax
    syscall

/* ============================================================================
 * Core Helpers
 * ============================================================================ */
find_env:
    mov     r12, [rip + envp]
    mov     r10, rsi
    mov     r11, rcx
1:  mov     rdi, [r12]
    test    rdi, rdi
    jz      2f
    mov     rsi, r10
    mov     rcx, r11
    repe    cmpsb
    je      3f
    add     r12, 8
    jmp     1b
2:  xor     eax, eax
    ret
3:  mov     rax, rdi
    ret

x11_out_reserve:
    mov     r11d, [rip + x_out_len]
    lea     r10d, [r11d + edx]
    cmp     r10d, 4096
    jle     1f
    push    rax
    push    rcx
    push    rdx
    push    rsi
    push    r8
    push    r9
    call    x11_flush
    pop     r9
    pop     r8
    pop     rsi
    pop     rdx
    pop     rcx
    pop     rax
    xor     r11d, r11d
    mov     r10d, edx
1:  mov     [rip + x_out_len], r10d
    lea     rdi, [rip + x_out_buf]
    add     rdi, r11
    ret

x11_flush:
    mov     edx, [rip + x_out_len]
    test    edx, edx
    jle     1f
    mov     dword ptr [rip + x_out_len], 0
    mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_out_buf]
    jmp     write_exact
1:  ret

x11_read_reply:
1:  mov     edi, [rip + x_fd]
    lea     rsi, [rip + x_rep_buf]
    push    32
    pop     rdx
    call    read_exact
    test    rax, rax
    js      2f
    movzx   eax, byte ptr [rip + x_rep_buf]
    cmp     eax, 1
    je      3f
    test    eax, eax
    jnz     1b
2:  mov     rax, -1
    ret
3:  xor     eax, eax
    ret

strlen:
    xor     eax, eax
1:  cmp     byte ptr [rdi + rax], 0
    je      2f
    inc     eax
    jmp     1b
2:  ret

strcpy_end:
1:  movzx   eax, byte ptr [rsi]
    mov     [rdi], al
    test    al, al
    jz      2f
    inc     rdi
    inc     rsi
    jmp     1b
2:  ret

strcmp:
1:  movzx   eax, byte ptr [rdi]
    movzx   ecx, byte ptr [rsi]
    cmp     al, cl
    jne     2f
    test    al, al
    jz      3f
    inc     rdi
    inc     rsi
    jmp     1b
2:  sub     eax, ecx
    ret
3:  xor     eax, eax
    ret

parse_int:
    xor     eax, eax
    xor     edx, edx
    cmp     byte ptr [rdi], '-'
    jne     1f
    inc     edx
    inc     rdi
1:  movzx   ecx, byte ptr [rdi]
    sub     ecx, '0'
    cmp     ecx, 9
    ja      2f
    imul    eax, 10
    add     eax, ecx
    inc     rdi
    jmp     1b
2:  test    edx, edx
    jz      3f
    neg     eax
3:  ret

parse_uint:
    xor     eax, eax
1:  movzx   ecx, byte ptr [rdi]
    sub     ecx, '0'
    cmp     ecx, 9
    ja      2f
    imul    eax, 10
    add     eax, ecx
    inc     rdi
    jmp     1b
2:  ret

format_uint:
    push    rbx
    push    rcx
    push    rdx
    push    10
    pop     rcx
    mov     rbx, rdi
    test    eax, eax
    jnz     1f
    mov     byte ptr [rdi], '0'
    inc     rdi
    jmp     3f
1:  xor     edx, edx
    div     ecx
    add     dl, '0'
    mov     [rdi], dl
    inc     rdi
    test    eax, eax
    jnz     1b
    lea     rcx, [rdi - 1]
2:  cmp     rbx, rcx
    jge     3f
    mov     al, [rbx]
    mov     dl, [rcx]
    mov     [rbx], dl
    mov     [rcx], al
    inc     rbx
    dec     rcx
    jmp     2b
3:  pop     rdx
    pop     rcx
    pop     rbx
    ret

read_exact:
    xor     eax, eax                    /* SYS_READ = 0 */
    jmp     io_exact
write_exact:
    push    SYS_WRITE
    pop     rax
io_exact:
    push    rbx
    push    r12
    push    r13
    push    r14
    mov     r14, rax                    /* syscall number */
    mov     ebx, edi
    mov     r12, rsi
    mov     r13d, edx
1:  test    r13d, r13d
    jle     2f
    mov     edi, ebx
    mov     rsi, r12
    mov     edx, r13d
    mov     rax, r14
    syscall
    test    rax, rax
    jle     3f
    add     r12, rax
    sub     r13d, eax
    jmp     1b
2:  xor     eax, eax
    jmp     4f
3:  mov     rax, -1
4:  pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret
