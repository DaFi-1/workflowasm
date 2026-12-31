	.file	"fiftasm.s"
	.text
	.section	.text.tlinelen,"ax",@progbits
	.p2align 4
	.type	tlinelen, @function
tlinelen:
	movslq	4+term(%rip), %rsi
	movq	8+term(%rip), %rdx
	movslq	%edi, %rdi
	leaq	0(,%rsi,8), %rcx
	movq	(%rdx,%rdi,8), %rdx
	subq	%rsi, %rcx
	testb	$1, -9(%rdx,%rcx,2)
	movq	%rsi, %rax
	leaq	(%rcx,%rcx), %rsi
	jne	.L1
	testl	%eax, %eax
	jle	.L1
	addq	%rsi, %rdx
	jmp	.L3
	.p2align 4
.L4:
	subq	$14, %rdx
	subl	$1, %eax
	je	.L1
.L3:
	cmpl	$32, -14(%rdx)
	je	.L4
.L1:
	ret
	.size	tlinelen, .-tlinelen
	.section	.text.tsetdirt,"ax",@progbits
	.p2align 4
	.type	tsetdirt, @function
tsetdirt:
	testl	%edi, %edi
	js	.L28
	movl	term(%rip), %eax
	cmpl	%edi, %eax
	leal	-1(%rax), %edx
	cmovle	%edx, %edi
	testl	%esi, %esi
	js	.L19
	cmpl	%esi, %eax
	jg	.L14
	leal	-1(%rax), %esi
.L32:
	cmpl	%edi, %esi
	jge	.L11
.L29:
	.p2align 4,,4
	ret
.L19:
	xorl	%esi, %esi
.L14:
	cmpl	%edi, %esi
	.p2align 4,,3
	jl	.L29
.L11:
	movq	24+term(%rip), %rdx
	movslq	%edi, %rax
	movl	%esi, %ecx
	subl	%edi, %ecx
	movl	$1, (%rdx,%rax,4)
	addq	$1, %rax
	andl	$1, %ecx
	cmpl	%eax, %esi
	jl	.L30
	testl	%ecx, %ecx
	je	.L16
	movl	$1, (%rdx,%rax,4)
	addq	$1, %rax
	cmpl	%eax, %esi
	jl	.L31
	.p2align 5
	.p2align 4
.L16:
	movl	$1, (%rdx,%rax,4)
	movl	$1, 4(%rdx,%rax,4)
	addq	$2, %rax
	cmpl	%eax, %esi
	jge	.L16
	ret
.L28:
	testl	%esi, %esi
	js	.L17
	movl	term(%rip), %eax
	xorl	%edi, %edi
	cmpl	%esi, %eax
	jg	.L11
	leal	-1(%rax), %esi
	jmp	.L32
.L17:
	xorl	%esi, %esi
	xorl	%edi, %edi
	jmp	.L11
.L30:
	ret
.L31:
	.p2align 4,,8
	ret
	.size	tsetdirt, .-tsetdirt
	.section	.text.tmoveto,"ax",@progbits
	.p2align 4
	.type	tmoveto, @function
tmoveto:
	movzbl	56+term(%rip), %ecx
	testb	$2, %cl
	je	.L34
	andl	$-2, %ecx
	testl	%edi, %edi
	movl	68+term(%rip), %edx
	movl	72+term(%rip), %eax
	movb	%cl, 56+term(%rip)
	js	.L38
.L39:
	movl	4+term(%rip), %ecx
	cmpl	%edi, %ecx
	leal	-1(%rcx), %r8d
	cmovle	%r8d, %edi
.L36:
	cmpl	%esi, %eax
	movl	%edi, 48+term(%rip)
	cmovg	%esi, %eax
	cmpl	%esi, %edx
	cmovle	%eax, %edx
	movl	%edx, 52+term(%rip)
	ret
.L34:
	movl	term(%rip), %eax
	andl	$-2, %ecx
	subl	$1, %eax
	xorl	%edx, %edx
	testl	%edi, %edi
	movb	%cl, 56+term(%rip)
	jns	.L39
.L38:
	xorl	%edi, %edi
	jmp	.L36
	.size	tmoveto, .-tmoveto
	.section	.text.tcursor,"ax",@progbits
	.p2align 4
	.type	tcursor, @function
tcursor:
	movzbl	76+term(%rip), %eax
	shrb	$2, %al
	andl	$1, %eax
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	c.6(%rip), %rax
	testl	%edi, %edi
	leaq	(%rax,%rdx,4), %rax
	je	.L44
	movdqu	(%rax), %xmm0
	movl	20(%rax), %esi
	movdqa	%xmm0, 32+term(%rip)
	movl	16(%rax), %edi
	movdqu	12(%rax), %xmm0
	movdqu	%xmm0, 44+term(%rip)
	jmp	tmoveto
.L44:
	movdqa	32+term(%rip), %xmm0
	movdqu	%xmm0, (%rax)
	movdqu	44+term(%rip), %xmm0
	movdqu	%xmm0, 12(%rax)
	ret
	.size	tcursor, .-tcursor
	.section	.text.toggleprinter,"ax",@progbits
	.p2align 4
	.globl	toggleprinter
	.type	toggleprinter, @function
toggleprinter:
	xorl	$32, 76+term(%rip)
	ret
	.size	toggleprinter, .-toggleprinter
	.section	.text.tputtab,"ax",@progbits
	.p2align 4
	.type	tputtab, @function
tputtab:
	movl	4+term(%rip), %ecx
	testl	%edi, %edi
	movl	48+term(%rip), %eax
	leal	-1(%rcx), %r8d
	jle	.L69
	cmpl	%ecx, %eax
	movq	96+term(%rip), %rsi
	jnb	.L67
	.p2align 4
.L51:
	subl	$1, %edi
	jb	.L67
	addl	$1, %eax
	cmpl	%ecx, %eax
	jnb	.L67
	movl	%eax, %edx
	leaq	(%rsi,%rdx,4), %rdx
	jmp	.L53
	.p2align 5
.L54:
	addl	$1, %eax
	addq	$4, %rdx
	cmpl	%ecx, %eax
	jnb	.L67
.L53:
	movl	(%rdx), %r9d
	testl	%r9d, %r9d
	je	.L54
	cmpl	%ecx, %eax
	jb	.L51
	.p2align 4
.L67:
	cmpl	%r8d, %eax
	movl	%r8d, %ecx
	cmovbe	%eax, %ecx
.L48:
	movl	%ecx, 48+term(%rip)
	ret
.L69:
	testl	%eax, %eax
	je	.L61
	movq	96+term(%rip), %rsi
	.p2align 4
.L49:
	addl	$1, %edi
	cmpl	$1, %edi
	je	.L67
	subl	$1, %eax
	je	.L61
	movl	%eax, %edx
	leaq	(%rsi,%rdx,4), %rdx
	.p2align 4
	.p2align 4
.L56:
	movl	(%rdx), %ecx
	testl	%ecx, %ecx
	jne	.L49
	subq	$4, %rdx
	subl	$1, %eax
	jne	.L56
	movl	%ecx, 48+term(%rip)
	ret
.L61:
	xorl	%ecx, %ecx
	jmp	.L48
	.size	tputtab, .-tputtab
	.section	.text.numlock,"ax",@progbits
	.p2align 4
	.type	numlock, @function
numlock:
	xorl	$131072, 24+win(%rip)
	ret
	.size	numlock, .-numlock
	.section	.text.xicdestroy,"ax",@progbits
	.p2align 4
	.type	xicdestroy, @function
xicdestroy:
	ret
	.size	xicdestroy, .-xicdestroy
	.section	.text.unmap,"ax",@progbits
	.p2align 4
	.type	unmap, @function
unmap:
	andl	$-2, 24+win(%rip)
	ret
	.size	unmap, .-unmap
	.section	.text.destroynotify,"ax",@progbits
	.p2align 4
	.globl	destroynotify
	.type	destroynotify, @function
destroynotify:
	pushq	%rax
	movl	pid(%rip), %edi
	testl	%edi, %edi
	jle	1f
	movl	$1, %esi
	call	*kill@GOTPCREL(%rip)
1:
	xorl	%edi, %edi
	call	*exit@GOTPCREL(%rip)
	.size	destroynotify, .-destroynotify
	.section	.text.selsnap,"ax",@progbits
	.p2align 4
	.type	selsnap, @function
selsnap:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movq	%rsi, %r12
	pushq	%rbp
	movq	%rdi, %rbp
	pushq	%rbx
	movl	%edx, %ebx
	leaq	-56(%rsp), %rsp
	movl	8+sel(%rip), %eax
	cmpl	$1, %eax
	je	.L74
	cmpl	$2, %eax
	je	.L75
.L73:
	leaq	56(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L75:
	cmpl	$-1, %edx
	je	.L123
	movl	4+term(%rip), %eax
	subl	$1, %eax
	movl	%eax, (%rdi)
	movl	term(%rip), %eax
	movslq	(%rsi), %rdx
	subl	$1, %eax
	cmpl	%edx, %eax
	movq	8+term(%rip), %rsi
	leaq	term(%rip), %rdi
	jg	.L92
	jmp	.L73
	.p2align 6
.L124:
	leal	1(%rdx), %eax
	movl	%eax, (%r12)
	movl	(%rdi), %eax
	addq	$1, %rdx
	subl	$1, %eax
	cmpl	%edx, %eax
	jle	.L73
.L92:
	movslq	4+term(%rip), %rcx
	leaq	0(,%rcx,8), %rax
	subq	%rcx, %rax
	movq	(%rsi,%rdx,8), %rcx
	leaq	(%rcx,%rax,2), %rax
	testb	$1, -9(%rax)
	jne	.L124
	jmp	.L73
.L74:
	movslq	(%rdi), %rdx
	movslq	(%rsi), %r10
	movq	8+term(%rip), %r15
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	movq	%rdx, %r8
	movq	(%r15,%r10,8), %rdx
	movq	worddelimiters(%rip), %rdi
	leaq	(%rdx,%rax,2), %rax
	movl	(%rax), %esi
	movq	%r10, %r14
	testl	%esi, %esi
	movq	%rax, (%rsp)
	movq	%rdi, 40(%rsp)
	movl	$0, 32(%rsp)
	je	.L87
	movq	%r10, 16(%rsp)
	movl	%r8d, 8(%rsp)
	call	*wcschr@GOTPCREL(%rip)
	testq	%rax, %rax
	setne	%al
	movzbl	%al, %eax
	movq	16(%rsp), %r10
	movslq	8(%rsp), %r8
	movl	%eax, 32(%rsp)
	jmp	.L87
.L125:
	movq	40(%rsp), %rdi
	movq	%r10, 24(%rsp)
	movl	%r8d, 16(%rsp)
	movq	%r11, 8(%rsp)
	movl	%esi, 36(%rsp)
	call	*wcschr@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	8(%rsp), %r11
	movl	16(%rsp), %r8d
	movq	24(%rsp), %r10
	je	.L83
	testw	%r8w, %r8w
	jne	.L94
	cmpl	$1, 32(%rsp)
	movl	36(%rsp), %esi
	jne	.L73
	movq	(%rsp), %rax
	cmpl	(%rax), %esi
	jne	.L73
.L84:
	movl	%r13d, 0(%rbp)
	movl	%r14d, (%r12)
	movslq	0(%rbp), %r8
	movq	%r11, (%rsp)
.L87:
	movl	%ebx, %r13d
	addl	%r8d, %r13d
	movl	4+term(%rip), %esi
	js	.L78
	cmpl	%esi, %r13d
	jl	.L79
.L78:
	leal	0(%r13,%rsi), %eax
	movl	%eax, %edx
	sarl	$31, %edx
	idivl	%esi
	movl	%r14d, %ecx
	addl	%ebx, %ecx
	movl	%edx, %r13d
	js	.L73
	cmpl	%ecx, term(%rip)
	jle	.L73
	cmpl	$1, %ebx
	je	.L82
	movslq	%edx, %r8
	movslq	%ecx, %r10
.L82:
	movq	(%r15,%r10,8), %r11
	leaq	0(,%r8,8), %rax
	subq	%r8, %rax
	leaq	(%r11,%rax,2), %rax
	testb	$1, 5(%rax)
	je	.L73
	movl	%ecx, %r14d
.L79:
	movl	%r14d, %edi
	call	tlinelen
	cmpl	%r13d, %eax
	jle	.L73
	movslq	%r13d, %rsi
	leaq	0(,%rsi,8), %rax
	movslq	%r14d, %r10
	subq	%rsi, %rax
	movq	(%r15,%r10,8), %rsi
	leaq	(%rsi,%rax,2), %r11
	movl	(%r11), %esi
	movzwl	4(%r11), %r8d
	andw	$1024, %r8w
	testl	%esi, %esi
	jne	.L125
.L83:
	testw	%r8w, %r8w
	jne	.L95
	movl	32(%rsp), %r9d
	testl	%r9d, %r9d
	jne	.L73
.L95:
	movl	$0, 32(%rsp)
	jmp	.L84
.L94:
	movl	$1, 32(%rsp)
	jmp	.L84
.L123:
	movl	$0, (%rdi)
	movl	(%rsi), %eax
	testl	%eax, %eax
	jle	.L73
	leal	-1(%rax), %ecx
	movslq	%eax, %rsi
	movslq	%ecx, %rdx
	subq	$2, %rsi
	movl	%ecx, %ecx
	movq	8+term(%rip), %rdi
	subq	%rcx, %rsi
	jmp	.L91
	.p2align 6
.L126:
	movl	%edx, (%r12)
	subq	$1, %rdx
	cmpq	%rsi, %rdx
	je	.L73
.L91:
	movslq	4+term(%rip), %rcx
	movq	(%rdi,%rdx,8), %r8
	leaq	0(,%rcx,8), %rax
	subq	%rcx, %rax
	leaq	(%r8,%rax,2), %rax
	testb	$1, -9(%rax)
	jne	.L126
	jmp	.L73
	.size	selsnap, .-selsnap
	.section	.text.selnormalize,"ax",@progbits
	.p2align 4
	.type	selnormalize, @function
selnormalize:
	pushq	%rbx
	movl	4+sel(%rip), %ebx
	movd	32+sel(%rip), %xmm0
	cmpl	$1, %ebx
	movd	40+sel(%rip), %xmm2
	movd	36+sel(%rip), %xmm1
	movd	28+sel(%rip), %xmm3
	je	.L137
	movdqa	%xmm1, %xmm5
	movdqa	%xmm0, %xmm6
	pminsd	%xmm3, %xmm5
	pmaxsd	%xmm3, %xmm1
	pminsd	%xmm2, %xmm6
	pmaxsd	%xmm2, %xmm0
	leaq	16+sel(%rip), %rsi
	leaq	-4(%rsi), %rdi
	movl	$-1, %edx
	movd	%xmm5, 12+sel(%rip)
	movd	%xmm1, 20+sel(%rip)
	movd	%xmm6, 16+sel(%rip)
	movd	%xmm0, 24+sel(%rip)
	call	selsnap
	leaq	24+sel(%rip), %rsi
	movl	$1, %edx
	leaq	-4(%rsi), %rdi
	call	selsnap
	cmpl	$2, %ebx
	je	.L127
.L131:
	movl	16+sel(%rip), %edi
	call	tlinelen
	cmpl	%eax, 12+sel(%rip)
	jle	.L133
	movl	%eax, 12+sel(%rip)
.L133:
	movl	24+sel(%rip), %edi
	call	tlinelen
	cmpl	20+sel(%rip), %eax
	jg	.L127
	movl	4+term(%rip), %eax
	subl	$1, %eax
	movl	%eax, 20+sel(%rip)
.L127:
	popq	%rbx
	ret
.L137:
	movd	%xmm0, %edx
	movd	%xmm2, %eax
	cmpl	%eax, %edx
	je	.L129
	jge	.L138
.L130:
	movdqa	%xmm0, %xmm7
	pminsd	%xmm2, %xmm7
	pmaxsd	%xmm2, %xmm0
	movd	%xmm3, 12+sel(%rip)
	movd	%xmm1, 20+sel(%rip)
	movd	%xmm7, 16+sel(%rip)
.L136:
	leaq	16+sel(%rip), %rsi
	leaq	-4(%rsi), %rdi
	movl	$-1, %edx
	movd	%xmm0, 24+sel(%rip)
	call	selsnap
	leaq	24+sel(%rip), %rsi
	movl	$1, %edx
	leaq	-4(%rsi), %rdi
	call	selsnap
	jmp	.L131
.L138:
	movdqa	%xmm1, %xmm4
	movdqa	%xmm3, %xmm1
	movdqa	%xmm4, %xmm3
	jmp	.L130
.L129:
	movdqa	%xmm1, %xmm7
	pminsd	%xmm3, %xmm7
	pmaxsd	%xmm3, %xmm1
	movd	%xmm0, 16+sel(%rip)
	movd	%xmm7, 12+sel(%rip)
	movd	%xmm1, 20+sel(%rip)
	jmp	.L136
	.size	selnormalize, .-selnormalize
	.section	.rodata.csidump.str1.1,"aMS",@progbits,1
.LC0:
	.string	"ESC["
.LC1:
	.string	"(\\n)"
.LC2:
	.string	"(\\r)"
.LC3:
	.string	"(\\e)"
.LC4:
	.string	"(%02x)"
	.section	.text.csidump,"ax",@progbits
	.p2align 4
	.type	csidump, @function
csidump:
	pushq	%r15
	movl	$4, %edx
	pushq	%r14
	movl	$1, %esi
	pushq	%r13
	leaq	.LC0(%rip), %rdi
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-8(%rsp), %rsp
	movq	stderr(%rip), %rcx
	call	*fwrite@GOTPCREL(%rip)
	cmpq	$0, 512+csiescseq(%rip)
	je	.L147
	leaq	csiescseq(%rip), %rbp
	call	*__ctype_b_loc@GOTPCREL(%rip)
	movq	%rax, %r15
	movq	%rbp, %rbx
	leaq	.LC4(%rip), %r12
	leaq	.LC3(%rip), %r13
	leaq	.LC1(%rip), %r14
	jmp	.L146
.L141:
	cmpl	$10, %edx
	je	.L150
	cmpl	$13, %edx
	je	.L151
	cmpl	$27, %edx
	.p2align 4,,2
	je	.L152
	movq	%r12, %rsi
	movq	%rcx, %rdi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
.L142:
	addq	$1, %rbx
	movq	%rbx, %rax
	subq	%rbp, %rax
	cmpq	512+csiescseq(%rip), %rax
	jnb	.L147
.L146:
	movzbl	(%rbx), %edx
	movq	(%r15), %rax
	movq	stderr(%rip), %rcx
	testb	$64, 1(%rax,%rdx,2)
	movq	%rdx, %rdi
	je	.L141
	movq	%rcx, %rsi
	call	*putc@GOTPCREL(%rip)
	jmp	.L142
.L152:
	movl	$4, %edx
	movl	$1, %esi
	movq	%r13, %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L142
.L150:
	movl	$4, %edx
	movl	$1, %esi
	movq	%r14, %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L142
.L147:
	movq	stderr(%rip), %rsi
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	movl	$10, %edi
	popq	%r15
	jmp	*putc@GOTPCREL(%rip)
.L151:
	movl	$4, %edx
	movl	$1, %esi
	leaq	.LC2(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L142
	.size	csidump, .-csidump
	.section	.text.xloadcolor,"ax",@progbits
	.p2align 4
	.type	xloadcolor, @function
xloadcolor:
	leaq	-24(%rsp), %rsp
	movabsq	$-281474976710656, %rax
	testq	%rsi, %rsi
	movq	%fs:40, %r8
	movq	%r8, 8(%rsp)
	movq	%rdx, %r8
	movq	%rsi, %rcx
	movq	%rax, (%rsp)
	je	.L171
.L154:
	movq	8+xw(%rip), %rdx
	movq	120+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	call	*XftColorAllocName@GOTPCREL(%rip)
.L153:
	movq	8(%rsp), %rdx
	subq	%fs:40, %rdx
	jne	.L172
	leaq	24(%rsp), %rsp
	ret
.L171:
	leal	-16(%rdi), %eax
	cmpl	$239, %eax
	jbe	.L173
	movslq	%edi, %rdi
	leaq	colorname(%rip), %rax
	movq	(%rax,%rdi,8), %rcx
	jmp	.L154
.L173:
	cmpl	$231, %edi
	jg	.L156
	movl	%eax, %edx
	imulq	$954437177, %rdx, %rcx
	xorl	%esi, %esi
	shrq	$35, %rcx
	testl	%ecx, %ecx
	je	.L157
	imulw	$10280, %cx, %cx
	leal	14135(%rcx), %esi
.L157:
	movl	$2863311531, %edi
	movw	%si, (%rsp)
	movq	%rdx, %rsi
	imulq	%rdi, %rsi
	xorl	%r9d, %r9d
	shrq	$34, %rsi
	movl	%esi, %ecx
	imulq	%rdi, %rcx
	shrq	$34, %rcx
	leal	(%rcx,%rcx,2), %edi
	addl	%edi, %edi
	subl	%edi, %esi
	je	.L158
	imulw	$10280, %si, %cx
	leal	14135(%rcx), %r9d
.L158:
	movl	$2863311531, %ecx
	imulq	%rcx, %rdx
	movw	%r9w, 2(%rsp)
	xorl	%esi, %esi
	shrq	$34, %rdx
	leal	(%rdx,%rdx,2), %ecx
	addl	%ecx, %ecx
	subl	%ecx, %eax
	jne	.L174
.L159:
	movw	%si, 4(%rsp)
.L160:
	movq	8+xw(%rip), %rdx
	movq	120+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	movq	%rsp, %rcx
	call	*XftColorAllocValue@GOTPCREL(%rip)
	jmp	.L153
.L156:
	subl	$232, %edi
	imulw	$2570, %di, %di
	addw	$2056, %di
	movd	%edi, %xmm1
	pshuflw	$0, %xmm1, %xmm0
	movw	%di, 4(%rsp)
	movd	%xmm0, (%rsp)
	jmp	.L160
.L174:
	imulw	$10280, %ax, %dx
	leal	14135(%rdx), %esi
	jmp	.L159
.L172:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xloadcolor, .-xloadcolor
	.section	.text.xclear,"ax",@progbits
	.p2align 4
	.type	xclear, @function
xclear:
	subl	%edi, %edx
	subl	%esi, %ecx
	testb	$32, 24+win(%rip)
	movl	%edi, %eax
	movl	%ecx, %r9d
	movq	dc(%rip), %rdi
	movl	%edx, %r8d
	je	.L176
	movl	defaultfg(%rip), %edx
	salq	$4, %rdx
.L177:
	addq	%rdx, %rdi
	movl	%esi, %ecx
	movq	%rdi, %rsi
	movq	112+xw(%rip), %rdi
	movl	%eax, %edx
	jmp	*XftDrawRect@GOTPCREL(%rip)
.L176:
	movl	defaultbg(%rip), %edx
	salq	$4, %rdx
	jmp	.L177
	.size	xclear, .-xclear
	.section	.rodata.xloadfont.str1.1,"aMS",@progbits,1
.LC5:
	.string	"slant"
.LC6:
	.string	"font slant does not match\n"
.LC7:
	.string	"weight"
.LC8:
	.string	"font weight does not match\n"
	.section	.text.xloadfont,"ax",@progbits
	.p2align 4
	.type	xloadfont, @function
xloadfont:
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rdi, %rbx
	leaq	-32(%rsp), %rsp
	movq	%rsi, %rdi
	movq	%fs:40, %r12
	movq	%r12, 24(%rsp)
	movq	%rsi, %r12
	call	*FcPatternDuplicate@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L179
	xorl	%edx, %edx
	xorl	%edi, %edi
	movq	%rax, %rsi
	movq	%rax, %rbp
	call	*FcConfigSubstitute@GOTPCREL(%rip)
	movl	240+xw(%rip), %esi
	movq	xw(%rip), %rdi
	movq	%rbp, %rdx
	call	*XftDefaultSubstitute@GOTPCREL(%rip)
	xorl	%edi, %edi
	movq	%rsp, %rdx
	movq	%rbp, %rsi
	call	*FcFontMatch@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, %r13
	je	.L196
	movq	xw(%rip), %rdi
	movq	%rax, %rsi
	call	*XftFontOpenPattern@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, 32(%rbx)
	je	.L197
	leaq	4(%rsp), %r13
	leaq	.LC5(%rip), %r14
	xorl	%edx, %edx
	movq	%r13, %rcx
	movq	%r14, %rsi
	movq	%r12, %rdi
	call	*FcPatternGetInteger@GOTPCREL(%rip)
	testl	%eax, %eax
	je	.L198
.L184:
	movq	%r13, %rcx
	leaq	.LC7(%rip), %r13
	xorl	%edx, %edx
	movq	%r13, %rsi
	movq	%r12, %rdi
	call	*FcPatternGetInteger@GOTPCREL(%rip)
	testl	%eax, %eax
	je	.L199
.L188:
	leaq	ascii_printable(%rip), %r12
	movq	%r12, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	32(%rbx), %rsi
	movq	xw(%rip), %rdi
	movl	%eax, %ecx
	leaq	12(%rsp), %r8
	movq	%r12, %rdx
	call	*XftTextExtentsUtf8@GOTPCREL(%rip)
	movq	32(%rbx), %rdx
	movq	$0, 40(%rbx)
	movl	4(%rdx), %ecx
	movl	(%rdx), %eax
	movl	12(%rdx), %edx
	movl	%eax, 8(%rbx)
	addl	%ecx, %eax
	movl	%ecx, 12(%rbx)
	movw	%dx, 26(%rbx)
	movq	%rbp, 48(%rbx)
	movw	$0, 24(%rbx)
	movl	%eax, (%rbx)
	movq	%r12, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rcx
	movswq	20(%rsp), %rax
	xorl	%edx, %edx
	addq	%rcx, %rax
	subq	$1, %rax
	divq	%rcx
	movl	%eax, 4(%rbx)
	xorl	%eax, %eax
.L178:
	movq	24(%rsp), %rdx
	subq	%fs:40, %rdx
	jne	.L200
	leaq	32(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
.L196:
	movq	%rbp, %rdi
	call	*FcPatternDestroy@GOTPCREL(%rip)
.L179:
	movl	$1, %eax
	jmp	.L178
.L197:
	movq	%rbp, %rdi
	call	*FcPatternDestroy@GOTPCREL(%rip)
	movq	%r13, %rdi
	call	*FcPatternDestroy@GOTPCREL(%rip)
	movl	$1, %eax
	jmp	.L178
.L199:
	movq	32(%rbx), %rax
	xorl	%edx, %edx
	movq	24(%rax), %rdi
	leaq	8(%rsp), %rcx
	movq	%r13, %rsi
	call	*FcPatternGetInteger@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L189
	movl	4(%rsp), %eax
	cmpl	%eax, 8(%rsp)
	je	.L188
.L189:
	movq	stderr(%rip), %rcx
	movl	$1, 20(%rbx)
	movl	$27, %edx
	movl	$1, %esi
	leaq	.LC8(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L188
.L198:
	movq	32(%rbx), %rax
	xorl	%edx, %edx
	movq	24(%rax), %rdi
	leaq	8(%rsp), %rcx
	movq	%r14, %rsi
	call	*FcPatternGetInteger@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L185
	movl	4(%rsp), %eax
	cmpl	%eax, 8(%rsp)
	jge	.L184
.L185:
	movq	stderr(%rip), %rcx
	movl	$1, 16(%rbx)
	movl	$26, %edx
	movl	$1, %esi
	leaq	.LC6(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L184
.L200:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xloadfont, .-xloadfont
	.section	.text.ensure_font,"ax",@progbits
	.p2align 4
	.type	ensure_font, @function
ensure_font:
	cmpq	$0, 32(%rdi)
	je	.L219
	ret
.L219:
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movq	%rdi, %rbx
	movq	fontpattern_base(%rip), %rdi
	testq	%rdi, %rdi
	je	.L201
	movl	%esi, %r12d
	movl	%edx, %ebp
	call	*FcPatternDuplicate@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, %r13
	je	.L201
	leaq	.LC5(%rip), %r14
	movq	%r14, %rsi
	movq	%rax, %rdi
	call	*FcPatternDel@GOTPCREL(%rip)
	movl	%r12d, %edx
	movq	%r14, %rsi
	movq	%r13, %rdi
	leaq	.LC7(%rip), %r12
	call	*FcPatternAddInteger@GOTPCREL(%rip)
	movq	%r12, %rsi
	movq	%r13, %rdi
	call	*FcPatternDel@GOTPCREL(%rip)
	movl	%ebp, %edx
	movq	%r12, %rsi
	movq	%r13, %rdi
	call	*FcPatternAddInteger@GOTPCREL(%rip)
	movq	%r13, %rsi
	movq	%rbx, %rdi
	call	xloadfont
	testl	%eax, %eax
	je	.L205
	movdqa	16+dc(%rip), %xmm0
	movdqu	%xmm0, (%rbx)
	movdqa	32+dc(%rip), %xmm0
	movdqu	%xmm0, 16(%rbx)
	movdqa	48+dc(%rip), %xmm0
	movdqu	%xmm0, 32(%rbx)
	movq	64+dc(%rip), %rax
	movq	%rax, 48(%rbx)
.L205:
	movq	%r13, %rdi
	call	*FcPatternDestroy@GOTPCREL(%rip)
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	xorl	%edi, %edi
	jmp	*malloc_trim@GOTPCREL(%rip)
.L201:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.size	ensure_font, .-ensure_font
	.section	.text.xdrawglyphfontspecs,"ax",@progbits
	.p2align 4
	.type	xdrawglyphfontspecs, @function
xdrawglyphfontspecs:
	pushq	%r15
	movl	%edx, %r10d
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-152(%rsp), %rsp
	movzwl	212(%rsp), %r15d
	movl	%ecx, 16(%rsp)
	movq	%rdi, 8(%rsp)
	movl	%esi, 20(%rsp)
	movq	%fs:40, %rax
	movq	%rax, 136(%rsp)
	xorl	%eax, %eax
	movl	20+win(%rip), %r13d
	testw	$512, %r15w
	leal	(%rsi,%rsi), %eax
	cmove	%esi, %eax
	movl	%r13d, %r14d
	imull	16+win(%rip), %ecx
	imull	%edx, %r14d
	imull	%eax, %r13d
	movl	%ecx, %r12d
	movl	%r15d, %eax
	addl	$2, %r14d
	addl	$2, %r12d
	andl	$1, %eax
	testb	$4, %r15b
	movl	218(%rsp), %ebx
	je	.L222
	testw	%ax, %ax
	je	.L223
	cmpq	$0, 200+dc(%rip)
	jne	.L256
.L225:
	movl	214(%rsp), %r9d
	movl	%r9d, %ebp
	salq	$4, %rbp
	testl	$16777216, %r9d
	je	.L224
	cmpb	$0, fast_truecolor(%rip)
	je	.Ltc_fg_slow
	leaq	tc_fg_color(%rip), %rbp
	movl	%r9d, %eax
	andl	$0x00ffffff, %eax
	movq	%rax, (%rbp)
	movl	%r9d, %eax
	shrl	$16, %eax
	movzbl	%al, %eax
	imull	$0x0101, %eax, %eax
	movw	%ax, 8(%rbp)
	movl	%r9d, %eax
	shrl	$8, %eax
	movzbl	%al, %eax
	imull	$0x0101, %eax, %eax
	movw	%ax, 10(%rbp)
	movzbl	%r9b, %eax
	imull	$0x0101, %eax, %eax
	movw	%ax, 12(%rbp)
	movw	$-1, 14(%rbp)
	jmp	.Ltc_fg_done
.Ltc_fg_slow:
	cmpl	tc_fg_key(%rip), %r9d
	je	.Ltc_fg_hit
	movl	%r9d, %eax
	shrl	$8, %eax
	xorb	%al, %al
	movw	%ax, 40(%rsp)
	movl	%r9d, %eax
	xorb	%al, %al
	movw	%ax, 42(%rsp)
	movq	8+xw(%rip), %rdx
	movl	%r9d, %eax
	movq	120+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	leaq	tc_fg_color(%rip), %rbp
	sall	$8, %eax
	leaq	40(%rsp), %rcx
	movq	%rbp, %r8
	movl	%r10d, 28(%rsp)
	movl	%r9d, 24(%rsp)
	movw	$-1, 46(%rsp)
	movw	%ax, 44(%rsp)
	call	*XftColorAllocValue@GOTPCREL(%rip)
	movl	24(%rsp), %r9d
	movl	28(%rsp), %r10d
	movl	%r9d, tc_fg_key(%rip)
	jmp	.Ltc_fg_done
.Ltc_fg_hit:
	leaq	tc_fg_color(%rip), %rbp
.Ltc_fg_done:
	testl	$16777216, %ebx
	jne	.L280
.L228:
	salq	$4, %rbx
	addq	dc(%rip), %rbx
.L229:
	movl	24+win(%rip), %eax
	movl	%r15d, %r11d
	andl	$3, %r11d
	andl	$32, %eax
	cmpw	$1, %r11w
	je	.L281
	testl	%eax, %eax
	je	.L234
.L279:
	movq	dc(%rip), %rdx
.L232:
	movl	defaultfg(%rip), %eax
	salq	$4, %rax
	addq	%rdx, %rax
	cmpq	%rax, %rbp
	je	.L282
	movzwl	14(%rbp), %eax
	movzwl	12(%rbp), %esi
	notl	%esi
	movzwl	10(%rbp), %ecx
	movzwl	%si, %esi
	salq	$16, %rax
	orq	%rsi, %rax
	notl	%ecx
	movzwl	8(%rbp), %edx
	movzwl	%cx, %ecx
	salq	$16, %rax
	orq	%rcx, %rax
	notl	%edx
	movzwl	%dx, %edx
	salq	$16, %rax
	orq	%rdx, %rax
	movq	120+xw(%rip), %rsi
	movq	8+xw(%rip), %rdx
	movq	xw(%rip), %rdi
	leaq	64(%rsp), %rbp
	leaq	40(%rsp), %rcx
	movq	%rbp, %r8
	movl	%r10d, 28(%rsp)
	movl	%r11d, 24(%rsp)
	movq	%rax, 40(%rsp)
	call	*XftColorAllocValue@GOTPCREL(%rip)
	movl	defaultbg(%rip), %eax
	movq	dc(%rip), %rdx
	salq	$4, %rax
	movl	28(%rsp), %r10d
	movl	24(%rsp), %r11d
	addq	%rdx, %rax
.L236:
	cmpq	%rax, %rbx
	je	.L283
	movzwl	14(%rbx), %eax
	movzwl	12(%rbx), %esi
	notl	%esi
	movzwl	10(%rbx), %ecx
	movzwl	%si, %esi
	salq	$16, %rax
	orq	%rsi, %rax
	notl	%ecx
	movzwl	8(%rbx), %edx
	movzwl	%cx, %ecx
	salq	$16, %rax
	orq	%rcx, %rax
	notl	%edx
	movzwl	%dx, %edx
	salq	$16, %rax
	orq	%rdx, %rax
	movq	120+xw(%rip), %rsi
	movq	8+xw(%rip), %rdx
	movq	xw(%rip), %rdi
	leaq	80(%rsp), %rbx
	leaq	48(%rsp), %rcx
	movq	%rbx, %r8
	movl	%r10d, 28(%rsp)
	movl	%r11d, 24(%rsp)
	movq	%rax, 48(%rsp)
	call	*XftColorAllocValue@GOTPCREL(%rip)
	movl	28(%rsp), %r10d
	movl	24(%rsp), %r11d
.L234:
	cmpw	$2, %r11w
	je	.L284
.L233:
	testb	$32, %r15b
	jne	.L238
	movq	%rbx, %rax
	movq	%rbp, %rbx
	movq	%rax, %rbp
.L238:
	testb	$16, %r15b
	je	.L239
	testb	$8, 25+win(%rip)
	cmovne	%rbp, %rbx
.L239:
	testb	$64, %r15b
	cmovne	%rbp, %rbx
	cmpb	$0, row_clip_active(%rip)
	jne	.L249_load_r9
	testl	%r10d, %r10d
	jne	.L241
	movl	16+win(%rip), %ecx
	movl	4+win(%rip), %eax
	addl	%r12d, %ecx
	addl	$2, %eax
	cmpl	%eax, %ecx
	jl	.L242
	addl	12+win(%rip), %ecx
.L242:
	movl	16(%rsp), %edi
	xorl	%esi, %esi
	testl	%edi, %edi
	movl	$2, %edx
	cmovne	%r12d, %esi
	xorl	%edi, %edi
	call	xclear
.L241:
	movl	win(%rip), %eax
	leal	(%r14,%r13), %r8d
	addl	$2, %eax
	cmpl	%eax, %r8d
	jl	.L244
	movl	16+win(%rip), %ecx
	movl	4+win(%rip), %eax
	addl	%r12d, %ecx
	addl	$2, %eax
	movl	12+win(%rip), %edx
	cmpl	%eax, %ecx
	movl	16(%rsp), %esi
	cmovge	%edx, %ecx
	testl	%esi, %esi
	movl	8+win(%rip), %edx
	jne	.L246
	movl	%r8d, %edi
	xorl	%esi, %esi
	movl	%r8d, 16(%rsp)
	call	xclear
	movl	16(%rsp), %r8d
.L247:
	movl	%r8d, %edx
	movl	$2, %ecx
	xorl	%esi, %esi
	movl	%r14d, %edi
	movl	%r8d, 16(%rsp)
	call	xclear
	movl	16(%rsp), %r8d
.L248:
	movl	16+win(%rip), %r9d
	movl	4+win(%rip), %eax
	leal	(%r9,%r12), %esi
	addl	$2, %eax
	cmpl	%eax, %esi
	jge	.L285
.L249_load_r9:
	movl	16+win(%rip), %r9d
.L249:
	movq	112+xw(%rip), %rdi
	movl	%r13d, %r8d
	movl	%r12d, %ecx
	movl	%r14d, %edx
	movq	%rbp, %rsi
	call	*XftDrawRect@GOTPCREL(%rip)
	movl	20(%rsp), %eax
	testl	%eax, %eax
	jle	.L251_done
	movl	208(%rsp), %edi
	cmpl	$0x2500, %edi
	jl	.Lcheck_space_run
	cmpl	$0x257f, %edi
	jg	.Lcheck_space_run

	# Fast boxdraw path (no clip needed: draws strictly inside cell bounds)
	subl	$0x2500, %edi
	leaq	boxdraw_table(%rip), %rax
	movzbl	(%rax,%rdi), %eax
	testb	%al, %al
	je	.Lneed_xft_clip
	movl	%eax, %edx
	andl	$0x0f, %edx
	cmpl	$0x0c, %edx
	jne	.Lbd_multi_loop

	# Single-rect horizontal line fast path for entire run (width = %r13d)
	movl	$1, %r9d
	testb	$0x80, %al
	je	.Lbd_h_th_ok
	cmpl	$10, 20+win(%rip)
	jl	.Lbd_h_th_ok
	movl	$2, %r9d
.Lbd_h_th_ok:
	movl	16+win(%rip), %ecx
	shrl	$1, %ecx
	addl	%r12d, %ecx
	movl	%r9d, %eax
	shrl	$1, %eax
	subl	%eax, %ecx
	movl	%r13d, %r8d
	movl	%r14d, %edx
	movq	%rbx, %rsi
	movq	112+xw(%rip), %rdi
	call	*XftDrawRect@GOTPCREL(%rip)
	jmp	.Lskip_xftdraw

.Lbd_multi_loop:
	# Boxdraw loop for len characters (each of width win.cw)
	movl	$0, 28(%rsp)         # k = 0
.Lbd_loop:
	movl	28(%rsp), %eax
	cmpl	20(%rsp), %eax       # k >= len?
	jge	.Lskip_xftdraw
	imull	20+win(%rip), %eax   # k * cw
	addl	%r14d, %eax          # winx_curr = winx + k*cw (r14d is winx)
	movl	%eax, %esi           # arg2: winx_curr
	movl	208(%rsp), %edi      # arg1: rune
	movl	%r12d, %edx          # arg3: winy (r12d is winy)
	movl	20+win(%rip), %ecx   # arg4: cw
	movl	16+win(%rip), %r8d   # arg5: ch
	movq	%rbx, %r9            # arg6: fg
	call	drawbox
	testl	%eax, %eax
	je	.Lneed_xft_clip      # not handled, fallback to normal Xft
	incl	28(%rsp)
	jmp	.Lbd_loop

.Lcheck_space_run:
	# Skip clip + XftDrawGlyphFontSpec if entire run is spaces and no underline/struck
	cmpl	$32, %edi
	jne	.Lneed_xft_clip
	testl	$136, %r15d
	jne	.Lneed_xft_clip
	movq	8(%rsp), %rsi
	movl	20(%rsp), %ecx
	movq	(%rsi), %rdx         # specs[0].font
	movl	8(%rsi), %eax        # specs[0].glyph
	addq	$16, %rsi
	subl	$1, %ecx
	jle	.L251_done
.Lspace_scan:
	cmpl	8(%rsi), %eax
	jne	.Lneed_xft_clip
	cmpq	(%rsi), %rdx
	jne	.Lneed_xft_clip
	addq	$16, %rsi
	subl	$1, %ecx
	jne	.Lspace_scan
	jmp	.L251_done

.Lneed_xft_clip:
	movzbl	row_clip_active(%rip), %eax
	cmpb	$2, %al
	je	.Lnormal_xft         # per-row clip already active
	cmpb	$1, %al
	je	.Lset_row_clip
	# Outside xdrawline (e.g. xdrawcursor): per-run clip
	movq	112+xw(%rip), %rdi
	movzwl	16+win(%rip), %eax
	leaq	56(%rsp), %rcx
	movl	$1, %r8d
	movl	%r12d, %edx
	movl	%r14d, %esi
	movl	$0, 56(%rsp)
	movw	%ax, 62(%rsp)
	movw	%r13w, 60(%rsp)
	call	*XftDrawSetClipRectangles@GOTPCREL(%rip)
	jmp	.Lnormal_xft

.Lset_row_clip:
	# Lazy per-row clip: [2, winy, win.tw, win.ch] once per row
	movb	$2, row_clip_active(%rip)
	movq	112+xw(%rip), %rdi
	movzwl	win(%rip), %eax
	movzwl	16+win(%rip), %edx
	leaq	56(%rsp), %rcx
	movl	$1, %r8d
	movl	$0, 56(%rsp)
	movw	%ax, 60(%rsp)
	movw	%dx, 62(%rsp)
	movl	%r12d, %edx
	movl	$2, %esi
	call	*XftDrawSetClipRectangles@GOTPCREL(%rip)

.Lnormal_xft:
	movl	20(%rsp), %ecx
	movq	8(%rsp), %rdx
	movq	112+xw(%rip), %rdi
	movq	%rbx, %rsi
	call	*XftDrawGlyphFontSpec@GOTPCREL(%rip)
.Lskip_xftdraw:
	testb	$8, %r15b
	jne	.L286
.L250:
	andl	$128, %r15d
	jne	.L287
.L251:
	cmpb	$0, row_clip_active(%rip)
	jne	.L251_done
	movq	112+xw(%rip), %rdi
	xorl	%esi, %esi
	call	*XftDrawSetClip@GOTPCREL(%rip)
.L251_done:
	movq	136(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L288
	leaq	152(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L222:
	testw	%ax, %ax
	je	.L225
	movl	92+dc(%rip), %r8d
	testl	%r8d, %r8d
	je	.L225
.L256:
	movl	$176, %ebp
	movl	$11, %r9d
.L224:
	addq	dc(%rip), %rbp
	testl	$16777216, %ebx
	je	.L228
.L280:
	cmpb	$0, fast_truecolor(%rip)
	je	.Ltc_bg_slow
	movl	%ebx, %edx
	leaq	tc_bg_color(%rip), %rbx
	movl	%edx, %eax
	andl	$0x00ffffff, %eax
	movq	%rax, (%rbx)
	movl	%edx, %eax
	shrl	$16, %eax
	movzbl	%al, %eax
	imull	$0x0101, %eax, %eax
	movw	%ax, 8(%rbx)
	movl	%edx, %eax
	shrl	$8, %eax
	movzbl	%al, %eax
	imull	$0x0101, %eax, %eax
	movw	%ax, 10(%rbx)
	movzbl	%dl, %eax
	imull	$0x0101, %eax, %eax
	movw	%ax, 12(%rbx)
	movw	$-1, 14(%rbx)
	jmp	.L229
.Ltc_bg_slow:
	cmpl	tc_bg_key(%rip), %ebx
	je	.Ltc_bg_hit
	movl	%ebx, 112(%rsp)
	movl	%ebx, %eax
	xorb	%al, %al
	movw	%ax, 50(%rsp)
	movl	%ebx, %eax
	sall	$8, %ebx
	movw	%bx, 52(%rsp)
	movq	8+xw(%rip), %rdx
	movq	120+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	shrl	$8, %eax
	leaq	tc_bg_color(%rip), %rbx
	xorb	%al, %al
	leaq	48(%rsp), %rcx
	movq	%rbx, %r8
	movl	%r10d, 28(%rsp)
	movl	%r9d, 24(%rsp)
	movw	$-1, 54(%rsp)
	movw	%ax, 48(%rsp)
	call	*XftColorAllocValue@GOTPCREL(%rip)
	movl	112(%rsp), %eax
	movl	%eax, tc_bg_key(%rip)
	movl	24(%rsp), %r9d
	movl	28(%rsp), %r10d
	jmp	.L229
.Ltc_bg_hit:
	leaq	tc_bg_color(%rip), %rbx
	jmp	.L229
.L244:
	movl	16(%rsp), %eax
	testl	%eax, %eax
	jne	.L248
	jmp	.L247
.L281:
	cmpl	$7, %r9d
	ja	.L231
	leal	8(%r9), %ebp
	movq	dc(%rip), %rdx
	salq	$4, %rbp
	addq	%rdx, %rbp
	testl	%eax, %eax
	jne	.L232
	jmp	.L233
.L287:
	movl	24+dc(%rip), %eax
	cvtsi2ssl	%r12d, %xmm1
	addl	%eax, %eax
	cvtsi2ssl	%eax, %xmm0
	movq	112+xw(%rip), %rdi
	movl	$1, %r9d
	movl	%r13d, %r8d
	divss	.LC10(%rip), %xmm0
	movl	%r14d, %edx
	movq	%rbx, %rsi
	addss	%xmm1, %xmm0
	cvttss2sil	%xmm0, %ecx
	call	*XftDrawRect@GOTPCREL(%rip)
	jmp	.L251
.L286:
	cvtsi2ssl	%r12d, %xmm1
	cvtsi2ssl	24+dc(%rip), %xmm0
	movq	112+xw(%rip), %rdi
	movl	$1, %r9d
	movl	%r13d, %r8d
	addss	%xmm1, %xmm0
	movl	%r14d, %edx
	movq	%rbx, %rsi
	addss	.LC9(%rip), %xmm0
	cvttss2sil	%xmm0, %ecx
	call	*XftDrawRect@GOTPCREL(%rip)
	jmp	.L250
.L285:
	movl	12+win(%rip), %ecx
	movl	%r8d, %edx
	movl	%r14d, %edi
	call	xclear
	movl	16+win(%rip), %r9d
	jmp	.L249
.L246:
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r8d, 16(%rsp)
	call	xclear
	movl	16(%rsp), %r8d
	jmp	.L248
.L283:
	movl	defaultfg(%rip), %ebx
	salq	$4, %rbx
	addq	%rdx, %rbx
	cmpw	$2, %r11w
	jne	.L233
.L284:
	cmpb	$0, fast_truecolor(%rip)
	je	.L284_slow
	movzwl	8(%rbp), %edx
	shrw	%dx
	movzwl	10(%rbp), %ecx
	shrw	%cx
	movzwl	12(%rbp), %esi
	shrw	%si
	movzwl	14(%rbp), %eax
	leaq	64(%rsp), %rbp
	movw	%dx, 8(%rbp)
	movw	%cx, 10(%rbp)
	movw	%si, 12(%rbp)
	movw	%ax, 14(%rbp)
	movl	%edx, %eax
	andl	$0xff00, %eax
	shll	$8, %eax
	andl	$0xff00, %ecx
	orl	%ecx, %eax
	shrl	$8, %esi
	orl	%esi, %eax
	movq	%rax, (%rbp)
	jmp	.L233
.L284_slow:
	movzwl	14(%rbp), %eax
	movzwl	12(%rbp), %esi
	shrw	%si
	movzwl	10(%rbp), %ecx
	movzwl	%si, %esi
	salq	$16, %rax
	orq	%rsi, %rax
	shrw	%cx
	movzwl	8(%rbp), %edx
	movzwl	%cx, %ecx
	salq	$16, %rax
	orq	%rcx, %rax
	shrw	%dx
	movzwl	%dx, %edx
	salq	$16, %rax
	orq	%rdx, %rax
	movq	120+xw(%rip), %rsi
	movq	8+xw(%rip), %rdx
	movq	xw(%rip), %rdi
	leaq	64(%rsp), %rbp
	leaq	40(%rsp), %rcx
	movq	%rbp, %r8
	movl	%r10d, 24(%rsp)
	movq	%rax, 40(%rsp)
	call	*XftColorAllocValue@GOTPCREL(%rip)
	movl	24(%rsp), %r10d
	jmp	.L233
.L282:
	movl	defaultbg(%rip), %eax
	salq	$4, %rax
	addq	%rdx, %rax
	movq	%rax, %rbp
	jmp	.L236
.L223:
	movl	144+dc(%rip), %r9d
	testl	%r9d, %r9d
	jne	.L256
	jmp	.L225
.L231:
	testl	%eax, %eax
	je	.L233
	.p2align 4,,9
	jmp	.L279
.L288:
	.p2align 4,,9
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xdrawglyphfontspecs, .-xdrawglyphfontspecs
	.section	.text.xseturgency,"ax",@progbits
	.p2align 4
	.type	xseturgency, @function
xseturgency:
	# Pure Wire WM_HINTS (X_ChangeProperty Opcode 18, property=35, type=35, format=32, 9 ints = 60 bytes)
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lxsu_ret
	subq	$72, %rsp
	xorl	%edx, %edx
	movq	%rdx, 24(%rsp)
	movq	%rdx, 32(%rsp)
	movq	%rdx, 40(%rsp)
	movq	%rdx, 48(%rsp)
	movq	%rdx, 56(%rsp)
	movl	$0x000f0012, (%rsp)     # opcode = 18 (X_ChangeProperty), mode = 0, len = 15 (60 bytes)
	movl	16+xw(%rip), %ecx
	movl	%ecx, 4(%rsp)           # window
	movl	$35, 8(%rsp)            # XA_WM_HINTS (35)
	movl	$35, 12(%rsp)           # XA_WM_HINTS (35)
	movl	$32, 16(%rsp)           # format = 32
	movl	$9, 20(%rsp)            # nitems = 9 (36 bytes)
	movl	$1, %edx                # InputHint (1)
	movl	$257, %ecx              # InputHint | XUrgencyHint (257)
	testl	%edi, %edi
	cmovne	%ecx, %edx
	movl	%edx, 24(%rsp)          # wm_hints.flags
	movl	$1, 28(%rsp)            # wm_hints.input = True (1)
	movq	%rsp, %rdi              # buf
	movl	$60, %esi               # count = 60 bytes
	call	wire_send_buf
	addq	$72, %rsp
.Lxsu_ret:
	ret
	.size	xseturgency, .-xseturgency
	.section	.text.ximdestroy,"ax",@progbits
	.p2align 4
	.type	ximdestroy, @function
ximdestroy:
	ret
	.size	ximdestroy, .-ximdestroy
	.section	.text.xhints,"ax",@progbits
	.p2align 4
	.type	xhints, @function
xhints:
	pushq	%rbx
	pxor	%xmm0, %xmm0
	leaq	-192(%rsp), %rsp
	movdqa	%xmm0, 112(%rsp)
	movdqa	%xmm0, 128(%rsp)
	movdqa	%xmm0, 144(%rsp)
	movdqa	%xmm0, 160(%rsp)
	movdqa	%xmm0, 176(%rsp)
	movq	%fs:40, %rax
	movq	%rax, 104(%rsp)
	movq	opt_name(%rip), %rax
	movq	termname(%rip), %rdx
	testq	%rax, %rax
	movdqu	%xmm0, 76(%rsp)
	cmove	%rdx, %rax
	movdqu	%xmm0, 60(%rsp)
	movq	%rax, 32(%rsp)
	movq	opt_class(%rip), %rax
	movdqu	%xmm0, 88(%rsp)
	testq	%rax, %rax
	movq	$1, 48(%rsp)
	cmove	%rdx, %rax
	movl	$1, 56(%rsp)
	movq	%rax, 40(%rsp)
	leaq	112(%rsp), %rax
	movl	16+win(%rip), %edx
	movl	12+win(%rip), %ecx
	movl	8+win(%rip), %esi
	movl	%edx, 44(%rax)
	movq	%rax, %rbx
	movq	$344, (%rax)
	movl	%ecx, 20(%rax)
	movl	%esi, 16(%rax)
	movl	20+win(%rip), %eax
	movabsq	$17179869188, %rdi
	movl	%eax, 40(%rbx)
	movq	%rdi, 64(%rbx)
	addl	$4, %eax
	movl	%eax, 24(%rbx)
	movl	244+xw(%rip), %eax
	addl	$4, %edx
	testl	%eax, %eax
	movl	%edx, 28(%rbx)
	je	.L298
	movq	$376, (%rbx)
	movl	%esi, 32(%rbx)
	movl	%esi, 24(%rbx)
	movl	%ecx, 36(%rbx)
	movl	%ecx, 28(%rbx)
.L298:
	movl	256+xw(%rip), %eax
	testb	$3, %al
	je	.L299
	movq	248+xw(%rip), %rdx
	andl	$48, %eax
	orq	$513, (%rbx)
	cmpl	$16, %eax
	movq	%rdx, 8(%rbx)
	movl	$3, %edx
	je	.L300
	cmpl	$32, %eax
	movl	$7, %edx
	je	.L300
	cmpl	$1, %eax
	sbbl	%edx, %edx
	andl	$-8, %edx
	addl	$9, %edx
.L300:
	movl	%edx, 72(%rbx)
.L299:
	leaq	32(%rsp), %rax
	movq	16+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	movq	%rax, 16(%rsp)
	leaq	48(%rsp), %rax
	xorl	%r9d, %r9d
	xorl	%r8d, %r8d
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	movq	%rax, 8(%rsp)
	movq	%rbx, (%rsp)
	call	*XSetWMProperties@GOTPCREL(%rip)
	movq	104(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L311
	leaq	192(%rsp), %rsp
	popq	%rbx
	ret
.L311:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xhints, .-xhints
	.section	.rodata.selrequest.str1.1,"aMS",@progbits,1
.LC11:
	.string	"TARGETS"
.LC12:
	.string	"CLIPBOARD"
	.section	.rodata.selrequest.str1.8,"aMS",@progbits,1
	.align 8
.LC13:
	.string	"Unhandled clipboard selection 0x%lx\n"
	.align 8
.LC14:
	.string	"Error sending SelectionNotify event\n"
	.section	.text.selrequest,"ax",@progbits
	.p2align 4
	.type	selrequest, @function
selrequest:
	pushq	%rbp
	pushq	%rbx
	leaq	-120(%rsp), %rsp
	movdqu	40(%rdi), %xmm0
	movq	56(%rdi), %rax
	movq	72(%rdi), %rdx
	cmpq	$0, 64(%rdi)
	movq	%fs:40, %rbx
	movq	%rbx, 104(%rsp)
	movq	%rdi, %rbx
	movl	$31, 32(%rsp)
	movdqa	%xmm0, 64(%rsp)
	movq	%rax, 80(%rsp)
	movq	%rdx, 96(%rsp)
	jne	.L313
	movq	%rax, 64(%rbx)
.L313:
	movq	$0, 88(%rsp)
	movq	atom_targets(%rip), %rdx
	movq	56(%rbx), %rax
	movq	xsel(%rip), %rcx
	cmpq	%rdx, %rax
	je	.L328
	cmpq	$31, %rax
	je	.L316
	cmpq	%rcx, %rax
	je	.L316
.L315:
	leaq	32(%rsp), %rdi
	call	wire_send_selection_notify
	testl	%eax, %eax
	je	.L329
.L312:
	movq	104(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L330
	leaq	120(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	ret
.L316:
	movq	atom_clipboard(%rip), %rax
	movq	48(%rbx), %rdx
	movq	8+xsel(%rip), %rbp
	cmpq	$1, %rdx
	je	.L318
	cmpq	%rax, %rdx
	jne	.L319
	movq	16+xsel(%rip), %rbp
.L318:
	testq	%rbp, %rbp
	je	.L315
	movq	%rbp, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	40(%rbx), %rdi          # window = xsr->requestor
	movq	64(%rbx), %rsi          # property = xsr->property
	movq	56(%rbx), %rdx          # type = xsr->target
	movq	%rbp, %rcx              # data
	movl	%eax, %r8d              # len
	call	wire_change_property_win_bytes
	movq	64(%rbx), %rax
	movq	%rax, 88(%rsp)
	jmp	.L315
.L329:
	movq	stderr(%rip), %rcx
	movl	$36, %edx
	movl	$1, %esi
	leaq	.LC14(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L312
.L328:
	movq	40(%rbx), %rdi          # window = xsr->requestor
	movq	64(%rbx), %rsi          # property = xsr->property
	movl	$4, %edx                # type = XA_ATOM (4)
	# %ecx already holds xsel.xtarget
	call	wire_change_property_win_u32
	movq	64(%rbx), %rax
	movq	%rax, 88(%rsp)
	jmp	.L315
.L319:
	movq	stderr(%rip), %rdi
	leaq	.LC13(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	jmp	.L312
.L330:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	selrequest, .-selrequest
	.section	.text.selpaste,"ax",@progbits
	.p2align 4
	.type	selpaste, @function
selpaste:
	movl	$1, %edi
	jmp	wire_convert_selection
	.size	selpaste, .-selpaste
	.section	.text.clippaste,"ax",@progbits
	.p2align 4
	.type	clippaste, @function
clippaste:
	movl	atom_clipboard(%rip), %edi
	jmp	wire_convert_selection
	.size	clippaste, .-clippaste
	.section	.text.xunloadfont,"ax",@progbits
	.p2align 4
	.type	xunloadfont, @function
xunloadfont:
	pushq	%rbx
	movq	%rdi, %rbx
	movq	32(%rdi), %rsi
	testq	%rsi, %rsi
	je	.L335
	movq	xw(%rip), %rdi
	call	*XftFontClose@GOTPCREL(%rip)
	movq	$0, 32(%rbx)
.L335:
	movq	48(%rbx), %rdi
	testq	%rdi, %rdi
	je	.L336
	call	*FcPatternDestroy@GOTPCREL(%rip)
	movq	$0, 48(%rbx)
.L336:
	movq	40(%rbx), %rdi
	testq	%rdi, %rdi
	je	.L334
	call	*FcFontSetDestroy@GOTPCREL(%rip)
	movq	$0, 40(%rbx)
.L334:
	popq	%rbx
	ret
	.size	xunloadfont, .-xunloadfont
	.section	.text.visibility,"ax",@progbits
	.p2align 4
	.type	visibility, @function
visibility:
	movl	24+win(%rip), %edx
	movl	%edx, %eax
	andl	$-2, %eax
	cmpl	$2, 40(%rdi)
	je	.L350
	movl	%edx, %eax
	orl	$1, %eax
.L350:
	movl	%eax, 24+win(%rip)
	ret
	.size	visibility, .-visibility
	.section	.rodata.tprinter.part.0.str1.1,"aMS",@progbits,1
.LC15:
	.string	"Error writing to output file"
	.section	.text.unlikely.tprinter.part.0,"ax",@progbits
	.type	tprinter.part.0, @function
tprinter.part.0:
	pushq	%rax
	leaq	.LC15(%rip), %rdi
	call	*perror@GOTPCREL(%rip)
	movl	iofd(%rip), %edi
	call	*close@GOTPCREL(%rip)
	movl	$-1, iofd(%rip)
	popq	%rdx
	ret
	.size	tprinter.part.0, .-tprinter.part.0
	.section	.rodata.sendbreak.str1.1,"aMS",@progbits,1
.LC16:
	.string	"Error sending break"
	.section	.text.unlikely.sendbreak,"ax",@progbits
.LCOLDB17:
	.section	.text.sendbreak,"ax",@progbits
.LHOTB17:
	.p2align 4
	.globl	sendbreak
	.type	sendbreak, @function
sendbreak:
	leaq	-8(%rsp), %rsp
	movl	cmdfd(%rip), %edi
	xorl	%esi, %esi
	call	*tcsendbreak@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L355
	leaq	8(%rsp), %rsp
	ret
	.section	.text.unlikely.sendbreak
	.type	sendbreak.cold, @function
sendbreak.cold:
.L355:
	leaq	.LC16(%rip), %rdi
	popq	%rax
	jmp	*perror@GOTPCREL(%rip)
	.section	.text.sendbreak
	.size	sendbreak, .-sendbreak
	.section	.text.unlikely.sendbreak
	.size	sendbreak.cold, .-sendbreak.cold
.LCOLDE17:
	.section	.text.sendbreak
.LHOTE17:
	.section	.rodata.tdefcolor.constprop.0.str1.8,"aMS",@progbits,1
	.align 8
.LC18:
	.string	"erresc(38): Incorrect number of parameters (%d)\n"
	.align 8
.LC19:
	.string	"erresc: bad rgb color (%u,%u,%u)\n"
	.section	.rodata.tdefcolor.constprop.0.str1.1,"aMS",@progbits,1
.LC20:
	.string	"erresc: bad fgcolor %d\n"
	.section	.rodata.tdefcolor.constprop.0.str1.8
	.align 8
.LC21:
	.string	"erresc(38): gfx attr %d unknown\n"
	.section	.text.tdefcolor.constprop.0,"ax",@progbits
	.p2align 4
	.type	tdefcolor.constprop.0, @function
tdefcolor.constprop.0:
	leaq	-8(%rsp), %rsp
	movq	%rdi, %rax
	movslq	(%rdi), %rdi
	leaq	524+csiescseq(%rip), %rcx
	movq	%rdi, %rdx
	addq	$1, %rdi
	movl	(%rcx,%rdi,4), %ecx
	cmpl	$2, %ecx
	je	.L358
	cmpl	$5, %ecx
	jne	.L369
	leal	2(%rdx), %ecx
	cmpl	%ecx, %esi
	jle	.L368
	movl	%ecx, (%rax)
	leaq	528+csiescseq(%rip), %rax
	movl	(%rax,%rdi,4), %eax
	cmpl	$255, %eax
	ja	.L370
	leaq	8(%rsp), %rsp
	ret
.L369:
	leaq	520+csiescseq(%rip), %rax
	movl	(%rax,%rdi,4), %edx
	movq	stderr(%rip), %rdi
	leaq	.LC21(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
.L362:
	movl	$-1, %eax
	leaq	8(%rsp), %rsp
	ret
.L358:
	leal	4(%rdx), %r9d
	cmpl	%esi, %r9d
	jge	.L368
	leaq	528+csiescseq(%rip), %rdx
	movl	(%rdx,%rdi,4), %edx
	leaq	532+csiescseq(%rip), %rcx
	movl	(%rcx,%rdi,4), %ecx
	leaq	536+csiescseq(%rip), %rsi
	movl	(%rsi,%rdi,4), %r8d
	movl	%r9d, (%rax)
	movl	%edx, %eax
	orl	%ecx, %eax
	orl	%r8d, %eax
	cmpl	$255, %eax
	ja	.L371
	sall	$16, %edx
	sall	$8, %ecx
	orl	%ecx, %edx
	orl	%r8d, %edx
	movl	%edx, %eax
	orl	$16777216, %eax
	leaq	8(%rsp), %rsp
	ret
.L371:
	movq	stderr(%rip), %rdi
	leaq	.LC19(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	jmp	.L362
.L368:
	movq	stderr(%rip), %rdi
	leaq	.LC18(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	jmp	.L362
.L370:
	movq	stderr(%rip), %rdi
	movl	%eax, %edx
	leaq	.LC20(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	jmp	.L362
	.size	tdefcolor.constprop.0, .-tdefcolor.constprop.0
	.section	.text.cmessage,"ax",@progbits
	.p2align 4
	.type	cmessage, @function
cmessage:
	movq	40+xw(%rip), %rax
	cmpq	%rax, 40(%rdi)
	je	.L379
.L373:
	movq	48+xw(%rip), %rax
	cmpq	%rax, 56(%rdi)
	je	.L380
.L372:
	ret
.L379:
	cmpl	$32, 48(%rdi)
	jne	.L373
	movq	64(%rdi), %rax
	cmpq	$4, %rax
	je	.L381
	cmpq	$5, %rax
	jne	.L372
	andl	$-3, 24+win(%rip)
	ret
.L380:
	leaq	-8(%rsp), %rsp
	movl	pid(%rip), %edi
	movl	$1, %esi
	call	*kill@GOTPCREL(%rip)
	xorl	%edi, %edi
	call	*exit@GOTPCREL(%rip)
.L381:
	orl	$2, 24+win(%rip)
	xorl	%edi, %edi
	jmp	xseturgency
	.size	cmessage, .-cmessage
	.section	.rodata.ximopen.isra.0.str1.1,"aMS",@progbits,1
.LC22:
	.string	"destroyCallback"
	.section	.rodata.ximopen.isra.0.str1.8,"aMS",@progbits,1
	.align 8
.LC23:
	.string	"XSetIMValues: Could not set XNDestroyCallback.\n"
	.section	.rodata.ximopen.isra.0.str1.1
.LC24:
	.string	"spotLocation"
.LC25:
	.string	"clientWindow"
.LC26:
	.string	"inputStyle"
	.section	.rodata.ximopen.isra.0.str1.8
	.align 8
.LC27:
	.string	"XCreateIC: Could not create input context.\n"
	.section	.text.ximopen.isra.0,"ax",@progbits
	.p2align 4
	.type	ximopen.isra.0, @function
ximopen.isra.0:
	xorl	%eax, %eax
	ret
	.size	ximopen.isra.0, .-ximopen.isra.0
	.section	.text.ximinstantiate,"ax",@progbits
	.p2align 4
	.type	ximinstantiate, @function
ximinstantiate:
	ret
	.size	ximinstantiate, .-ximinstantiate
	.section	.text.mouseaction.isra.0,"ax",@progbits
	.p2align 4
	.type	mouseaction.isra.0, @function
mouseaction.isra.0:
	leal	-1(%rsi), %eax
	cmpl	$4, %eax
	movl	%edi, %ecx
	ja	.L402
	leaq	CSWTCH.553(%rip), %rdi
	movl	(%rdi,%rax,4), %eax
	notl	%eax
	andl	%eax, %ecx
.L402:
	leaq	mshortcuts(%rip), %rax
	leaq	160(%rax), %rdi
.L406:
	cmpl	%edx, 24(%rax)
	je	.L414
.L403:
	addq	$32, %rax
	cmpq	%rdi, %rax
	jne	.L406
	xorl	%eax, %eax
	ret
.L414:
	cmpl	%esi, 4(%rax)
	jne	.L403
	movl	(%rax), %r8d
	cmpl	$-1, %r8d
	je	.L404
	movl	%ecx, %r9d
	andl	$-24593, %r9d
	cmpl	%r9d, %r8d
	je	.L404
	movl	%ecx, %r9d
	andl	$-24594, %r9d
	cmpl	%r9d, %r8d
	jne	.L403
.L404:
	leaq	-8(%rsp), %rsp
	leaq	16(%rax), %rdi
	call	*8(%rax)
	movl	$1, %eax
	leaq	8(%rsp), %rsp
	ret
	.size	mouseaction.isra.0, .-mouseaction.isra.0
	.section	.text.utf8decode,"ax",@progbits
	.p2align 4
	.type	utf8decode, @function
utf8decode:
	movzbl	(%rdi), %eax
	testb	%al, %al
	js	.Lutf8_multibyte
	movl	%eax, (%rsi)
	movl	$1, %eax
	ret
.Lutf8_multibyte:
	movl	$65533, (%rsi)
	movsbl	(%rdi), %eax
	movq	%rsi, %r9
	movl	%eax, %ecx
	andl	$-64, %ecx
	cmpb	$-128, %cl
	je	.L425
	testb	%al, %al
	jns	.L417
	movl	%eax, %ecx
	andl	$-32, %ecx
	cmpb	$-64, %cl
	je	.L418
	movl	%eax, %ecx
	andl	$-16, %ecx
	cmpb	$-32, %cl
	je	.L419
	movl	%eax, %esi
	andl	$-8, %esi
	andl	$7, %eax
	cmpb	$-16, %sil
	movl	$1, %ecx
	movl	$4, %r10d
	je	.L420
.L415:
	movq	%rcx, %rax
	ret
.L418:
	andl	$31, %eax
	movl	$2, %r10d
.L420:
	cmpq	$1, %rdx
	je	.L430
	cmpq	%r10, %rdx
	movl	$1, %ecx
	cmova	%r10, %rdx
	movq	%rdx, %r8
	.p2align 5
	.p2align 4
.L422:
	movzbl	(%rdi,%rcx), %edx
	movl	%edx, %esi
	andl	$-64, %esi
	cmpb	$-128, %sil
	jne	.L415
	sall	$6, %eax
	andl	$63, %edx
	addq	$1, %rcx
	orl	%edx, %eax
	cmpq	%r8, %rcx
	jb	.L422
	cmpq	%r10, %rcx
	jnb	.L421
.L430:
	xorl	%ecx, %ecx
	movq	%rcx, %rax
	ret
.L417:
	movl	$1, %r10d
.L421:
	leaq	utfmin(%rip), %rdx
	cmpl	(%rdx,%r10,4), %eax
	movl	%eax, (%r9)
	jb	.L423
	leaq	utfmax(%rip), %rdx
	cmpl	%eax, (%rdx,%r10,4)
	jb	.L423
	subl	$55296, %eax
	cmpl	$2047, %eax
	ja	.L424
	.p2align 4
.L423:
	movl	$65533, (%r9)
.L424:
	movq	%r10, %rcx
	jmp	.L415
.L425:
	movl	$1, %ecx
	jmp	.L415
.L419:
	andl	$15, %eax
	movl	$3, %r10d
	jmp	.L420
	.size	utf8decode, .-utf8decode
	.section	.text.tsetchar.constprop.0,"ax",@progbits
	.p2align 4
	.type	tsetchar.constprop.0, @function
tsetchar.constprop.0:
	pushq	%rbx
	movl	%edx, %r11d
	leaq	-8(%rsp), %rsp
	movslq	88+term(%rip), %rax
	leaq	term(%rip), %rdx
	cmpb	$0, 84(%rdx,%rax)
	movl	%esi, %ebx
	movl	%edi, 4(%rsp)
	movl	%edi, %esi
	jne	.L432
	leal	-65(%rdi), %eax
	cmpl	$61, %eax
	jbe	.L442
.L432:
	movq	8+term(%rip), %rax
	movslq	%ebx, %rcx
	movslq	%r11d, %rdx
	movq	(%rax,%rdx,8), %rdi
	leaq	0(,%rcx,8), %rax
	subq	%rcx, %rax
	addq	%rax, %rax
	leaq	(%rdi,%rax), %rcx
	movzwl	4(%rcx), %r8d
	testw	$512, %r8w
	je	.L433
	addl	$1, %ebx
	cmpl	4+term(%rip), %ebx
	jge	.L434
	addq	%rdi, %rax
	addq	$14, %rax
	andw	$-1025, 4(%rax)
	movl	$32, (%rax)
.L434:
	movq	24+term(%rip), %rax
	movl	$1, (%rax,%rdx,4)
	movq	32+term(%rip), %rax
	movq	%rax, (%rcx)
	movq	38+term(%rip), %rax
	movl	%esi, (%rcx)
	movq	%rax, 6(%rcx)
	leaq	8(%rsp), %rsp
	popq	%rbx
	ret
.L433:
	testw	$1024, %r8w
	je	.L434
	addq	%rdi, %rax
	subq	$14, %rax
	andw	$-513, 4(%rax)
	movl	$32, (%rax)
	jmp	.L434
.L442:
	leaq	vt100_0.3(%rip), %rdx
	movq	(%rdx,%rax,8), %rdi
	testq	%rdi, %rdi
	je	.L432
	leaq	4(%rsp), %rsi
	movl	$4, %edx
	call	utf8decode
	movl	4(%rsp), %esi
	jmp	.L432
	.size	tsetchar.constprop.0, .-tsetchar.constprop.0
	.section	.text.setsel,"ax",@progbits
	.p2align 4
	.type	setsel, @function
setsel:
	testq	%rdi, %rdi
	je	.L448
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	movq	%rdi, %rbx
	leaq	-8(%rsp), %rsp
	movq	8+xsel(%rip), %rdi
	call	*free@GOTPCREL(%rip)
	movq	%rbx, 8+xsel(%rip)
	movl	$1, %edi
	movq	%rbp, %rsi
	call	wire_set_selection_owner
	movq	xw(%rip), %rdi
	movl	$1, %esi
	call	*XGetSelectionOwner@GOTPCREL(%rip)
	cmpq	16+xw(%rip), %rax
	je	.L443
	cmpl	$-1, 28+sel(%rip)
	je	.L443
	movl	24+sel(%rip), %esi
	movl	16+sel(%rip), %edi
	movl	$0, sel(%rip)
	movl	$-1, 28+sel(%rip)
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	jmp	tsetdirt
.L443:
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	xorl	%edi, %edi
	jmp	clipcopy
.L448:
	ret
	.size	setsel, .-setsel
	.section	.text.tfulldirt,"ax",@progbits
	.p2align 4
	.type	tfulldirt, @function
tfulldirt:
	movl	term(%rip), %eax
	xorl	%edx, %edx
	testl	%eax, %eax
	leal	-1(%rax), %ecx
	jle	.L452
	movl	%ecx, %edx
	xorl	%ecx, %ecx
.L452:
	movslq	%ecx, %rdi
	subl	%ecx, %edx
	movq	24+term(%rip), %rsi
	addq	%rdi, %rdx
	leaq	4(%rsi,%rdx,4), %rdx
	leaq	(%rsi,%rdi,4), %rax
	movq	%rdx, %rcx
	subq	%rax, %rcx
	andl	$4, %ecx
	je	.L453
	movl	$1, (%rax)
	addq	$4, %rax
	cmpq	%rdx, %rax
	je	.L462
	.p2align 5
	.p2align 4
.L453:
	movl	$1, (%rax)
	movl	$1, 4(%rax)
	addq	$8, %rax
	cmpq	%rdx, %rax
	jne	.L453
	ret
.L462:
	ret
	.size	tfulldirt, .-tfulldirt
	.section	.text.selscroll,"ax",@progbits
	.p2align 4
	.type	selscroll, @function
selscroll:
	cmpl	$-1, 28+sel(%rip)
	je	.L463
	movzbl	76+term(%rip), %eax
	shrb	$2, %al
	andl	$1, %eax
	cmpl	%eax, 44+sel(%rip)
	je	.L473
.L463:
	ret
.L473:
	movl	16+sel(%rip), %eax
	movl	24+sel(%rip), %edx
	cmpl	%eax, %edi
	jg	.L465
	movl	72+term(%rip), %ecx
	cmpl	%ecx, %eax
	jg	.L466
	cmpl	%edx, %edi
	jg	.L472
	cmpl	%edx, %ecx
	jl	.L472
	movl	32+sel(%rip), %r8d
	movl	68+term(%rip), %r9d
	addl	%esi, %r8d
	addl	40+sel(%rip), %esi
	cmpl	%r9d, %r8d
	setl	%dil
	cmpl	%r8d, %ecx
	movl	%r8d, 32+sel(%rip)
	setl	%r8b
	orl	%r8d, %edi
	cmpl	%r9d, %esi
	setl	%r8b
	orb	%r8b, %dil
	movl	%esi, 40+sel(%rip)
	jne	.L472
	cmpl	%esi, %ecx
	jl	.L472
	jmp	selnormalize
.L465:
	cmpl	%edx, %edi
	jle	.L469
	.p2align 4,,6
	ret
.L469:
	cmpl	%edx, 72+term(%rip)
	.p2align 4,,4
	jl	.L463
.L472:
	movl	%edx, %esi
	movl	%eax, %edi
	movl	$0, sel(%rip)
	movl	$-1, 28+sel(%rip)
	jmp	tsetdirt
.L466:
	cmpl	%edx, %edi
	jg	.L463
	cmpl	%edx, %ecx
	jge	.L472
	ret
	.size	selscroll, .-selscroll
	.section	.text.utf8encode,"ax",@progbits
	.p2align 4
	.globl	utf8encode
	.type	utf8encode, @function
utf8encode:
	cmpl	$127, %edi
	ja	.Lutf8enc_multibyte
	movb	%dil, (%rsi)
	movl	$1, %eax
	ret
.Lutf8enc_multibyte:
	cmpl	$1114111, %edi
	movl	%edi, %eax
	ja	.L481
	leal	-55296(%rdi), %edx
	cmpl	$2047, %edx
	ja	.L487
	movl	$65533, %eax
.L476:
	movl	$3, %edi
	movl	$2, %edx
	jmp	.L479
.L481:
	movl	$3, %edi
	movl	$65533, %eax
	movl	$2, %edx
	.p2align 5
	.p2align 4
.L479:
	movl	%eax, %ecx
	andl	$63, %ecx
	orl	$-128, %ecx
	movb	%cl, (%rsi,%rdx)
	shrl	$6, %eax
	subq	$1, %rdx
	jne	.L479
.L480:
	leaq	utfbyte(%rip), %rdx
	movzbl	(%rdx,%rdi), %ecx
	leaq	utfmask(%rip), %rdx
	movzbl	(%rdx,%rdi), %edx
	notl	%edx
	andl	%edx, %eax
	orl	%ecx, %eax
	movb	%al, (%rsi)
	movq	%rdi, %rax
	ret
.L487:
	cmpl	$127, %edi
	ja	.L488
	movl	$127, %edx
	xorl	%ecx, %ecx
	andl	%edx, %eax
	orl	%ecx, %eax
	movl	$1, %edi
	movb	%al, (%rsi)
	movq	%rdi, %rax
	ret
.L488:
	cmpl	$2047, %edi
	jbe	.L478
	cmpl	$65535, %edi
	jbe	.L476
	movl	$4, %edi
	movl	$3, %edx
	jmp	.L479
.L478:
	movl	%edi, %edx
	andl	$63, %edx
	orl	$-128, %edx
	movb	%dl, 1(%rsi)
	shrl	$6, %eax
	movl	$2, %edi
	jmp	.L480
	.size	utf8encode, .-utf8encode
	.section	.rodata.tdumpline.str1.1,"aMS",@progbits,1
.LC28:
	.string	"\n"
	.section	.text.unlikely.tdumpline,"ax",@progbits
.LCOLDB29:
	.section	.text.tdumpline,"ax",@progbits
.LHOTB29:
	.p2align 4
	.type	tdumpline, @function
tdumpline:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-24(%rsp), %rsp
	movq	%fs:40, %rdx
	movq	%rdx, 8(%rsp)
	movslq	%edi, %rdx
	movq	8+term(%rip), %rax
	movq	(%rax,%rdx,8), %rbp
	call	tlinelen
	movslq	4+term(%rip), %rdx
	cmpl	%edx, %eax
	jge	.L490
	cltq
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	-14(%rdx,%rdx), %r12
	addq	%rbp, %r12
	cmpq	%r12, %rbp
	movl	iofd(%rip), %ebx
	je	.L512
.L492:
	cmpq	%rbp, %r12
	jb	.L494
.L493:
	leaq	4(%rsp), %r13
	.p2align 4
.L498:
	movl	0(%rbp), %edi
	movq	%r13, %rsi
	call	utf8encode
	cmpl	$-1, %ebx
	movq	%rax, %r14
	je	.L495
	movq	%r13, %r15
	.p2align 4
.L497:
	movq	%r14, %rdx
	movq	%r15, %rsi
	movl	%ebx, %edi
	call	*write@GOTPCREL(%rip)
	testq	%rax, %rax
	js	.L496
	addq	%rax, %r15
	subq	%rax, %r14
	jne	.L497
	movl	iofd(%rip), %ebx
.L495:
	addq	$14, %rbp
	cmpq	%rbp, %r12
	jnb	.L498
.L494:
	cmpl	$-1, %ebx
	jne	.L513
.L489:
	movq	8(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L514
	leaq	24(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L490:
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	leaq	-14(%rax,%rax), %r12
	addq	%rbp, %r12
	cmpq	%r12, %rbp
	movl	iofd(%rip), %ebx
	jne	.L492
.L512:
	cmpl	$32, 0(%rbp)
	jne	.L493
	cmpl	$-1, %ebx
	je	.L489
	.p2align 4
.L513:
	movl	$1, %ebp
	leaq	.LC28(%rip), %r12
	jmp	.L499
.L515:
	addq	%rax, %r12
	subq	%rax, %rbp
	je	.L489
.L499:
	movq	%rbp, %rdx
	movq	%r12, %rsi
	movl	%ebx, %edi
	call	*write@GOTPCREL(%rip)
	testq	%rax, %rax
	jns	.L515
	jmp	.L501
.L514:
	.p2align 4,,8
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.section	.text.unlikely.tdumpline
	.type	tdumpline.cold, @function
tdumpline.cold:
.L496:
	.p2align 4,,8
	call	tprinter.part.0
	movl	iofd(%rip), %ebx
	jmp	.L495
.L501:
	call	tprinter.part.0
	.p2align 4,,2
	jmp	.L489
	.section	.text.tdumpline
	.size	tdumpline, .-tdumpline
	.section	.text.unlikely.tdumpline
	.size	tdumpline.cold, .-tdumpline.cold
.LCOLDE29:
	.section	.text.tdumpline
.LHOTE29:
	.section	.text.printscreen,"ax",@progbits
	.p2align 4
	.globl	printscreen
	.type	printscreen, @function
printscreen:
	movl	term(%rip), %eax
	testl	%eax, %eax
	jle	.L521
	pushq	%rbp
	leaq	term(%rip), %rbp
	pushq	%rbx
	xorl	%ebx, %ebx
	leaq	-8(%rsp), %rsp
	.p2align 4
.L518:
	movl	%ebx, %edi
	addl	$1, %ebx
	call	tdumpline
	cmpl	0(%rbp), %ebx
	jl	.L518
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	ret
.L521:
	ret
	.size	printscreen, .-printscreen
	.section	.text.selinit,"ax",@progbits
	.p2align 4
	.globl	selinit
	.type	selinit, @function
selinit:
	movl	$0, sel(%rip)
	movl	$0, 8+sel(%rip)
	movl	$-1, 28+sel(%rip)
	ret
	.size	selinit, .-selinit
	.section	.text.selstart,"ax",@progbits
	.p2align 4
	.globl	selstart
	.type	selstart, @function
selstart:
	leaq	-8(%rsp), %rsp
	cmpl	$-1, 28+sel(%rip)
	movl	%edi, %r9d
	movl	%esi, %r8d
	movl	%edx, %r10d
	je	.L526
	movl	24+sel(%rip), %esi
	movl	16+sel(%rip), %edi
	movl	$0, sel(%rip)
	movl	$-1, 28+sel(%rip)
	call	tsetdirt
.L526:
	movabsq	$4294967297, %rax
	movq	%rax, sel(%rip)
	movzbl	76+term(%rip), %eax
	movl	%r10d, 8+sel(%rip)
	shrb	$2, %al
	andl	$1, %eax
	movl	%eax, 44+sel(%rip)
	movl	%r9d, 28+sel(%rip)
	movl	%r9d, 36+sel(%rip)
	movl	%r8d, 32+sel(%rip)
	movl	%r8d, 40+sel(%rip)
	call	selnormalize
	movl	8+sel(%rip), %eax
	testl	%eax, %eax
	je	.L527
	movl	$2, sel(%rip)
.L527:
	movl	24+sel(%rip), %esi
	movl	16+sel(%rip), %edi
	leaq	8(%rsp), %rsp
	jmp	tsetdirt
	.size	selstart, .-selstart
	.section	.text.selextend,"ax",@progbits
	.p2align 4
	.globl	selextend
	.type	selextend, @function
selextend:
	movl	sel(%rip), %eax
	testl	%eax, %eax
	je	.L544
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	movl	%edx, %ebp
	pushq	%rbx
	movl	%ecx, %ebx
	leaq	-24(%rsp), %rsp
	cmpl	$1, %eax
	jne	.L531
	testl	%ecx, %ecx
	jne	.L547
.L531:
	movl	40+sel(%rip), %r14d
	movl	4+sel(%rip), %eax
	movl	36+sel(%rip), %r13d
	movl	16+sel(%rip), %r12d
	movl	24+sel(%rip), %r15d
	movl	%eax, 12(%rsp)
	movl	%edi, 36+sel(%rip)
	movl	%esi, 40+sel(%rip)
	call	selnormalize
	cmpl	40+sel(%rip), %r14d
	movl	%ebp, 4+sel(%rip)
	jne	.L532
	cmpl	%r13d, 36+sel(%rip)
	jne	.L532
	movl	12(%rsp), %eax
	cmpl	%eax, %ebp
	je	.L548
.L532:
	movl	24+sel(%rip), %eax
	cmpl	%eax, %r15d
	cmovge	%r15d, %eax
	movl	%eax, %esi
	movl	16+sel(%rip), %eax
	cmpl	%eax, %r12d
	cmovle	%r12d, %eax
	movl	%eax, %edi
	call	tsetdirt
.L533:
	xorl	%eax, %eax
	testl	%ebx, %ebx
	sete	%al
	addl	%eax, %eax
	movl	%eax, sel(%rip)
.L529:
	leaq	24(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L544:
	ret
.L547:
	cmpl	$-1, 28+sel(%rip)
	je	.L529
	movl	24+sel(%rip), %esi
	movl	16+sel(%rip), %edi
	movl	$0, sel(%rip)
	movl	$-1, 28+sel(%rip)
	leaq	24(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	tsetdirt
.L548:
	cmpl	$1, sel(%rip)
	jne	.L533
	jmp	.L532
	.size	selextend, .-selextend
	.section	.text.selected,"ax",@progbits
	.p2align 4
	.globl	selected
	.type	selected, @function
selected:
	xorl	%edx, %edx
	cmpl	$1, sel(%rip)
	je	.L549
	cmpl	$-1, 28+sel(%rip)
	je	.L549
	movzbl	76+term(%rip), %eax
	shrb	$2, %al
	andl	$1, %eax
	cmpl	%eax, 44+sel(%rip)
	jne	.L549
	cmpl	$2, 4+sel(%rip)
	movl	16+sel(%rip), %eax
	je	.L563
	cmpl	%eax, %esi
	jl	.L549
	movl	24+sel(%rip), %ecx
	cmpl	%ecx, %esi
	jg	.L549
	cmpl	%eax, %esi
	je	.L564
.L552:
	cmpl	%ecx, %esi
	je	.L553
	movl	$1, %edx
.L549:
	movl	%edx, %eax
	ret
.L563:
	cmpl	%eax, %esi
	jl	.L549
	cmpl	24+sel(%rip), %esi
	jg	.L549
	cmpl	12+sel(%rip), %edi
	jl	.L549
.L553:
	xorl	%edx, %edx
	cmpl	20+sel(%rip), %edi
	setle	%dl
	jmp	.L549
.L564:
	cmpl	12+sel(%rip), %edi
	jl	.L549
	jmp	.L552
	.size	selected, .-selected
	.section	.text.tclearregion,"ax",@progbits
	.p2align 4
	.type	tclearregion, @function
tclearregion:
	pushq	%r14
	cmpl	%edx, %edi
	pushq	%r13
	movl	%edi, %r10d
	pushq	%r12
	movl	%esi, %r12d
	pushq	%rbp
	movl	%edx, %ebp
	pushq	%rbx
	jg	.L566
	movl	%edi, %ebp
	movl	%edx, %r10d
.L566:
	cmpl	%ecx, %r12d
	jg	.L567
	movl	%ecx, %eax
	movl	%r12d, %ecx
	movl	%eax, %r12d
.L567:
	testl	%ebp, %ebp
	js	.L581
	movl	4+term(%rip), %eax
	cmpl	%ebp, %eax
	leal	-1(%rax), %edx
	cmovle	%edx, %ebp
	testl	%r10d, %r10d
	js	.L582
.L594:
	movl	4+term(%rip), %eax
	cmpl	%r10d, %eax
	leal	-1(%rax), %edx
	cmovle	%edx, %r10d
	testl	%ecx, %ecx
	js	.L593
.L570:
	movl	term(%rip), %eax
	cmpl	%ecx, %eax
	leal	-1(%rax), %edx
	cmovle	%edx, %ecx
	testl	%r12d, %r12d
	js	.L585
	cmpl	%r12d, %eax
	jg	.L574
	leal	-1(%rax), %r12d
.L595:
	cmpl	%ecx, %r12d
	jge	.L571
.L565:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
.L585:
	xorl	%r12d, %r12d
.L574:
	cmpl	%ecx, %r12d
	jl	.L565
.L571:
	movslq	%ebp, %rax
	leaq	0(,%rax,8), %r13
	subq	%rax, %r13
	movq	24+term(%rip), %r14
	movslq	%ecx, %rbx
	addq	%r13, %r13
	.p2align 4
.L576:
	cmpl	%r10d, %ebp
	movl	%ebx, %r11d
	movl	$1, (%r14,%rbx,4)
	jg	.L580
	movq	8+term(%rip), %rax
	movq	(%rax,%rbx,8), %r8
	addq	%r13, %r8
	movq	38+term(%rip), %rax
	cmpl	$-1, 28+sel(%rip)
	jne	.L579_slow
	# Fast-path cell fill: no active selection
	movl	%r10d, %edx
	subl	%ebp, %edx
	incl	%edx
	movslq	%edx, %rdx
	imulq	$14, %rdx, %r9
	addq	%r8, %r9
	.p2align 4
.Ltclear_fast_cell:
	movl	$32, (%r8)
	movw	$0, 4(%r8)
	movq	%rax, 6(%r8)
	addq	$14, %r8
	cmpq	%r9, %r8
	jne	.Ltclear_fast_cell
	jmp	.L580
.L579_slow:
	movl	%ebp, %r9d
	.p2align 4
.L579:
	cmpl	$-1, 28+sel(%rip)
	je	.L578
	movl	%r11d, %esi
	movl	%r9d, %edi
	call	selected
	testl	%eax, %eax
	je	.L578
	movl	24+sel(%rip), %esi
	movl	16+sel(%rip), %edi
	movl	$0, sel(%rip)
	movl	$-1, 28+sel(%rip)
	call	tsetdirt
.L578:
	movl	$32, (%r8)
	movw	$0, 4(%r8)
	movq	38+term(%rip), %rax
	movq	%rax, 6(%r8)
	addq	$14, %r8
	addl	$1, %r9d
	cmpl	%r9d, %r10d
	jge	.L579
.L580:
	addq	$1, %rbx
	cmpl	%ebx, %r12d
	jge	.L576
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
.L581:
	xorl	%ebp, %ebp
	testl	%r10d, %r10d
	jns	.L594
.L582:
	xorl	%r10d, %r10d
	testl	%ecx, %ecx
	jns	.L570
.L593:
	testl	%r12d, %r12d
	js	.L583
	movl	term(%rip), %eax
	xorl	%ecx, %ecx
	cmpl	%eax, %r12d
	jl	.L571
	leal	-1(%rax), %r12d
	jmp	.L595
.L583:
	xorl	%r12d, %r12d
	xorl	%ecx, %ecx
	jmp	.L571
	.size	tclearregion, .-tclearregion
	.section	.text.tscrollup,"ax",@progbits
	.p2align 4
	.type	tscrollup, @function
tscrollup:
	pushq	%r13
	pushq	%r12
	movl	%edi, %r12d
	pushq	%rbp
	pushq	%rbx
	leaq	-8(%rsp), %rsp
	testl	%esi, %esi
	js	.L601
	movl	72+term(%rip), %edx
	movl	%esi, %ebx
	subl	%edi, %edx
	addl	$1, %edx
	cmpl	%esi, %edx
	cmovle	%edx, %ebx
	movl	%ebx, %ebp
	leal	(%rdi,%rbx), %r13d
	negl	%ebp
.L597:
	movl	4+term(%rip), %eax
	xorl	%edi, %edi
	leal	-1(%rax), %edx
	leal	-1(%r13), %ecx
	movl	%r12d, %esi
	call	tclearregion
	movl	%r12d, %edi
	movl	72+term(%rip), %esi
	movl	%ebx, %edx
	call	kitty_scroll
	movl	72+term(%rip), %esi
	movl	%r13d, %edi
	call	tsetdirt
	movl	72+term(%rip), %edx
	subl	%ebx, %edx
	cmpl	%edx, %r12d
	jg	.L600
	movq	8+term(%rip), %rcx
	movslq	%r12d, %rsi
	subl	%r12d, %edx
	addq	%rsi, %rdx
	leaq	8(%rcx,%rdx,8), %rdi
	leaq	(%rcx,%rsi,8), %rax
	movslq	%ebx, %rdx
	cmpl	$1, %ebx
	jne	.L599
	movq	(%rax), %r8
.Lshift1_up:
	movq	8(%rax), %rcx
	movq	%rcx, (%rax)
	addq	$8, %rax
	cmpq	%rdi, %rax
	jne	.Lshift1_up
	movq	%r8, (%rdi)
	jmp	.L600
	.p2align 5
	.p2align 4
.L599:
	movq	(%rax), %rcx
	movq	(%rax,%rdx,8), %rsi
	movq	%rsi, (%rax)
	movq	%rcx, (%rax,%rdx,8)
	addq	$8, %rax
	cmpq	%rdi, %rax
	jne	.L599
.L600:
	leaq	8(%rsp), %rsp
	popq	%rbx
	movl	%ebp, %esi
	popq	%rbp
	movl	%r12d, %edi
	popq	%r12
	popq	%r13
	jmp	selscroll
.L601:
	movl	%edi, %r13d
	xorl	%ebp, %ebp
	xorl	%ebx, %ebx
	jmp	.L597
	.size	tscrollup, .-tscrollup
	.section	.text.tnewline,"ax",@progbits
	.p2align 4
	.type	tnewline, @function
tnewline:
	pushq	%rbp
	movl	%edi, %ebp
	pushq	%rbx
	leaq	-8(%rsp), %rsp
	movl	52+term(%rip), %ebx
	cmpl	%ebx, 72+term(%rip)
	je	.L615
	addl	$1, %ebx
.L606:
	xorl	%eax, %eax
	movl	48+term(%rip), %edx
	testl	%ebp, %ebp
	movzbl	56+term(%rip), %esi
	cmove	%edx, %eax
	testb	$2, %sil
	je	.L608
	andl	$-2, %esi
	testl	%eax, %eax
	movl	68+term(%rip), %ecx
	movl	72+term(%rip), %edx
	movb	%sil, 56+term(%rip)
	js	.L613
.L616:
	movl	4+term(%rip), %esi
	cmpl	%esi, %eax
	leal	-1(%rsi), %edi
	cmovge	%edi, %eax
.L610:
	cmpl	%edx, %ebx
	movl	%eax, 48+term(%rip)
	cmovle	%ebx, %edx
	cmpl	%ecx, %ebx
	cmovge	%edx, %ecx
	movl	%ecx, 52+term(%rip)
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	ret
.L608:
	movl	term(%rip), %ecx
	andl	$-2, %esi
	leal	-1(%rcx), %edx
	xorl	%ecx, %ecx
	testl	%eax, %eax
	movb	%sil, 56+term(%rip)
	jns	.L616
.L613:
	xorl	%eax, %eax
	jmp	.L610
.L615:
	movl	68+term(%rip), %edi
	movl	$1, %esi
	call	tscrollup
	jmp	.L606
	.size	tnewline, .-tnewline
	.section	.text.tscrolldown,"ax",@progbits
	.p2align 4
	.type	tscrolldown, @function
tscrolldown:
	pushq	%r12
	testl	%esi, %esi
	pushq	%rbp
	movl	72+term(%rip), %eax
	pushq	%rbx
	movl	%edi, %ebp
	js	.L622
	movl	%eax, %ebx
	subl	%edi, %ebx
	addl	$1, %ebx
	cmpl	%esi, %ebx
	cmovg	%esi, %ebx
	subl	%ebx, %eax
	leal	(%rdi,%rbx), %r12d
.L618:
	movl	%eax, %esi
	movl	%ebp, %edi
	call	tsetdirt
	movl	72+term(%rip), %ecx
	movl	4+term(%rip), %eax
	movl	%ecx, %esi
	subl	%ebx, %esi
	leal	-1(%rax), %edx
	addl	$1, %esi
	xorl	%edi, %edi
	call	tclearregion
	movl	72+term(%rip), %edx
	cmpl	%r12d, %edx
	jl	.L621
	movq	8+term(%rip), %rsi
	movslq	%edx, %rcx
	salq	$3, %rcx
	subl	%r12d, %edx
	salq	$3, %rdx
	leaq	-8(%rsi,%rcx), %rdi
	subq	%rdx, %rdi
	movslq	%ebx, %rdx
	negq	%rdx
	leaq	(%rsi,%rcx), %rax
	salq	$3, %rdx
	cmpl	$1, %ebx
	jne	.L620
	movq	(%rax), %r8
.Lshift1_down:
	movq	-8(%rax), %rcx
	movq	%rcx, (%rax)
	subq	$8, %rax
	cmpq	%rdi, %rax
	jne	.Lshift1_down
	movq	%r8, (%rdi)
	jmp	.L621
	.p2align 5
	.p2align 4
.L620:
	movq	(%rax), %rcx
	movq	(%rax,%rdx), %rsi
	subq	$8, %rax
	movq	%rsi, 8(%rax)
	movq	%rcx, 8(%rax,%rdx)
	cmpq	%rdi, %rax
	jne	.L620
.L621:
	movl	%ebx, %esi
	popq	%rbx
	movl	%ebp, %edi
	popq	%rbp
	popq	%r12
	jmp	selscroll
.L622:
	movl	%edi, %r12d
	xorl	%ebx, %ebx
	jmp	.L618
	.size	tscrolldown, .-tscrolldown
	.section	.text.treset,"ax",@progbits
	.p2align 4
	.type	treset, @function
treset:
	pushq	%r13
	pxor	%xmm0, %xmm0
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-8(%rsp), %rsp
	movl	defaultfg(%rip), %eax
	movslq	4+term(%rip), %rdx
	movdqa	%xmm0, 32+term(%rip)
	movq	96+term(%rip), %rdi
	movl	%eax, 38+term(%rip)
	movl	defaultbg(%rip), %eax
	salq	$2, %rdx
	xorl	%esi, %esi
	movdqu	%xmm0, 44+term(%rip)
	movl	%eax, 42+term(%rip)
	call	*memset@GOTPCREL(%rip)
	movl	tabspaces(%rip), %eax
	cmpl	4+term(%rip), %eax
	jnb	.L626
	movq	96+term(%rip), %rcx
	.p2align 5
	.p2align 4
.L627:
	movl	%eax, %edx
	movl	$1, (%rcx,%rdx,4)
	addl	tabspaces(%rip), %eax
	cmpl	4+term(%rip), %eax
	jb	.L627
.L626:
	movl	term(%rip), %eax
	leaq	term(%rip), %r13
	subl	$1, %eax
	movl	$0, 68+term(%rip)
	movl	%eax, 72+term(%rip)
	movl	$65, 76+term(%rip)
	movl	$50529027, 84+term(%rip)
	movl	$0, 88+term(%rip)
	movl	$2, %ebx
	leaq	c.6(%rip), %r12
	leaq	32(%r13), %rbp
.L630:
	xorl	%esi, %esi
	xorl	%edi, %edi
	call	tmoveto
	movzbl	76+term(%rip), %eax
	movdqa	0(%rbp), %xmm0
	shrb	$2, %al
	andl	$1, %eax
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	(%r12,%rdx,4), %rax
	movdqu	%xmm0, (%rax)
	movdqu	44+term(%rip), %xmm0
	xorl	%edi, %edi
	movdqu	%xmm0, 12(%rax)
	movl	0(%r13), %eax
	leal	-1(%rax), %ecx
	movl	4+term(%rip), %eax
	leal	-1(%rax), %edx
	call	tclearregion
	movq	8+term(%rip), %rax
	movq	16+term(%rip), %rdx
	movq	%rax, 16+term(%rip)
	movl	0(%r13), %eax
	movq	%rdx, 8+term(%rip)
	xorl	$4, 76+term(%rip)
	xorl	%edx, %edx
	testl	%eax, %eax
	leal	-1(%rax), %ecx
	jle	.L628
	movl	%ecx, %edx
	xorl	%ecx, %ecx
.L628:
	movslq	%ecx, %rdi
	subl	%ecx, %edx
	movq	24+term(%rip), %rsi
	addq	%rdi, %rdx
	leaq	4(%rsi,%rdx,4), %rdx
	leaq	(%rsi,%rdi,4), %rax
	movq	%rdx, %rcx
	subq	%rax, %rcx
	andl	$4, %ecx
	je	.L629
	movl	$1, (%rax)
	addq	$4, %rax
	cmpq	%rdx, %rax
	je	.L640
	.p2align 5
	.p2align 4
.L629:
	movl	$1, (%rax)
	movl	$1, 4(%rax)
	addq	$8, %rax
	cmpq	%rdx, %rax
	jne	.L629
.L640:
	cmpl	$1, %ebx
	jne	.L632
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
.L632:
	movl	$1, %ebx
	jmp	.L630
	.size	treset, .-treset
	.section	.text.selclear,"ax",@progbits
	.p2align 4
	.globl	selclear
	.type	selclear, @function
selclear:
	cmpl	$-1, 28+sel(%rip)
	je	.L642
	movl	24+sel(%rip), %esi
	movl	16+sel(%rip), %edi
	movl	$0, sel(%rip)
	movl	$-1, 28+sel(%rip)
	jmp	tsetdirt
.L642:
	ret
	.size	selclear, .-selclear
	.section	.text.die,"ax",@progbits
	.p2align 4
	.globl	die
	.type	die, @function
die:
	leaq	-216(%rsp), %rsp
	testb	%al, %al
	movq	%rsi, 40(%rsp)
	movq	%rdx, 48(%rsp)
	movq	%rcx, 56(%rsp)
	movq	%r8, 64(%rsp)
	movq	%r9, 72(%rsp)
	je	.L645
	movaps	%xmm0, 80(%rsp)
	movaps	%xmm1, 96(%rsp)
	movaps	%xmm2, 112(%rsp)
	movaps	%xmm3, 128(%rsp)
	movaps	%xmm4, 144(%rsp)
	movaps	%xmm5, 160(%rsp)
	movaps	%xmm6, 176(%rsp)
	movaps	%xmm7, 192(%rsp)
.L645:
	movq	%fs:40, %rax
	movq	%rax, 24(%rsp)
	xorl	%eax, %eax
	movq	%rdi, %rsi
	leaq	224(%rsp), %rax
	movq	stderr(%rip), %rdi
	movq	%rax, 8(%rsp)
	movq	%rsp, %rdx
	leaq	32(%rsp), %rax
	movl	$8, (%rsp)
	movl	$48, 4(%rsp)
	movq	%rax, 16(%rsp)
	call	*vfprintf@GOTPCREL(%rip)
	movl	$1, %edi
	call	*exit@GOTPCREL(%rip)
	.size	die, .-die
	.section	.rodata.xmalloc.str1.1,"aMS",@progbits,1
.LC30:
	.string	"malloc: %s\n"
	.section	.text.xmalloc,"ax",@progbits
	.p2align 4
	.globl	xmalloc
	.type	xmalloc, @function
xmalloc:
	leaq	-8(%rsp), %rsp
	call	*malloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L651
	leaq	8(%rsp), %rsp
	ret
.L651:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC30(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	xmalloc, .-xmalloc
	.section	.rodata.xrealloc.part.0.str1.1,"aMS",@progbits,1
.LC31:
	.string	"realloc: %s\n"
	.section	.text.xrealloc.part.0,"ax",@progbits
	.p2align 4
	.type	xrealloc.part.0, @function
xrealloc.part.0:
	leaq	-8(%rsp), %rsp
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC31(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	xrealloc.part.0, .-xrealloc.part.0
	.section	.text.xrealloc,"ax",@progbits
	.p2align 4
	.globl	xrealloc
	.type	xrealloc, @function
xrealloc:
	leaq	-8(%rsp), %rsp
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L657
	leaq	8(%rsp), %rsp
	ret
.L657:
	call	xrealloc.part.0
	.size	xrealloc, .-xrealloc
	.section	.text.tstrsequence,"ax",@progbits
	.p2align 4
	.type	tstrsequence, @function
tstrsequence:
	pushq	%rbp
	pushq	%rbx
	leaq	-8(%rsp), %rsp
	cmpb	$-98, %dil
	je	.L661
	cmpb	$-97, %dil
	movl	$95, %ebx
	je	.L659
	cmpb	$-112, %dil
	movl	$80, %ebx
	je	.L659
	cmpb	$-99, %dil
	movl	%edi, %ebx
	movl	$93, %eax
	cmove	%eax, %ebx
.L659:
	movq	8+strescseq(%rip), %rdi
	movl	$512, %esi
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	leaq	strescseq(%rip), %rbp
	movq	%rax, %rdx
	je	.L666
	movq	%rbp, %rdi
	movl	$21, %ecx
	xorl	%eax, %eax
	rep stosq
	orl	$4, 80+term(%rip)
	movb	%bl, strescseq(%rip)
	movq	%rdx, 8+strescseq(%rip)
	movq	$512, 16+strescseq(%rip)
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	ret
.L661:
	movl	$94, %ebx
	jmp	.L659
.L666:
	call	xrealloc.part.0
	.size	tstrsequence, .-tstrsequence
	.section	.rodata.xstrdup.str1.1,"aMS",@progbits,1
.LC32:
	.string	"strdup: %s\n"
	.section	.text.xstrdup,"ax",@progbits
	.p2align 4
	.globl	xstrdup
	.type	xstrdup, @function
xstrdup:
	leaq	-8(%rsp), %rsp
	call	*strdup@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L670
	leaq	8(%rsp), %rsp
	ret
.L670:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC32(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	xstrdup, .-xstrdup
	.section	.rodata.sigchld.str1.8,"aMS",@progbits,1
	.align 8
.LC33:
	.string	"waiting for pid %hd failed: %s\n"
	.section	.rodata.sigchld.str1.1,"aMS",@progbits,1
.LC34:
	.string	"child exited with status %d\n"
	.section	.rodata.sigchld.str1.8
	.align 8
.LC35:
	.string	"child terminated due to signal %d\n"
	.section	.text.sigchld,"ax",@progbits
	.p2align 4
	.type	sigchld, @function
sigchld:
	leaq	-40(%rsp), %rsp
	movq	%fs:40, %rsi
	movq	%rsi, 24(%rsp)
	leaq	20(%rsp), %rsi
	movl	pid(%rip), %edi
	movl	$1, %edx
	call	*waitpid@GOTPCREL(%rip)
	testl	%eax, %eax
	movl	pid(%rip), %esi
	js	.L682
	cmpl	%esi, %eax
	jne	.L680
	movl	20(%rsp), %eax
	movl	%eax, %esi
	andl	$127, %esi
	jne	.L674
	testb	$-1, %ah
	jne	.L683
.L674:
	andl	$127, %eax
	addl	$1, %eax
	cmpb	$1, %al
	jle	.L675
	leaq	.LC35(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L680:
	movq	24(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L684
	leaq	40(%rsp), %rsp
	ret
.L675:
	xorl	%edi, %edi
	call	*_exit@GOTPCREL(%rip)
.L682:
	movl	%esi, 12(%rsp)
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movl	12(%rsp), %esi
	movq	%rax, %rdx
	leaq	.LC33(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L684:
	call	*__stack_chk_fail@GOTPCREL(%rip)
.L683:
	movzbl	%ah, %esi
	leaq	.LC34(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	sigchld, .-sigchld
	.section	.rodata.stty.str1.1,"aMS",@progbits,1
.LC36:
	.string	"incorrect stty parameters\n"
	.section	.rodata.stty.str1.8,"aMS",@progbits,1
	.align 8
.LC37:
	.string	"stty parameter length too long\n"
	.section	.rodata.stty.str1.1
.LC38:
	.string	"Couldn't call stty"
	.section	.text.unlikely.stty,"ax",@progbits
.LCOLDB39:
	.section	.text.stty,"ax",@progbits
.LHOTB39:
	.p2align 4
	.type	stty, @function
stty:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-4120(%rsp), %rsp
	movq	stty_args(%rip), %rbp
	movq	%fs:40, %r13
	movq	%r13, 4104(%rsp)
	movq	%rdi, %r13
	movq	%rbp, %rdi
	call	*strlen@GOTPCREL(%rip)
	cmpq	$4095, %rax
	ja	.L699
	movq	%rax, %rbx
	movq	%rbp, %rsi
	movq	%rax, %rdx
	movq	%rsp, %rdi
	movl	$4096, %ebp
	call	*memcpy@GOTPCREL(%rip)
	subq	%rbx, %rbp
	testq	%r13, %r13
	movq	%rsp, %r14
	leaq	(%rsp,%rbx), %r15
	jne	.L687
	jmp	.L688
.L690:
	movq	%r12, %rdi
	call	*strlen@GOTPCREL(%rip)
	subq	$1, %rbp
	cmpq	%rax, %rbp
	movq	%rax, %rbx
	jb	.L700
	leaq	1(%r15), %rcx
	movb	$32, (%r15)
	movq	%rax, %rdx
	movq	%r12, %rsi
	movq	%rcx, %rdi
	call	*memcpy@GOTPCREL(%rip)
	leaq	(%rax,%rbx), %r15
	subq	%rbx, %rbp
	addq	$8, %r13
.L687:
	movq	0(%r13), %r12
	testq	%r12, %r12
	jne	.L690
.L688:
	movb	$0, (%r15)
	movq	%r14, %rdi
	call	*system@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L697
.L685:
	movq	4104(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L701
	leaq	4120(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L700:
	leaq	.LC37(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L699:
	leaq	.LC36(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L701:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.section	.text.unlikely.stty
	.type	stty.cold, @function
stty.cold:
.L697:
	leaq	.LC38(%rip), %rdi
	call	*perror@GOTPCREL(%rip)
	jmp	.L685
	.section	.text.stty
	.size	stty, .-stty
	.section	.text.unlikely.stty
	.size	stty.cold, .-stty.cold
.LCOLDE39:
	.section	.text.stty
.LHOTE39:
	.section	.rodata.xmakeglyphfontspecs.str1.1,"aMS",@progbits,1
.LC40:
	.string	"charset"
.LC41:
	.string	"scalable"
	.section	.rodata.xmakeglyphfontspecs.str1.8,"aMS",@progbits,1
	.align 8
.LC42:
	.string	"XftFontOpenPattern failed seeking fallback font: %s\n"
	.section	.text.xmakeglyphfontspecs,"ax",@progbits
	.p2align 4
	.type	xmakeglyphfontspecs, @function
xmakeglyphfontspecs:
	pushq	%r15
	movq	%rsi, %r10
	pushq	%r14
	movslq	%edx, %rax
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-120(%rsp), %rsp
	movq	%rdi, 56(%rsp)
	movq	%fs:40, %rsi
	movq	%rsi, 104(%rsp)
	movl	20+win(%rip), %esi
	imull	%esi, %ecx
	imull	16+win(%rip), %r8d
	cvtsi2ssl	24+dc(%rip), %xmm0
	leal	2(%rcx), %edx
	cvtsi2ssl	%edx, %xmm1
	leal	2(%r8), %edx
	cvtsi2ssl	%edx, %xmm3
	testl	%eax, %eax
	movq	$0, 96(%rsp)
	addss	%xmm3, %xmm0
	jle	.L725
	cvtsi2ssl	%esi, %xmm2
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	(%r10,%rdx,2), %rax
	movq	%r10, %r11
	movq	%rax, 48(%rsp)
	movl	$0, 24(%rsp)
	xorl	%ebp, %ebp
	leaq	16+dc(%rip), %r10
	movl	$-1, %edx
	movss	%xmm1, 20(%rsp)
	movss	%xmm0, 72(%rsp)
	movss	%xmm2, 28(%rsp)
	movss	%xmm3, 76(%rsp)
	jmp	.L723
.L710:
	movslq	24(%rsp), %rdx
	movq	56(%rsp), %rcx
	movq	%rdx, %rbx
	salq	$4, %rdx
	addq	%rcx, %rdx
	movq	32(%r10), %rcx
	movl	%eax, 8(%rdx)
	cvttss2sil	20(%rsp), %eax
	movss	20(%rsp), %xmm6
	addl	$1, %ebx
	addss	28(%rsp), %xmm6
	movw	%ax, 12(%rdx)
	cvttss2sil	72(%rsp), %eax
	movq	%rcx, (%rdx)
	movss	%xmm6, 20(%rsp)
	movl	%ebx, 24(%rsp)
	movw	%ax, 14(%rdx)
	movl	%r9d, %edx
.L704:
	movq	48(%rsp), %rax
	addq	$14, %r11
	cmpq	%rax, %r11
	je	.L702
.L723:
	movzwl	4(%r11), %r9d
	cmpw	$1024, %r9w
	je	.L704
	cmpw	%dx, %r9w
	movl	(%r11), %ebx
	je	.L705
	cvtsi2ssl	20+win(%rip), %xmm4
	testw	$512, %r9w
	movss	%xmm4, 28(%rsp)
	je	.L706
	addss	%xmm4, %xmm4
	movss	%xmm4, 28(%rsp)
.L706:
	movl	%r9d, %eax
	andl	$1, %eax
	testb	$4, %r9b
	je	.L707
	testw	%ax, %ax
	movq	%r11, 32(%rsp)
	movl	%r9d, 8(%rsp)
	je	.L708
	leaq	184+dc(%rip), %r13
	movl	$200, %edx
	movl	$100, %esi
	movq	%r13, %rdi
	call	ensure_font
	movl	8(%rsp), %r9d
	movq	32(%rsp), %r11
	movl	$3, %ebp
	movq	%r13, %r10
.L709:
	cvtsi2ssl	8(%r10), %xmm0
	addss	76(%rsp), %xmm0
	movss	%xmm0, 72(%rsp)
.L705:
	leal	-32(%ebx), %eax
	cmpl	$94, %eax
	ja	.Lascii_miss
	imull	$96, %ebp, %edi
	addl	%eax, %edi
	movslq	%edi, %rdi
	leaq	ascii_glyph_cache(%rip), %rax
	movl	(%rax,%rdi,4), %eax
	testl	%eax, %eax
	je	.Lascii_miss
	leaq	xw(%rip), %r12
	jmp	.L710
.Lascii_miss:
	movq	32(%r10), %rsi
	movq	xw(%rip), %rdi
	movl	%ebx, %edx
	movq	%r11, 40(%rsp)
	movl	%r9d, 32(%rsp)
	movq	%r10, 8(%rsp)
	call	*XftCharIndex@GOTPCREL(%rip)
	testl	%eax, %eax
	movq	8(%rsp), %r10
	movl	32(%rsp), %r9d
	movq	40(%rsp), %r11
	leaq	xw(%rip), %r12
	je	.Lascii_fallback
	leal	-32(%ebx), %edi
	cmpl	$94, %edi
	ja	.L710
	imull	$96, %ebp, %esi
	addl	%edi, %esi
	movslq	%esi, %rsi
	leaq	ascii_glyph_cache(%rip), %rdx
	movl	%eax, (%rdx,%rsi,4)
	jmp	.L710
.Lascii_fallback:
	movl	frclen(%rip), %eax
	xorl	%r14d, %r14d
	testl	%eax, %eax
	movq	frc(%rip), %rsi
	jle	.L718
	movq	%r11, 32(%rsp)
	movq	%r10, 40(%rsp)
	movw	%r9w, 64(%rsp)
	jmp	.L711
.L742:
	cmpl	%edx, %ebp
	je	.L739
.L716:
	movl	frclen(%rip), %edi
	addq	$1, %r14
	cmpl	%r14d, %edi
	jle	.L741
.L711:
	movq	%r14, %r13
	salq	$4, %r13
	movq	(%rsi,%r13), %rsi
	movq	(%r12), %rdi
	movl	%ebx, %edx
	movl	%r14d, 8(%rsp)
	call	*XftCharIndex@GOTPCREL(%rip)
	movq	frc(%rip), %rsi
	testl	%eax, %eax
	leaq	(%rsi,%r13), %r8
	movl	8(%r8), %edx
	movl	%r14d, %r15d
	jne	.L742
	cmpl	%edx, %ebp
	jne	.L716
	cmpl	%ebx, 12(%r8)
	jne	.L716
.L739:
	movq	32(%rsp), %r11
	movq	40(%rsp), %r10
	movl	frclen(%rip), %edi
	movzwl	64(%rsp), %r9d
.L717:
	cmpl	%edi, %r15d
	jl	.L719
.L718:
	movq	40(%r10), %rax
	testq	%rax, %rax
	je	.L712
	leaq	92(%rsp), %r12
.L713:
	movq	48(%r10), %rdi
	movq	%r11, 40(%rsp)
	movl	%r9d, 32(%rsp)
	movq	%r10, 8(%rsp)
	movq	%rax, 96(%rsp)
	call	*FcPatternDuplicate@GOTPCREL(%rip)
	movq	%rax, %r13
	call	*FcCharSetCreate@GOTPCREL(%rip)
	movq	%rax, %r14
	movl	%ebx, %esi
	movq	%rax, %rdi
	call	*FcCharSetAddChar@GOTPCREL(%rip)
	movq	%r14, %rdx
	leaq	.LC40(%rip), %rsi
	movq	%r13, %rdi
	call	*FcPatternAddCharSet@GOTPCREL(%rip)
	movl	$1, %edx
	leaq	.LC41(%rip), %rsi
	movq	%r13, %rdi
	call	*FcPatternAddBool@GOTPCREL(%rip)
	xorl	%edx, %edx
	movq	%r13, %rsi
	xorl	%edi, %edi
	call	*FcConfigSubstitute@GOTPCREL(%rip)
	movq	%r13, %rdi
	call	*FcDefaultSubstitute@GOTPCREL(%rip)
	xorl	%edi, %edi
	movq	%r12, %r8
	movl	$1, %edx
	leaq	96(%rsp), %rsi
	movq	%r13, %rcx
	call	*FcFontSetMatch@GOTPCREL(%rip)
	movq	%rax, %rdx
	movl	frclen(%rip), %r12d
	movl	frccap(%rip), %eax
	movq	frc(%rip), %rdi
	cmpl	%eax, %r12d
	movq	8(%rsp), %r10
	movl	32(%rsp), %r9d
	movq	40(%rsp), %r11
	jge	.L743
.L720:
	movslq	%r12d, %rax
	salq	$4, %rax
	leaq	(%rdi,%rax), %r12
	movq	xw(%rip), %rdi
	movq	%rdx, %rsi
	movq	%r10, 40(%rsp)
	movq	%r11, 32(%rsp)
	movl	%r9d, 8(%rsp)
	call	*XftFontOpenPattern@GOTPCREL(%rip)
	movq	%rax, (%r12)
	movslq	frclen(%rip), %rax
	movl	8(%rsp), %r9d
	salq	$4, %rax
	addq	frc(%rip), %rax
	movq	(%rax), %rsi
	movq	32(%rsp), %r11
	testq	%rsi, %rsi
	movq	40(%rsp), %r10
	je	.L744
	movq	xw(%rip), %rdi
	movl	%ebx, %edx
	movl	%ebp, 8(%rax)
	movl	%ebx, 12(%rax)
	movq	%r10, 64(%rsp)
	movq	%r11, 40(%rsp)
	movl	%r9d, 32(%rsp)
	call	*XftCharIndex@GOTPCREL(%rip)
	movl	frclen(%rip), %r15d
	movq	%r13, %rdi
	leal	1(%r15), %ecx
	movl	%eax, 8(%rsp)
	movl	%ecx, frclen(%rip)
	call	*FcPatternDestroy@GOTPCREL(%rip)
	movq	%r14, %rdi
	call	*FcCharSetDestroy@GOTPCREL(%rip)
	movq	frc(%rip), %rsi
	movq	64(%rsp), %r10
	movq	40(%rsp), %r11
	movl	32(%rsp), %r9d
	movl	8(%rsp), %eax
.L719:
	movslq	24(%rsp), %rcx
	movq	56(%rsp), %rdx
	movq	%rcx, %rbx
	salq	$4, %rcx
	addq	%rdx, %rcx
	movslq	%r15d, %rdx
	salq	$4, %rdx
	movq	(%rsi,%rdx), %rdx
	movl	%eax, 8(%rcx)
	cvttss2sil	20(%rsp), %eax
	movss	20(%rsp), %xmm1
	addq	$14, %r11
	addss	28(%rsp), %xmm1
	movw	%ax, 12(%rcx)
	cvttss2sil	72(%rsp), %eax
	addl	$1, %ebx
	movq	%rdx, (%rcx)
	movss	%xmm1, 20(%rsp)
	movw	%ax, 14(%rcx)
	movq	48(%rsp), %rax
	movl	%ebx, 24(%rsp)
	cmpq	%rax, %r11
	movl	%r9d, %edx
	jne	.L723
.L702:
	movq	104(%rsp), %rdx
	subq	%fs:40, %rdx
	jne	.L745
	movl	24(%rsp), %eax
	leaq	120(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L707:
	xorl	%ebp, %ebp
	testw	%ax, %ax
	leaq	16+dc(%rip), %r10
	je	.L709
	leaq	56(%r10), %rdi
	movl	$200, %edx
	xorl	%esi, %esi
	movq	%r11, 32(%rsp)
	movl	%r9d, 8(%rsp)
	movl	$2, %ebp
	call	ensure_font
	movq	32(%rsp), %r11
	movl	8(%rsp), %r9d
	leaq	72+dc(%rip), %r10
	jmp	.L709
.L741:
	movl	8(%rsp), %r15d
	movq	32(%rsp), %r11
	movq	40(%rsp), %r10
	movzwl	64(%rsp), %r9d
	addl	$1, %r15d
	jmp	.L717
.L708:
	leaq	128+dc(%rip), %r13
	movl	$80, %edx
	movl	$100, %esi
	movq	%r13, %rdi
	call	ensure_font
	movl	$1, %ebp
	movl	8(%rsp), %r9d
	movq	32(%rsp), %r11
	movq	%r13, %r10
	jmp	.L709
.L743:
	addl	$16, %eax
	movslq	%eax, %rsi
	salq	$4, %rsi
	movq	%r10, 64(%rsp)
	movq	%rdx, 32(%rsp)
	movl	%r9d, 8(%rsp)
	movl	%eax, frccap(%rip)
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	movl	8(%rsp), %r9d
	movq	32(%rsp), %rdx
	movq	40(%rsp), %r11
	movq	64(%rsp), %r10
	movq	%rax, %rdi
	je	.L746
	movq	%rax, frc(%rip)
	jmp	.L720
.L712:
	movq	48(%r10), %rsi
	leaq	92(%rsp), %r12
	movq	%r12, %r8
	xorl	%ecx, %ecx
	movl	$1, %edx
	xorl	%edi, %edi
	movq	%r11, 40(%rsp)
	movl	%r9d, 32(%rsp)
	movq	%r10, 8(%rsp)
	call	*FcFontSort@GOTPCREL(%rip)
	movq	8(%rsp), %r10
	movq	40(%rsp), %r11
	movl	32(%rsp), %r9d
	movq	%rax, 40(%r10)
	jmp	.L713
.L725:
	movl	$0, 24(%rsp)
	jmp	.L702
.L744:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC42(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L746:
	call	xrealloc.part.0
.L745:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xmakeglyphfontspecs, .-xmakeglyphfontspecs
	.section	.rodata.usage.str1.8,"aMS",@progbits,1
	.align 8
.LC43:
	.ascii	"usage: %s [-aiv] [-c class] [-"
	.string	"f font] [-g geometry] [-n name] [-o file]\n          [-T title] [-t title] [-w windowid] [[-e] command [args ...]]\n       %s [-aiv] [-c class] [-f font] [-g geometry] [-n name] [-o file]\n          [-T title] [-t title] [-w windowid] -l line [stty_args ...]\n"
	.section	.text.usage,"ax",@progbits
	.p2align 4
	.type	usage, @function
usage:
	leaq	-8(%rsp), %rsp
	movq	argv0(%rip), %rsi
	leaq	.LC43(%rip), %rdi
	movq	%rsi, %rdx
	xorl	%eax, %eax
	call	die
	.size	usage, .-usage
	.section	.rodata.xloadfonts.str1.1,"aMS",@progbits,1
.LC46:
	.string	"can't open font %s\n"
.LC48:
	.string	"pixelsize"
.LC49:
	.string	"size"
	.section	.text.xloadfonts,"ax",@progbits
	.p2align 4
	.type	xloadfonts, @function
xloadfonts:
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movq	%rdi, %r12
	pushq	%rbp
	movq	%xmm0, %rbp
	pushq	%rbx
	leaq	-16(%rsp), %rsp
	movq	%fs:40, %rax
	movq	%rax, 8(%rsp)
	# Invalidate ASCII glyph cache on font load/zoom
	pushq	%rdi
	xorl	%eax, %eax
	leaq	ascii_glyph_cache(%rip), %rdi
	movl	$192, %ecx
	rep stosq
	popq	%rdi
	cmpb	$45, (%rdi)
	je	.L774
	call	*FcNameParse@GOTPCREL(%rip)
	movq	%rax, %rbx
.L751:
	testq	%rbx, %rbx
	je	.L758
	movq	%rbp, %xmm2
	comisd	.LC47(%rip), %xmm2
	jbe	.L772
	leaq	.LC48(%rip), %r13
	movq	%r13, %rsi
	movq	%rbx, %rdi
	call	*FcPatternDel@GOTPCREL(%rip)
	leaq	.LC49(%rip), %rsi
	movq	%rbx, %rdi
	call	*FcPatternDel@GOTPCREL(%rip)
	movq	%rbp, %xmm0
	movq	%r13, %rsi
	movq	%rbx, %rdi
	call	*FcPatternAddDouble@GOTPCREL(%rip)
	movq	%rbp, usedfontsize(%rip)
.L755:
	movq	%rbx, %rsi
	leaq	16+dc(%rip), %rdi
	call	xloadfont
	testl	%eax, %eax
	jne	.L758
	xorpd	%xmm0, %xmm0
	comisd	usedfontsize(%rip), %xmm0
	ja	.L775
.L760:
	movq	16+dc(%rip), %xmm0
	movq	fontpattern_base(%rip), %rdi
	cvtdq2ps	%xmm0, %xmm0
	testq	%rdi, %rdi
	movq	%xmm0, %xmm0
	cvttps2dq	%xmm0, %xmm0
	movq	%xmm0, 16+win(%rip)
	je	.L763
	call	*FcPatternDestroy@GOTPCREL(%rip)
.L763:
	movq	%rbx, fontpattern_base(%rip)
	movq	$0, 104+dc(%rip)
	movq	$0, 160+dc(%rip)
	movq	$0, 216+dc(%rip)
	movq	8(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L776
	leaq	16(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
.L772:
	leaq	.LC48(%rip), %r13
	xorl	%edx, %edx
	movq	%rsp, %rcx
	movq	%r13, %rsi
	movq	%rbx, %rdi
	call	*FcPatternGetDouble@GOTPCREL(%rip)
	testl	%eax, %eax
	movsd	(%rsp), %xmm0
	jne	.L777
.L757:
	movsd	%xmm0, usedfontsize(%rip)
	movsd	%xmm0, defaultfontsize(%rip)
	jmp	.L755
.L774:
	xorl	%edx, %edx
	xorl	%esi, %esi
	call	*XftXlfdParse@GOTPCREL(%rip)
	movq	%rax, %rbx
	jmp	.L751
.L775:
	movq	48+dc(%rip), %rax
	xorl	%edx, %edx
	movq	24(%rax), %rdi
	movq	%rsp, %rcx
	movq	%r13, %rsi
	call	*FcPatternGetDouble@GOTPCREL(%rip)
	movsd	(%rsp), %xmm1
	movq	%rbp, %xmm3
	xorpd	%xmm0, %xmm0
	ucomisd	%xmm0, %xmm3
	movsd	%xmm1, usedfontsize(%rip)
	jp	.L760
	jne	.L760
	movsd	%xmm1, defaultfontsize(%rip)
	jmp	.L760
.L777:
	xorl	%edx, %edx
	movq	%rsp, %rcx
	leaq	.LC49(%rip), %rsi
	movq	%rbx, %rdi
	call	*FcPatternGetDouble@GOTPCREL(%rip)
	testl	%eax, %eax
	movsd	.LC44(%rip), %xmm0
	je	.L757
	movsd	.LC45(%rip), %xmm0
	movq	%r13, %rsi
	movq	%rbx, %rdi
	call	*FcPatternAddDouble@GOTPCREL(%rip)
	movsd	.LC45(%rip), %xmm0
	jmp	.L757
.L758:
	movq	%r12, %rsi
	leaq	.LC46(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L776:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xloadfonts, .-xloadfonts
	.section	.text.clipcopy,"ax",@progbits
	.p2align 4
	.type	clipcopy, @function
clipcopy:
	leaq	-8(%rsp), %rsp
	movq	16+xsel(%rip), %rdi
	call	*free@GOTPCREL(%rip)
	movq	8+xsel(%rip), %rdi
	movq	$0, 16+xsel(%rip)
	testq	%rdi, %rdi
	je	.L778
	call	*strdup@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L782
	movq	%rax, 16+xsel(%rip)
	movl	atom_clipboard(%rip), %edi
	xorl	%esi, %esi
	leaq	8(%rsp), %rsp
	jmp	wire_set_selection_owner
.L778:
	leaq	8(%rsp), %rsp
	ret
.L782:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC32(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	clipcopy, .-clipcopy
	.section	.text.getsel,"ax",@progbits
	.p2align 4
	.globl	getsel
	.type	getsel, @function
getsel:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-24(%rsp), %rsp
	cmpl	$-1, 28+sel(%rip)
	je	.L804
	movl	24+sel(%rip), %ebx
	movl	16+sel(%rip), %ebp
	movl	4+term(%rip), %r15d
	movl	%ebx, %edi
	subl	%ebp, %edi
	addl	$1, %edi
	leal	1(%r15), %eax
	imull	%eax, %edi
	sall	$2, %edi
	movslq	%edi, %rdi
	call	*malloc@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, (%rsp)
	je	.L785
	cmpl	%ebp, %ebx
	movq	%rax, %r14
	jl	.L787
	movslq	%ebp, %r11
	leal	-1(%r15), %eax
	movq	(%rsp), %r14
	salq	$3, %r11
	movl	%ebp, %r9d
	movl	%eax, 12(%rsp)
	jmp	.L803
.L807:
	movb	$10, (%r14)
	addq	$1, %r14
.L789:
	addl	$1, %r9d
	addq	$8, %r11
	cmpl	%r9d, %ebx
	jl	.L787
.L803:
	movl	%r9d, %edi
	call	tlinelen
	testl	%eax, %eax
	movl	%eax, %r10d
	je	.L807
	movl	4+sel(%rip), %r13d
	movq	8+term(%rip), %rax
	cmpl	$2, %r13d
	movq	(%rax,%r11), %r8
	je	.L820
	cmpl	%r9d, %ebp
	movq	%r8, %r15
	jne	.L792
	movslq	12+sel(%rip), %rdx
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	leaq	(%r8,%rax,2), %r15
.L792:
	movl	12(%rsp), %r12d
	movl	20+sel(%rip), %eax
	cmpl	%r9d, %ebx
	cmove	%eax, %r12d
.L791:
	leal	-1(%r10), %eax
	cmpl	%r12d, %eax
	jle	.L794
	movslq	%r12d, %rsi
	leaq	0(,%rsi,8), %rax
	subq	%rsi, %rax
	addq	%rax, %rax
.L795:
	addq	%rax, %r8
	cmpq	%r15, %r8
	jnb	.L796
	jmp	.L797
	.p2align 4
.L798:
	subq	$14, %r8
	cmpq	%r15, %r8
	jb	.L797
.L796:
	cmpl	$32, (%r8)
	je	.L798
	jmp	.L818
.L800:
	testb	$4, 5(%r15)
	.p2align 4,,2
	jne	.L799
	movl	(%r15), %edi
	movq	%r14, %rsi
	call	utf8encode
	addq	%rax, %r14
.L799:
	addq	$14, %r15
.L818:
	cmpq	%r15, %r8
	jnb	.L800
.L797:
	cmpl	%r9d, %ebx
	jg	.L806
	cmpl	%r10d, %r12d
	jl	.L789
.L806:
	testb	$1, 5(%r8)
	je	.L807
	cmpl	$2, %r13d
	je	.L807
	addl	$1, %r9d
	addq	$8, %r11
	cmpl	%r9d, %ebx
	jge	.L803
	.p2align 4
.L787:
	movb	$0, (%r14)
.L783:
	movq	(%rsp), %rax
	leaq	24(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L794:
	movslq	%eax, %rsi
	leaq	0(,%rsi,8), %rax
	subq	%rsi, %rax
	addq	%rax, %rax
	jmp	.L795
.L820:
	movslq	12+sel(%rip), %rdx
	movl	20+sel(%rip), %r12d
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	leaq	(%r8,%rax,2), %r15
	jmp	.L791
.L804:
	movq	$0, (%rsp)
	jmp	.L783
.L785:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC30(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	getsel, .-getsel
	.section	.text.mousesel,"ax",@progbits
	.p2align 4
	.type	mousesel, @function
mousesel:
	pushq	%rbp
	movl	%esi, %ebp
	pushq	%rbx
	movq	%rdi, %rbx
	leaq	-8(%rsp), %rsp
	movl	80(%rdi), %eax
	xorl	%edi, %edi
	andl	$-24850, %eax
	cmpl	$8, %eax
	movl	68(%rbx), %eax
	sete	%dil
	addl	$1, %edi
	subl	$2, %eax
	js	.L827
	movl	4+win(%rip), %edx
	cmpl	%edx, %eax
	leal	-1(%rdx), %ecx
	cmovge	%ecx, %eax
.L823:
	movl	%eax, %edx
	sarl	$31, %edx
	idivl	16+win(%rip)
	movl	%eax, %esi
	movl	64(%rbx), %eax
	subl	$2, %eax
	js	.L828
	movl	win(%rip), %edx
	cmpl	%edx, %eax
	leal	-1(%rdx), %ecx
	cmovge	%ecx, %eax
.L824:
	movl	%eax, %edx
	sarl	$31, %edx
	idivl	20+win(%rip)
	movl	%ebp, %ecx
	movl	%edi, %edx
	movl	%eax, %edi
	call	selextend
	testl	%ebp, %ebp
	jne	.L830
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	ret
.L827:
	xorl	%eax, %eax
	jmp	.L823
.L828:
	xorl	%eax, %eax
	jmp	.L824
.L830:
	movq	56(%rbx), %rbx
	call	getsel
	leaq	8(%rsp), %rsp
	movq	%rbx, %rsi
	popq	%rbx
	movq	%rax, %rdi
	popq	%rbp
	jmp	setsel
	.size	mousesel, .-mousesel
	.section	.text.unlikely.printsel,"ax",@progbits
.LCOLDB51:
	.section	.text.printsel,"ax",@progbits
.LHOTB51:
	.p2align 4
	.globl	printsel
	.type	printsel, @function
printsel:
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-8(%rsp), %rsp
	call	getsel
	testq	%rax, %rax
	je	.L831
	movl	iofd(%rip), %r12d
	movq	%rax, %rbp
	cmpl	$-1, %r12d
	jne	.L843
.L834:
	leaq	8(%rsp), %rsp
	popq	%rbx
	movq	%rbp, %rdi
	popq	%rbp
	popq	%r12
	popq	%r13
	jmp	*free@GOTPCREL(%rip)
.L843:
	movq	%rax, %rdi
	call	*strlen@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, %rbx
	je	.L834
	movq	%rbp, %r13
	jmp	.L837
.L844:
	addq	%rax, %r13
	subq	%rax, %rbx
	je	.L834
.L837:
	movq	%rbx, %rdx
	movq	%r13, %rsi
	movl	%r12d, %edi
	call	*write@GOTPCREL(%rip)
	testq	%rax, %rax
	jns	.L844
	jmp	.L836
.L831:
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.section	.text.unlikely.printsel
	.type	printsel.cold, @function
printsel.cold:
.L836:
	call	tprinter.part.0
	jmp	.L834
	.section	.text.printsel
	.size	printsel, .-printsel
	.section	.text.unlikely.printsel
	.size	printsel.cold, .-printsel.cold
.LCOLDE51:
	.section	.text.printsel
.LHOTE51:
	.section	.rodata.ttynew.str1.1,"aMS",@progbits,1
.LC52:
	.string	"Error opening %s:%s\n"
.LC53:
	.string	"open line '%s' failed: %s\n"
.LC54:
	.string	"openpty failed: %s\n"
.LC55:
	.string	"fork failed: %s\n"
.LC56:
	.string	"ioctl TIOCSCTTY failed: %s\n"
.LC57:
	.string	"getpwuid: %s\n"
.LC58:
	.string	"who are you?\n"
.LC59:
	.string	"SHELL"
.LC60:
	.string	"COLUMNS"
.LC61:
	.string	"LINES"
.LC62:
	.string	"TERMCAP"
.LC63:
	.string	"LOGNAME"
.LC64:
	.string	"USER"
.LC65:
	.string	"HOME"
.LC66:
	.string	"TERM"
.LC66_tmux:
	.string	"TMUX"
.LC66_tmux_pane:
	.string	"TMUX_PANE"
.LC66_term_prog:
	.string	"TERM_PROGRAM"
.LC66_term_prog_ver:
	.string	"TERM_PROGRAM_VERSION"
.LC66_sty:
	.string	"STY"
.LC66_kitty_wid:
	.string	"KITTY_WINDOW_ID"
.LC66_one:
	.string	"1"
	.section	.text.ttynew,"ax",@progbits
	.p2align 4
	.globl	ttynew
	.type	ttynew, @function
ttynew:
	pushq	%r14
	pushq	%r13
	movq	%rsi, %r13
	pushq	%r12
	pushq	%rbp
	movq	%rdi, %rbp
	pushq	%rbx
	leaq	-48(%rsp), %rsp
	testq	%rdx, %rdx
	movq	%fs:40, %r12
	movq	%r12, 40(%rsp)
	movq	%rcx, %r12
	je	.L847
	orl	$32, 76+term(%rip)
	cmpb	$45, (%rdx)
	movq	%rdx, %rbx
	jne	.L849
	cmpb	$0, 1(%rdx)
	jne	.L849
	movl	$1, iofd(%rip)
.L847:
	testq	%rbp, %rbp
	je	.L851
.L873:
	movq	%rbp, %rdi
	xorl	%eax, %eax
	movl	$2, %esi
	call	*open@GOTPCREL(%rip)
	testl	%eax, %eax
	movl	%eax, %edi
	movl	%eax, cmdfd(%rip)
	js	.L871
	xorl	%esi, %esi
	call	*dup2@GOTPCREL(%rip)
	movq	%r12, %rdi
	call	stty
	movl	cmdfd(%rip), %ebx
.L845:
	movq	40(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L872
	leaq	48(%rsp), %rsp
	movl	%ebx, %eax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
.L849:
	xorl	%eax, %eax
	movl	$438, %edx
	movl	$65, %esi
	movq	%rbx, %rdi
	call	*open@GOTPCREL(%rip)
	testl	%eax, %eax
	movl	%eax, iofd(%rip)
	jns	.L847
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	stderr(%rip), %rdi
	movq	%rax, %rcx
	movq	%rbx, %rdx
	xorl	%eax, %eax
	leaq	.LC52(%rip), %rsi
	call	*fprintf@GOTPCREL(%rip)
	testq	%rbp, %rbp
	jne	.L873
	.p2align 4
.L851:
	xorl	%r8d, %r8d
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	leaq	12(%rsp), %rsi
	leaq	8(%rsp), %rdi
	call	*openpty@GOTPCREL(%rip)
	testl	%eax, %eax
	js	.L874
	call	*fork@GOTPCREL(%rip)
	cmpl	$-1, %eax
	movl	%eax, pid(%rip)
	je	.L855
	testl	%eax, %eax
	jne	.L875
	movl	iofd(%rip), %edi
	call	*close@GOTPCREL(%rip)
	movl	8(%rsp), %edi
	call	*close@GOTPCREL(%rip)
	call	*setsid@GOTPCREL(%rip)
	movl	12(%rsp), %edi
	xorl	%esi, %esi
	call	*dup2@GOTPCREL(%rip)
	movl	12(%rsp), %edi
	movl	$1, %esi
	call	*dup2@GOTPCREL(%rip)
	movl	12(%rsp), %edi
	movl	$2, %esi
	call	*dup2@GOTPCREL(%rip)
	movl	12(%rsp), %edi
	xorl	%edx, %edx
	xorl	%eax, %eax
	movl	$21518, %esi
	call	*ioctl@GOTPCREL(%rip)
	testl	%eax, %eax
	js	.L876
	movl	12(%rsp), %edi
	cmpl	$2, %edi
	jg	.L877
.L859:
	call	*__errno_location@GOTPCREL(%rip)
	movl	$0, (%rax)
	movq	%rax, %rbp
	call	*getuid@GOTPCREL(%rip)
	movl	%eax, %edi
	call	*getpwuid@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, %rbx
	je	.L878
	leaq	.LC59(%rip), %r14
	movq	%r14, %rdi
	call	*getenv@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, %rbp
	je	.L879
.L862:
	testq	%r12, %r12
	je	.L863
	movq	(%r12), %r13
.L864:
	leaq	.LC60(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	leaq	.LC61(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	leaq	.LC62(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	leaq	.LC66_tmux(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	leaq	.LC66_tmux_pane(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	leaq	.LC66_term_prog(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	leaq	.LC66_term_prog_ver(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	leaq	.LC66_sty(%rip), %rdi
	call	*unsetenv@GOTPCREL(%rip)
	movl	$1, %edx
	leaq	.LC66_one(%rip), %rsi
	leaq	.LC66_kitty_wid(%rip), %rdi
	call	*setenv@GOTPCREL(%rip)
	movq	(%rbx), %rsi
	movl	$1, %edx
	leaq	.LC63(%rip), %rdi
	call	*setenv@GOTPCREL(%rip)
	movq	(%rbx), %rsi
	movl	$1, %edx
	leaq	.LC64(%rip), %rdi
	call	*setenv@GOTPCREL(%rip)
	movl	$1, %edx
	movq	%rbp, %rsi
	movq	%r14, %rdi
	call	*setenv@GOTPCREL(%rip)
	movq	32(%rbx), %rsi
	movl	$1, %edx
	leaq	.LC65(%rip), %rdi
	call	*setenv@GOTPCREL(%rip)
	movq	termname(%rip), %rsi
	movl	$1, %edx
	leaq	.LC66(%rip), %rdi
	call	*setenv@GOTPCREL(%rip)
	xorl	%esi, %esi
	movl	$17, %edi
	call	*__sysv_signal@GOTPCREL(%rip)
	xorl	%esi, %esi
	movl	$1, %edi
	call	*__sysv_signal@GOTPCREL(%rip)
	xorl	%esi, %esi
	movl	$2, %edi
	call	*__sysv_signal@GOTPCREL(%rip)
	xorl	%esi, %esi
	movl	$3, %edi
	call	*__sysv_signal@GOTPCREL(%rip)
	xorl	%esi, %esi
	movl	$15, %edi
	call	*__sysv_signal@GOTPCREL(%rip)
	xorl	%esi, %esi
	movl	$14, %edi
	call	*__sysv_signal@GOTPCREL(%rip)
	movq	%r13, %rdi
	movq	%r12, %rsi
	call	*execvp@GOTPCREL(%rip)
	movl	$1, %edi
	call	*_exit@GOTPCREL(%rip)
.L875:
	movl	12(%rsp), %edi
	call	*close@GOTPCREL(%rip)
	movl	8(%rsp), %ebx
	leaq	sigchld(%rip), %rsi
	movl	$17, %edi
	movl	%ebx, cmdfd(%rip)
	call	*__sysv_signal@GOTPCREL(%rip)
	jmp	.L845
.L878:
	movl	0(%rbp), %edi
	testl	%edi, %edi
	je	.L861
	.p2align 4,,6
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC57(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L861:
	leaq	.LC58(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L863:
	movq	scroll(%rip), %r13
	movq	utmp(%rip), %rax
	testq	%r13, %r13
	je	.L865
	testq	%rax, %rax
	cmove	%rbp, %rax
.L866:
	movq	%r13, 16(%rsp)
	movq	%rax, 24(%rsp)
	movq	$0, 32(%rsp)
	leaq	16(%rsp), %r12
	jmp	.L864
.L879:
	movq	40(%rbx), %rbp
	cmpb	$0, 0(%rbp)
	cmove	%r13, %rbp
	jmp	.L862
.L876:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC56(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L877:
	call	*close@GOTPCREL(%rip)
	jmp	.L859
.L865:
	testq	%rax, %rax
	movq	%rbp, %r13
	.p2align 4,,2
	je	.L866
	movq	%rax, %r13
	xorl	%eax, %eax
	jmp	.L866
.L871:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rdx
	movq	%rbp, %rsi
	leaq	.LC53(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L872:
	call	*__stack_chk_fail@GOTPCREL(%rip)
.L874:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC54(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L855:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC55(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	ttynew, .-ttynew
	.section	.rodata.ttyresize.str1.1,"aMS",@progbits,1
.LC67:
	.string	"Couldn't set window size: %s\n"
	.section	.text.ttyresize,"ax",@progbits
	.p2align 4
	.globl	ttyresize
	.type	ttyresize, @function
ttyresize:
	movzwl	%si, %esi
	leaq	-24(%rsp), %rsp
	movzwl	%di, %edi
	salq	$16, %rsi
	movq	%fs:40, %rax
	movq	%rax, 8(%rsp)
	xorl	%eax, %eax
	orq	%rdi, %rsi
	movzwl	4+term(%rip), %eax
	salq	$16, %rsi
	orq	%rax, %rsi
	movzwl	term(%rip), %eax
	salq	$16, %rsi
	orq	%rax, %rsi
	movl	cmdfd(%rip), %edi
	movq	%rsi, (%rsp)
	xorl	%eax, %eax
	movq	%rsp, %rdx
	movl	$21524, %esi
	call	*ioctl@GOTPCREL(%rip)
	testl	%eax, %eax
	js	.L884
.L880:
	movq	8(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L885
	leaq	24(%rsp), %rsp
	.p2align 4,,2
	ret
.L884:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	stderr(%rip), %rdi
	movq	%rax, %rdx
	leaq	.LC67(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	jmp	.L880
.L885:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	ttyresize, .-ttyresize
	.section	.text.ttyhangup,"ax",@progbits
	.p2align 4
	.globl	ttyhangup
	.type	ttyhangup, @function
ttyhangup:
	movl	pid(%rip), %edi
	movl	$1, %esi
	jmp	*kill@GOTPCREL(%rip)
	.size	ttyhangup, .-ttyhangup
	.section	.text.tattrset,"ax",@progbits
	.p2align 4
	.globl	tattrset
	.type	tattrset, @function
tattrset:
	movl	term(%rip), %eax
	movl	%edi, %ecx
	cmpl	$1, %eax
	jle	.L895
	movl	4+term(%rip), %edx
	movq	8+term(%rip), %rdi
	subl	$2, %eax
	movl	%eax, %eax
	leal	-2(%rdx), %esi
	leaq	8(%rdi,%rax,8), %r9
	leaq	0(,%rsi,8), %rax
	subq	%rsi, %rax
	addq	%rax, %rax
.L889:
	cmpl	$1, %edx
	jle	.L899
	leaq	18(%rax), %r8
.L891:
	movq	(%rdi), %rsi
	leaq	4(%rsi), %rdx
	addq	%r8, %rsi
	jmp	.L890
	.p2align 4
.L901:
	addq	$14, %rdx
	cmpq	%rsi, %rdx
	je	.L900
.L890:
	movzwl	(%rdx), %eax
	andl	%ecx, %eax
	je	.L901
	movl	$1, %eax
	ret
.L900:
	addq	$8, %rdi
	cmpq	%r9, %rdi
	jne	.L891
	ret
.L899:
	addq	$8, %rdi
	cmpq	%r9, %rdi
	jne	.L889
.L895:
	xorl	%eax, %eax
	.p2align 4,,3
	ret
	.size	tattrset, .-tattrset
	.section	.text.tsetdirtattr,"ax",@progbits
	.p2align 4
	.globl	tsetdirtattr
	.type	tsetdirtattr, @function
tsetdirtattr:
	xorl	%r9d, %r9d
	cmpl	$1, term(%rip)
	movl	%edi, %r8d
	leaq	term(%rip), %r10
	jle	.L912
	.p2align 4
.L903:
	movl	4+term(%rip), %edx
	cmpl	$1, %edx
	jle	.L906
	movq	8+term(%rip), %rax
	leal	-2(%rdx), %esi
	movq	(%rax,%r9,8), %rcx
	leaq	0(,%rsi,8), %rdx
	subq	%rsi, %rdx
	leaq	4(%rcx), %rax
	leaq	18(%rcx,%rdx,2), %rcx
	jmp	.L907
	.p2align 5
.L905:
	addq	$14, %rax
	cmpq	%rcx, %rax
	je	.L906
.L907:
	movzwl	(%rax), %edx
	testl	%r8d, %edx
	je	.L905
	movl	%r9d, %edi
	movl	%r9d, %esi
	call	tsetdirt
.L906:
	movl	(%r10), %eax
	addq	$1, %r9
	subl	$1, %eax
	cmpl	%r9d, %eax
	jg	.L903
	ret
.L912:
	ret
	.size	tsetdirtattr, .-tsetdirtattr
	.section	.rodata.tresize.str1.8,"aMS",@progbits,1
	.align 8
.LC68:
	.string	"tresize: error resizing to %dx%d\n"
	.section	.text.tresize,"ax",@progbits
	.p2align 4
	.globl	tresize
	.type	tresize, @function
tresize:
	pushq	%r15
	movl	%esi, %r10d
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-56(%rsp), %rsp
	movl	term(%rip), %eax
	movl	4+term(%rip), %ecx
	cmpl	%esi, %eax
	movl	%eax, 16(%rsp)
	cmovg	%esi, %eax
	cmpl	%edi, %ecx
	movl	%eax, 4(%rsp)
	movl	%edi, %eax
	cmovle	%ecx, %eax
	testl	%edi, %edi
	movl	%edi, (%rsp)
	movl	%ecx, 20(%rsp)
	movl	%eax, 44(%rsp)
	jle	.L914
	testl	%esi, %esi
	jle	.L914
	xorl	%r12d, %r12d
	movslq	%esi, %rbx
	leaq	0(,%rbx,8), %rbp
	movl	%esi, %r13d
	movl	52+term(%rip), %eax
	cmpl	%esi, %eax
	jl	.L921
	# Slide surviving row pointers up by (term.c.y - row + 1)
	subl	%esi, %eax
	addl	$1, %eax
	movslq	%eax, %r12
	salq	$3, %r12
	movq	8+term(%rip), %rdi
	leaq	(%rdi,%r12), %rsi
	movq	%rbp, %rdx
	movl	%r13d, 8(%rsp)
	call	*memmove@GOTPCREL(%rip)
	movq	16+term(%rip), %rdi
	leaq	(%rdi,%r12), %rsi
	movq	%rbp, %rdx
	call	*memmove@GOTPCREL(%rip)
	movl	8(%rsp), %r13d
.L921:
	movl	%r13d, 8(%rsp)
	movq	8+term(%rip), %rdi
	movq	%rbp, %rsi
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L918
	movq	%rax, 8+term(%rip)
	movq	16+term(%rip), %rdi
	movq	%rbp, %rsi
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L918
	movq	%rax, 16+term(%rip)
	movq	24+term(%rip), %rdi
	leaq	0(,%rbx,4), %rsi
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L918
	movq	%rax, 24+term(%rip)
	movslq	(%rsp), %r15
	movq	96+term(%rip), %rdi
	leaq	0(,%r15,4), %r14
	movq	%r14, %rsi
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L918
	movq	%rax, 96+term(%rip)
	movq	%r14, 24(%rsp)

	# Single-Chunk 2D Contiguous Pool: 2 * row * col * 14 bytes
	imulq	$14, %r15, %rbp         # %rbp = new row_bytes (col * 14)
	movq	%rbx, %r13
	imulq	%rbp, %r13              # %r13 = half_bytes (row * col * 14)
	leaq	(%r13,%r13), %rdi       # total = 2 * half_bytes
	call	xmalloc
	movq	%rax, %r12              # %r12 = new_pool

	# Copy surviving rows (0 .. minrow - 1) if any
	movl	4(%rsp), %eax           # minrow
	testl	%eax, %eax
	jle	.Lpool_assign
	movl	44(%rsp), %eax          # mincol
	testl	%eax, %eax
	jle	.Lpool_assign
	cltq
	imulq	$14, %rax, %r15         # %r15 = copy_bytes (mincol * 14)
	xorl	%r14d, %r14d            # row index i = 0
	movq	%r12, 32(%rsp)          # dst_line = new_pool
	leaq	(%r12,%r13), %rax
	movq	%rax, 40(%rsp)          # dst_alt = new_pool + half_bytes
	.p2align 4
.Lpool_copy_loop:
	movq	8+term(%rip), %rax
	movq	(%rax,%r14,8), %rsi
	movq	32(%rsp), %rdi
	movq	%r15, %rdx
	call	*memcpy@GOTPCREL(%rip)
	movq	16+term(%rip), %rax
	movq	(%rax,%r14,8), %rsi
	movq	40(%rsp), %rdi
	movq	%r15, %rdx
	call	*memcpy@GOTPCREL(%rip)
	addq	%rbp, 32(%rsp)
	addq	%rbp, 40(%rsp)
	incq	%r14
	cmpl	4(%rsp), %r14d
	jl	.Lpool_copy_loop

.Lpool_assign:
	# Assign all row pointers (0 .. row - 1) into new_pool
	xorl	%eax, %eax
	movq	%r12, %rdx              # line ptr
	leaq	(%r12,%r13), %rcx       # alt ptr
	movq	8+term(%rip), %rdi
	movq	16+term(%rip), %rsi
	.p2align 4
.Lpool_assign_loop:
	movq	%rdx, (%rdi,%rax,8)
	movq	%rcx, (%rsi,%rax,8)
	addq	%rbp, %rdx
	addq	%rbp, %rcx
	incq	%rax
	cmpq	%rbx, %rax
	jl	.Lpool_assign_loop

	# Free old contiguous pool if present
	movq	term_pool(%rip), %rdi
	testq	%rdi, %rdi
	je	.Lpool_save
	call	*free@GOTPCREL(%rip)
.Lpool_save:
	movq	%r12, term_pool(%rip)
	movl	8(%rsp), %r10d          # restore %r10d = row
	movq	24(%rsp), %r14          # restore %r14 = col * 4
	leaq	term(%rip), %r12        # restore %r12 = &term
.L931:
	leal	-1(%r10), %ecx
	movl	4+term(%rip), %eax
	movl	%ecx, 8(%rsp)
	movl	(%rsp), %ecx
	cmpl	%ecx, %eax
	jl	.L984
.L927:
	movl	(%rsp), %ebx
	movl	8(%rsp), %eax
	movl	52+term(%rip), %esi
	movl	48+term(%rip), %edi
	movl	%ebx, 4+term(%rip)
	movl	%eax, 72+term(%rip)
	movl	%r10d, term(%rip)
	movl	$0, 68+term(%rip)
	call	tmoveto
	cmpl	%ebx, 20(%rsp)
	movl	4(%rsp), %ecx
	setl	%dl
	testl	%ecx, %ecx
	setg	%al
	andl	%eax, %edx
	movq	32+term(%rip), %rdi
	movl	40+term(%rip), %esi
	movq	48+term(%rip), %xmm0
	movzbl	56+term(%rip), %r8d
	movl	%edx, %r15d
	movzwl	44+term(%rip), %r14d
	testb	%r15b, %r15b
	movw	%r14w, 24(%rsp)
	movl	$2, %ebx
	leaq	32+term(%rip), %rbp
	leaq	c.6(%rip), %r13
	movdqa	%xmm0, %xmm1
	movl	%esi, 20(%rsp)
	movb	%r8b, 40(%rsp)
	movq	%rdi, 32(%rsp)
	movl	%r10d, %r14d
	jne	.L985
.L937:
	cmpl	%r14d, 16(%rsp)
	jl	.L986
.L938:
	movq	8+term(%rip), %rax
	movq	16+term(%rip), %rdx
	movq	%rax, 16+term(%rip)
	movl	(%r12), %eax
	xorl	$4, 76+term(%rip)
	xorl	%ecx, %ecx
	testl	%eax, %eax
	movq	%rdx, 8+term(%rip)
	leal	-1(%rax), %edx
	jg	.L939
	movl	%edx, %ecx
	xorl	%edx, %edx
.L939:
	movslq	%ecx, %rdi
	subl	%ecx, %edx
	movq	24+term(%rip), %rsi
	addq	%rdi, %rdx
	leaq	4(%rsi,%rdx,4), %rdx
	leaq	(%rsi,%rdi,4), %rax
	movq	%rdx, %rcx
	subq	%rax, %rcx
	andl	$4, %ecx
	je	.L940
	movl	$1, (%rax)
	addq	$4, %rax
	cmpq	%rdx, %rax
	je	.L976
	.p2align 5
	.p2align 4
.L940:
	movl	$1, (%rax)
	movl	$1, 4(%rax)
	addq	$8, %rax
	cmpq	%rdx, %rax
	jne	.L940
.L976:
	movzbl	76+term(%rip), %eax
	shrb	$2, %al
	andl	$1, %eax
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	0(%r13,%rdx,4), %rax
	movdqu	(%rax), %xmm0
	movl	20(%rax), %esi
	movdqa	%xmm0, 0(%rbp)
	movl	16(%rax), %edi
	movdqu	12(%rax), %xmm0
	movdqu	%xmm0, 44+term(%rip)
	call	tmoveto
	cmpl	$1, %ebx
	jne	.L945
	movl	20(%rsp), %esi
	movzbl	40(%rsp), %r8d
	movq	32(%rsp), %rdi
	movzwl	24(%rsp), %r14d
	movw	%r14w, 44+term(%rip)
	movq	%rdi, 32+term(%rip)
	movl	%esi, 40+term(%rip)
	movq	%xmm1, 48+term(%rip)
	movb	%r8b, 56+term(%rip)
	leaq	56(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L945:
	testb	%r15b, %r15b
	movl	$1, %ebx
	je	.L937
.L985:
	movl	4(%rsp), %eax
	movl	44(%rsp), %edi
	leal	-1(%rax), %ecx
	movl	(%rsp), %eax
	xorl	%esi, %esi
	leal	-1(%rax), %edx
	call	tclearregion
	cmpl	%r14d, 16(%rsp)
	jge	.L938
.L986:
	movl	(%rsp), %eax
	movl	8(%rsp), %ecx
	movl	4(%rsp), %esi
	leal	-1(%rax), %edx
	xorl	%edi, %edi
	call	tclearregion
	jmp	.L938
.L984:
	movq	96+term(%rip), %rdx
	movslq	%eax, %rsi
	leaq	(%rdx,%rsi,4), %rdi
	movl	(%rsp), %edx
	xorl	%esi, %esi
	subl	%eax, %edx
	movslq	%edx, %rdx
	salq	$2, %rdx
	movl	%r10d, 24(%rsp)
	call	*memset@GOTPCREL(%rip)
	movq	%rax, %rdi
	movq	96+term(%rip), %rdx
	movl	24(%rsp), %r10d
	jmp	.L934
	.p2align 4
.L987:
	movl	(%rdi), %eax
	testl	%eax, %eax
	jne	.L933
.L934:
	subq	$4, %rdi
	cmpq	%rdi, %rdx
	jb	.L987
.L933:
	movl	tabspaces(%rip), %eax
	addq	%r14, %rdx
	leaq	(%rdi,%rax,4), %rax
	cmpq	%rdx, %rax
	jnb	.L927
	.p2align 5
	.p2align 4
.L935:
	movl	$1, (%rax)
	movl	tabspaces(%rip), %ecx
	leaq	(%rax,%rcx,4), %rax
	cmpq	%rdx, %rax
	jb	.L935
	jmp	.L927
.L914:
	movl	(%rsp), %edx
	movq	stderr(%rip), %rdi
	leaq	56(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	movl	%r10d, %ecx
	leaq	.LC68(%rip), %rsi
	xorl	%eax, %eax
	popq	%r15
	jmp	*fprintf@GOTPCREL(%rip)
.L918:
	call	xrealloc.part.0
	.size	tresize, .-tresize
	.section	.text.tnew,"ax",@progbits
	.p2align 4
	.globl	tnew
	.type	tnew, @function
tnew:
	leaq	-8(%rsp), %rsp
	movl	%edi, %edx
	xorl	%eax, %eax
	leaq	term(%rip), %rdi
	movl	$14, %ecx
	rep stosq
	movl	defaultfg(%rip), %eax
	movl	%edx, %edi
	movl	%eax, 38+term(%rip)
	movl	defaultbg(%rip), %eax
	movl	%eax, 42+term(%rip)
	call	tresize
	leaq	8(%rsp), %rsp
	jmp	treset
	.size	tnew, .-tnew
	.section	.text.cresize,"ax",@progbits
	.p2align 4
	.type	cresize, @function
cresize:
	pushq	%rbx
	leaq	-16(%rsp), %rsp
	testl	%edi, %edi
	jne	.L991
	testl	%esi, %esi
	movl	8+win(%rip), %edi
	jne	.L993
.L998:
	movl	12+win(%rip), %esi
.L994:
	subl	$4, %esi
	movl	%esi, %edx
	movl	%esi, %eax
	sarl	$31, %edx
	idivl	16+win(%rip)
	movq	.LC69(%rip), %xmm1
	movl	%eax, %esi
	leal	-4(%rdi), %eax
	movl	%eax, %edx
	sarl	$31, %edx
	idivl	20+win(%rip)
	movd	%esi, %xmm0
	pinsrd	$1, %eax, %xmm0
	pmaxsd	%xmm1, %xmm0
	pextrd	$1, %xmm0, %ebx
	movd	%xmm0, %esi
	movl	%ebx, %edi
	movq	%xmm0, 8(%rsp)
	call	tresize
	movq	16+win(%rip), %xmm1
	movq	8(%rsp), %xmm0
	movq	24+xw(%rip), %rsi
	pmulld	%xmm1, %xmm0
	movq	xw(%rip), %rdi
	pshufd	$225, %xmm0, %xmm0
	movq	%xmm0, win(%rip)
	testq	%rsi, %rsi
	je	.Lcresize_new_pixmap
	cmpq	16+xw(%rip), %rsi
	je	.Lcresize_new_pixmap
	call	*XFreePixmap@GOTPCREL(%rip)
.Lcresize_new_pixmap:
	movq	xw(%rip), %rdi
	movslq	240+xw(%rip), %rax
	shlq	$7, %rax
	addq	232(%rdi), %rax
	movl	56(%rax), %r8d
	movq	16+xw(%rip), %rsi
	movl	8+win(%rip), %edx
	movl	12+win(%rip), %ecx
	call	*XCreatePixmap@GOTPCREL(%rip)
	movq	%rax, 24+xw(%rip)
	movq	112+xw(%rip), %rdi
	movq	%rax, %rsi
	call	*XftDrawChange@GOTPCREL(%rip)
	movl	12+win(%rip), %ecx
	movl	8+win(%rip), %edx
	xorl	%esi, %esi
	xorl	%edi, %edi
	call	xclear
	movb	$1, force_full_blit(%rip)
	movq	32+xw(%rip), %rdi
	movslq	%ebx, %rsi
	salq	$4, %rsi
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L997
	movl	4+win(%rip), %esi
	movl	win(%rip), %edi
	movq	%rax, 32+xw(%rip)
	leaq	16(%rsp), %rsp
	popq	%rbx
	jmp	ttyresize
.L991:
	testl	%esi, %esi
	movl	%edi, 8+win(%rip)
	je	.L998
.L993:
	movl	%esi, 12+win(%rip)
	jmp	.L994
.L997:
	call	xrealloc.part.0
	.size	cresize, .-cresize
	.section	.text.resize,"ax",@progbits
	.p2align 4
	.type	resize, @function
resize:
	movl	56(%rdi), %eax
	movl	60(%rdi), %esi
	cmpl	8+win(%rip), %eax
	jne	.L1000
	cmpl	%esi, 12+win(%rip)
	je	.L999
.L1000:
	movl	%eax, %edi
	jmp	cresize
.L999:
	ret
	.size	resize, .-resize
	.section	.text.xclipcopy,"ax",@progbits
	.p2align 4
	.globl	xclipcopy
	.type	xclipcopy, @function
xclipcopy:
	xorl	%edi, %edi
	jmp	clipcopy
	.size	xclipcopy, .-xclipcopy
	.section	.text.xsetsel,"ax",@progbits
	.p2align 4
	.globl	xsetsel
	.type	xsetsel, @function
xsetsel:
	xorl	%esi, %esi
	jmp	setsel
	.size	xsetsel, .-xsetsel
	.section	.rodata.xloadcols.str1.8,"aMS",@progbits,1
	.align 8
.LC70:
	.string	"could not allocate color '%s'\n"
	.section	.rodata.xloadcols.str1.1,"aMS",@progbits,1
.LC71:
	.string	"could not allocate color %d\n"
	.section	.text.xloadcols,"ax",@progbits
	.p2align 4
	.globl	xloadcols
	.type	xloadcols, @function
xloadcols:
	pushq	%r12
	movl	loaded.2(%rip), %eax
	pushq	%rbp
	testl	%eax, %eax
	pushq	%rbx
	je	.L1005
	movq	8+dc(%rip), %rdx
	movq	dc(%rip), %rbx
	movq	%rdx, %rax
	salq	$4, %rax
	addq	%rbx, %rax
	cmpq	%rax, %rbx
	jnb	.L1006
	leaq	xw(%rip), %r12
	leaq	dc(%rip), %rbp
	.p2align 4
.L1007:
	movq	8+xw(%rip), %rdx
	movq	(%r12), %rdi
	movq	120+xw(%rip), %rsi
	movq	%rbx, %rcx
	call	*XftColorFree@GOTPCREL(%rip)
	movq	8+dc(%rip), %rdx
	addq	$16, %rbx
	movq	%rdx, %rax
	salq	$4, %rax
	addq	0(%rbp), %rax
	cmpq	%rax, %rbx
	jb	.L1007
.L1006:
	testq	%rdx, %rdx
	je	.L1013
.L1009:
	xorl	%ebx, %ebx
	leaq	dc(%rip), %rbp
	jmp	.L1012
.L1010:
	addq	$1, %rbx
	cmpq	8+dc(%rip), %rbx
	jnb	.L1013
.L1012:
	movq	%rbx, %rdx
	salq	$4, %rdx
	addq	0(%rbp), %rdx
	xorl	%esi, %esi
	movl	%ebx, %edi
	call	xloadcolor
	testl	%eax, %eax
	movl	%ebx, %r12d
	jne	.L1010
	movslq	%ebx, %rbx
	leaq	colorname(%rip), %rax
	movq	(%rax,%rbx,8), %rsi
	testq	%rsi, %rsi
	je	.L1011
	leaq	.LC70(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L1013:
	popq	%rbx
	popq	%rbp
	movl	$1, loaded.2(%rip)
	popq	%r12
	ret
.L1005:
	movl	$4160, %edi
	movq	$260, 8+dc(%rip)
	call	*malloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L1018
	movq	%rax, dc(%rip)
	jmp	.L1009
.L1011:
	movl	%r12d, %esi
	leaq	.LC71(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L1018:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC30(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	xloadcols, .-xloadcols
	.section	.text.xgetcolor,"ax",@progbits
	.p2align 4
	.globl	xgetcolor
	.type	xgetcolor, @function
xgetcolor:
	testl	%edi, %edi
	movl	$1, %r8d
	js	.L1019
	movq	8+dc(%rip), %rax
	movslq	%edi, %rdi
	subq	$1, %rax
	cmpq	%rdi, %rax
	jb	.L1019
	movq	dc(%rip), %rax
	salq	$4, %rdi
	movzbl	9(%rax,%rdi), %eax
	xorl	%r8d, %r8d
	movb	%al, (%rsi)
	movq	dc(%rip), %rax
	movzbl	11(%rax,%rdi), %eax
	movb	%al, (%rdx)
	movq	dc(%rip), %rax
	movzbl	13(%rax,%rdi), %eax
	movb	%al, (%rcx)
.L1019:
	movl	%r8d, %eax
	ret
	.size	xgetcolor, .-xgetcolor
	.section	.text.xsetcolorname,"ax",@progbits
	.p2align 4
	.globl	xsetcolorname
	.type	xsetcolorname, @function
xsetcolorname:
	pushq	%rbx
	leaq	-32(%rsp), %rsp
	movq	%fs:40, %rax
	movq	%rax, 24(%rsp)
	xorl	%eax, %eax
	testl	%edi, %edi
	js	.L1026
	movq	8+dc(%rip), %rax
	movslq	%edi, %rbx
	subq	$1, %rax
	cmpq	%rbx, %rax
	jnb	.L1032
.L1026:
	movl	$1, %eax
.L1023:
	movq	24(%rsp), %rdx
	subq	%fs:40, %rdx
	jne	.L1033
	leaq	32(%rsp), %rsp
	popq	%rbx
	ret
.L1032:
	movq	%rsp, %rdx
	call	xloadcolor
	testl	%eax, %eax
	je	.L1026
	movq	dc(%rip), %rcx
	salq	$4, %rbx
	movq	8+xw(%rip), %rdx
	movq	120+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	addq	%rbx, %rcx
	call	*XftColorFree@GOTPCREL(%rip)
	movq	dc(%rip), %rax
	movdqa	(%rsp), %xmm0
	movdqu	%xmm0, (%rax,%rbx)
	xorl	%eax, %eax
	jmp	.L1023
.L1033:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xsetcolorname, .-xsetcolorname
	.section	.text.xdrawcursor,"ax",@progbits
	.p2align 4
	.globl	xdrawcursor
	.type	xdrawcursor, @function
xdrawcursor:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	movl	%edx, %r12d
	pushq	%rbp
	movl	%edi, %ebp
	pushq	%rbx
	movl	%edx, %edi
	leaq	-104(%rsp), %rsp
	movl	160(%rsp), %eax
	movq	%fs:40, %r13
	movq	%r13, 88(%rsp)
	movl	%ecx, %r13d
	movl	%esi, %ebx
	movl	%eax, 28(%rsp)
	movl	%ecx, %esi
	movzwl	164(%rsp), %eax
	movw	%ax, 26(%rsp)
	call	selected
	movzbl	%al, %eax
	leaq	64(%rsp), %r14
	leaq	48(%rsp), %r15
	sall	$5, %eax
	xorw	180(%rsp), %ax
	movw	%ax, 180(%rsp)
	movq	176(%rsp), %rax
	movl	%r13d, %r8d
	movq	%rax, 48(%rsp)
	movq	182(%rsp), %rax
	movl	%r12d, %ecx
	movl	$1, %edx
	movq	%r15, %rsi
	movq	%r14, %rdi
	movq	%rax, 54(%rsp)
	call	xmakeglyphfontspecs
	movl	%eax, %esi
	movq	48(%rsp), %rax
	movl	%r13d, %ecx
	movq	%rax, (%rsp)
	movq	54(%rsp), %rax
	movl	%r12d, %edx
	movq	%rax, 6(%rsp)
	movq	%r14, %rdi
	call	xdrawglyphfontspecs
	movl	24+win(%rip), %r8d
	testb	$-128, %r8b
	jne	.L1034
	movzwl	26(%rsp), %r9d
	movl	%ebx, %esi
	movl	%ebp, %edi
	call	selected
	andw	$653, %r9w
	testb	$32, %r8b
	movq	dc(%rip), %rcx
	je	.L1036
	orl	$32, %r9d
	testl	%eax, %eax
	movl	defaultfg(%rip), %esi
	movl	defaultcs(%rip), %edx
	jne	.L1049
	movdqu	4112(%rcx), %xmm0
	movdqa	%xmm0, 48(%rsp)
.L1038:
	andl	$2, %r8d
	je	.L1041
.L1052:
	movl	28+win(%rip), %eax
	cmpl	$6, %eax
	jg	.L1042
	cmpl	$4, %eax
	jg	.L1043
	cmpl	$2, %eax
	jle	.L1044
	movl	20+win(%rip), %r8d
	leal	1(%rbx), %ecx
	imull	%r8d, %ebp
	imull	16+win(%rip), %ecx
	movq	112+xw(%rip), %rdi
	leal	2(%rbp), %edx
	movl	$2, %r9d
	movq	%r15, %rsi
	call	*XftDrawRect@GOTPCREL(%rip)
	.p2align 4
.L1034:
	movq	88(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1050
	leaq	104(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1036:
	testl	%eax, %eax
	jne	.L1051
	movl	defaultcs(%rip), %eax
	movl	defaultbg(%rip), %edx
	movq	%rax, %rsi
	salq	$4, %rax
.L1040:
	movdqu	(%rcx,%rax), %xmm0
	andl	$2, %r8d
	movdqa	%xmm0, 48(%rsp)
	jne	.L1052
.L1041:
	movl	20+win(%rip), %eax
	movl	16+win(%rip), %ecx
	movl	%eax, %edx
	imull	%ebx, %ecx
	imull	%ebp, %edx
	movq	112+xw(%rip), %rdi
	addl	$2, %ecx
	addl	$2, %edx
	leal	-1(%rax), %r8d
	movq	%r15, %rsi
	movl	$1, %r9d
	call	*XftDrawRect@GOTPCREL(%rip)
	movl	16+win(%rip), %eax
	movl	20+win(%rip), %edx
	movl	%eax, %ecx
	imull	%ebx, %ecx
	imull	%ebp, %edx
	movq	112+xw(%rip), %rdi
	addl	$2, %ecx
	addl	$2, %edx
	leal	-1(%rax), %r9d
	movq	%r15, %rsi
	movl	$1, %r8d
	call	*XftDrawRect@GOTPCREL(%rip)
	movl	16+win(%rip), %eax
	leal	1(%rbp), %edx
	movl	%eax, %ecx
	imull	%ebx, %ecx
	imull	20+win(%rip), %edx
	movq	112+xw(%rip), %rdi
	addl	$2, %ecx
	addl	$1, %edx
	leal	-1(%rax), %r9d
	movq	%r15, %rsi
	movl	$1, %r8d
	call	*XftDrawRect@GOTPCREL(%rip)
	leal	1(%rbx), %ecx
	movl	20+win(%rip), %r8d
	movl	16+win(%rip), %ebx
	imull	%r8d, %ebp
	imull	%ecx, %ebx
	movq	112+xw(%rip), %rdi
	leal	2(%rbp), %edx
	leal	1(%rbx), %ecx
	movl	$1, %r9d
	movq	%r15, %rsi
	call	*XftDrawRect@GOTPCREL(%rip)
	jmp	.L1034
.L1049:
	salq	$4, %rdx
	movdqu	(%rcx,%rdx), %xmm0
	movl	$257, %edx
	movdqa	%xmm0, 48(%rsp)
	jmp	.L1038
.L1051:
	movl	defaultfg(%rip), %edx
	movl	$4112, %eax
	movl	$257, %esi
	jmp	.L1040
.L1042:
	cmpl	$7, %eax
	jne	.L1034
	movl	$9731, 28(%rsp)
.L1046:
	movl	28(%rsp), %eax
	movl	%edx, 38(%rsp)
	movl	%esi, 42(%rsp)
	movl	%ebp, %ecx
	leaq	32(%rsp), %rsi
	movq	%r14, %rdi
	movl	%ebx, %r8d
	movl	$1, %edx
	movl	%eax, 32(%rsp)
	movw	%r9w, 36(%rsp)
	call	xmakeglyphfontspecs
	movl	%eax, %esi
	movq	32(%rsp), %rax
	movl	%ebx, %ecx
	movq	%rax, (%rsp)
	movq	38(%rsp), %rax
	movl	%ebp, %edx
	movq	%rax, 6(%rsp)
	movq	%r14, %rdi
	call	xdrawglyphfontspecs
	jmp	.L1034
.L1044:
	testl	%eax, %eax
	jns	.L1046
	.p2align 4,,9
	jmp	.L1034
.L1043:
	movl	16+win(%rip), %r9d
	imull	20+win(%rip), %ebp
	imull	%r9d, %ebx
	movq	112+xw(%rip), %rdi
	leal	2(%rbp), %edx
	leal	2(%rbx), %ecx
	movl	$2, %r8d
	movq	%r15, %rsi
	call	*XftDrawRect@GOTPCREL(%rip)
	jmp	.L1034
.L1050:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	xdrawcursor, .-xdrawcursor
	.section	.text.wire_send_buf,"ax",@progbits
	.p2align 4
	.type	wire_send_buf, @function
wire_send_buf:
	# Flush pending Xlib/XRender output buffer with guaranteed 16-byte stack alignment
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r12
	pushq	%rbx
	pushq	%r10
	pushq	%r9
	pushq	%r8
	andq	$-16, %rsp
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwsb_ret
	movq	%rdi, %rbx
	movl	%esi, %r12d
	movq	%rax, %rdi
	call	*XFlush@GOTPCREL(%rip)
	movq	xw(%rip), %rax
	movl	16(%rax), %edi          # dpy->fd
	movq	%rbx, %rsi
	movl	%r12d, %edx
	movl	$1, %eax                # SYS_write
	syscall
	movq	xw(%rip), %rax
	incq	152(%rax)               # dpy->request++
.Lwsb_ret:
	leaq	-40(%rbp), %rsp
	popq	%r8
	popq	%r9
	popq	%r10
	popq	%rbx
	popq	%r12
	popq	%rbp
	ret
	.size	wire_send_buf, .-wire_send_buf

	.section	.text.wire_change_property_string,"ax",@progbits
	.p2align 4
	.type	wire_change_property_string, @function
wire_change_property_string:
	# Input: %edi = property atom (uint32), %esi = type atom (uint32), %rdx = string (const char*)
	pushq	%rbp
	pushq	%rbx
	leaq	-544(%rsp), %rsp
	testq	%rdx, %rdx
	je	.Lwprop_ret

	# Calculate strlen(str) up to 480 bytes
	movq	%rdx, %rbx
	xorl	%eax, %eax
	movq	%rdx, %rcx
.Lwprop_len_loop:
	cmpb	$0, (%rcx)
	je	.Lwprop_len_done
	incq	%rcx
	incl	%eax
	cmpl	$480, %eax
	jl	.Lwprop_len_loop
.Lwprop_len_done:
	movl	%eax, %r8d              # %r8d = str_len
	negl	%eax
	andl	$3, %eax                # %eax = pad (0..3)
	leal	(%r8,%rax), %ebp        # %ebp = total_data = str_len + pad
	leal	24(%rbp), %ecx          # total_pkt_len = 24 + total_data
	shrl	$2, %ecx                # %cx = req_len in 4-byte units

	# Clear packet header (24 bytes): 16(%rsp)..39(%rsp)
	movq	$0, 16(%rsp)
	movq	$0, 24(%rsp)
	movq	$0, 32(%rsp)

	# Fill packet header
	movb	$18, 16(%rsp)           # opcode = X_ChangeProperty (18)
	movb	$0, 17(%rsp)            # mode = PropModeReplace (0)
	movw	%cx, 18(%rsp)           # req_len in 4-byte units
	movl	16+xw(%rip), %ecx       # window ID
	movl	%ecx, 20(%rsp)          # window
	movl	%edi, 24(%rsp)          # property atom
	movl	%esi, 28(%rsp)          # type atom
	movb	$8, 32(%rsp)            # format = 8 bits
	movl	%r8d, 36(%rsp)          # data_len = str_len

	# Copy string bytes into 40(%rsp)
	testl	%r8d, %r8d
	je	.Lwprop_skip_copy
	leaq	40(%rsp), %rdi
	movq	%rbx, %rsi
	movl	%r8d, %ecx
	rep movsb
.Lwprop_skip_copy:
	# Zero out padding bytes if any
	testl	%eax, %eax
	je	.Lwprop_send
	leaq	40(%rsp,%r8), %rdi
	movl	%eax, %ecx
	xorl	%eax, %eax
	rep stosb

.Lwprop_send:
	leal	24(%rbp), %esi          # count = 24 + total_data
	leaq	16(%rsp), %rdi          # buf
	call	wire_send_buf

.Lwprop_ret:
	leaq	544(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	ret
	.size	wire_change_property_string, .-wire_change_property_string

	.section	.text.wire_bell,"ax",@progbits
	.p2align 4
	.globl	wire_bell
	.type	wire_bell, @function
wire_bell:
	# Input: %edi = percent (-100 to 100)
	pushq	%rbp
	leaq	-16(%rsp), %rsp
	movb	$104, (%rsp)            # opcode = X_Bell (104)
	movb	%dil, 1(%rsp)           # percent
	movw	$1, 2(%rsp)             # length = 1 (4 bytes)
	movq	%rsp, %rdi
	movl	$4, %esi
	call	wire_send_buf

.Lwire_bell_ret:
	leaq	16(%rsp), %rsp
	popq	%rbp
	ret
	.size	wire_bell, .-wire_bell

	.section	.text.wire_set_selection_owner,"ax",@progbits
	.p2align 4
	.globl	wire_set_selection_owner
	.type	wire_set_selection_owner, @function
wire_set_selection_owner:
	# Input: %rdi = selection atom (uint32), %rsi = time (uint32)
	pushq	%rbp
	leaq	-32(%rsp), %rsp
	movb	$22, (%rsp)             # opcode = X_SetSelectionOwner (22)
	movb	$0, 1(%rsp)             # pad = 0
	movw	$4, 2(%rsp)             # length = 4 (16 bytes)
	movl	16+xw(%rip), %eax       # window ID
	movl	%eax, 4(%rsp)
	movl	%edi, 8(%rsp)           # selection atom
	movl	%esi, 12(%rsp)          # time
	movq	%rsp, %rdi
	movl	$16, %esi
	call	wire_send_buf

.Lwire_sel_ret:
	leaq	32(%rsp), %rsp
	popq	%rbp
	ret
	.size	wire_set_selection_owner, .-wire_set_selection_owner

	.section	.text.wire_map_window,"ax",@progbits
	.p2align 4
	.globl	wire_map_window
	.type	wire_map_window, @function
wire_map_window:
	# Input: %rdi = window ID (uint32)
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwmw_ret
	subq	$24, %rsp
	movb	$8, (%rsp)              # opcode = X_MapWindow (8)
	movb	$0, 1(%rsp)             # pad = 0
	movw	$2, 2(%rsp)             # length = 2 (8 bytes)
	movl	%edi, 4(%rsp)           # window ID
	movq	%rsp, %rdi
	movl	$8, %esi
	call	wire_send_buf
	addq	$24, %rsp
.Lwmw_ret:
	ret
	.size	wire_map_window, .-wire_map_window

	.section	.text.wire_sync_event_mask,"ax",@progbits
	.p2align 4
	.globl	wire_sync_event_mask
	.type	wire_sync_event_mask, @function
wire_sync_event_mask:
	# Sends X_ChangeWindowAttributes (Opcode 2) with CWEventMask (0x800)
	# using 16+xw (win) and 200+xw (event_mask).
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwem_ret
	subq	$24, %rsp
	movl	$0x00040002, (%rsp)     # opcode = 2, pad = 0, length = 4 (16 bytes)
	movl	16+xw(%rip), %edx
	movl	%edx, 4(%rsp)           # window
	movl	$2048, 8(%rsp)          # CWEventMask (0x800)
	movl	200+xw(%rip), %edx
	movl	%edx, 12(%rsp)          # event_mask
	movq	%rsp, %rdi
	movl	$16, %esi
	call	wire_send_buf
	addq	$24, %rsp
.Lwem_ret:
	ret
	.size	wire_sync_event_mask, .-wire_sync_event_mask

	.section	.text.wire_delete_property,"ax",@progbits
	.p2align 4
	.globl	wire_delete_property
	.type	wire_delete_property, @function
wire_delete_property:
	# Input: %rdi = window (uint32), %rsi = property atom (uint32)
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwdp_ret
	subq	$24, %rsp
	movl	$0x00030013, (%rsp)     # opcode = 19 (X_DeleteProperty), pad = 0, length = 3 (12 bytes)
	movl	%edi, 4(%rsp)           # window
	movl	%esi, 8(%rsp)           # property atom
	movq	%rsp, %rdi
	movl	$12, %esi
	call	wire_send_buf
	addq	$24, %rsp
.Lwdp_ret:
	ret
	.size	wire_delete_property, .-wire_delete_property

	.section	.text.wire_convert_selection,"ax",@progbits
	.p2align 4
	.globl	wire_convert_selection
	.type	wire_convert_selection, @function
wire_convert_selection:
	# Input: %edi = selection/property atom (uint32)
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwcs_ret
	subq	$24, %rsp
	movl	$0x00060018, (%rsp)     # opcode = 24 (X_ConvertSelection), len = 6 (24 bytes)
	movl	16+xw(%rip), %edx
	movl	%edx, 4(%rsp)           # requestor = xw.win
	movl	%edi, 8(%rsp)           # selection
	movl	xsel(%rip), %edx
	movl	%edx, 12(%rsp)          # target = xsel.xtarget
	movl	%edi, 16(%rsp)          # property = selection
	movl	$0, 20(%rsp)            # time = CurrentTime (0)
	movq	%rsp, %rdi
	movl	$24, %esi
	call	wire_send_buf
	addq	$24, %rsp
.Lwcs_ret:
	ret
	.size	wire_convert_selection, .-wire_convert_selection

	.section	.text.wire_change_property_u32,"ax",@progbits
	.p2align 4
	.globl	wire_change_property_u32
	.type	wire_change_property_u32, @function
wire_change_property_u32:
	# Input: %edi = property atom, %esi = type atom, %edx = uint32 value
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwcpu_ret
	subq	$40, %rsp
	movl	$0x00070012, (%rsp)     # opcode = 18 (X_ChangeProperty), mode = 0, len = 7 (28 bytes)
	movl	16+xw(%rip), %ecx
	movl	%ecx, 4(%rsp)           # window
	movl	%edi, 8(%rsp)           # property
	movl	%esi, 12(%rsp)          # type
	movl	$32, 16(%rsp)           # format = 32
	movl	$1, 20(%rsp)            # nitems = 1
	movl	%edx, 24(%rsp)          # value
	movq	%rsp, %rdi
	movl	$28, %esi
	call	wire_send_buf
	addq	$40, %rsp
.Lwcpu_ret:
	ret
	.size	wire_change_property_u32, .-wire_change_property_u32

	.section	.text.wire_send_selection_notify,"ax",@progbits
	.p2align 4
	.globl	wire_send_selection_notify
	.type	wire_send_selection_notify, @function
wire_send_selection_notify:
	# Input: %rdi = XSelectionEvent*
	pushq	%rbx
	movq	%rdi, %rbx
	subq	$48, %rsp
	movq	xw(%rip), %rdi
	testq	%rdi, %rdi
	je	.Lwssn_fail
	# Flush any buffered XChangeProperty before notifying requestor
	call	*XFlush@GOTPCREL(%rip)
	movl	$0x000b0119, (%rsp)     # opcode = 25 (X_SendEvent), propagate = 1, len = 11 (44 bytes)
	movl	32(%rbx), %eax          # xev->requestor
	movl	%eax, 4(%rsp)           # destination
	movl	$0, 8(%rsp)             # event_mask = NoEventMask (0)
	movl	$31, 12(%rsp)           # xEvent.type = SelectionNotify (31)
	movl	64(%rbx), %eax          # xev->time
	movl	%eax, 16(%rsp)
	movl	32(%rbx), %eax          # xev->requestor
	movl	%eax, 20(%rsp)
	movl	40(%rbx), %eax          # xev->selection
	movl	%eax, 24(%rsp)
	movl	48(%rbx), %eax          # xev->target
	movl	%eax, 28(%rsp)
	movl	56(%rbx), %eax          # xev->property
	movl	%eax, 32(%rsp)
	movq	$0, 36(%rsp)            # pad
	movq	xw(%rip), %rax
	movl	16(%rax), %edi          # fd = dpy->fd
	movq	%rsp, %rsi              # buf
	movl	$44, %edx               # count = 44 bytes
	movl	$1, %eax                # SYS_write
	syscall
	movq	xw(%rip), %rax
	incq	152(%rax)               # dpy->request++
	movl	$1, %eax
	addq	$48, %rsp
	popq	%rbx
	ret
.Lwssn_fail:
	xorl	%eax, %eax
	addq	$48, %rsp
	popq	%rbx
	ret
	.size	wire_send_selection_notify, .-wire_send_selection_notify

	.section	.text.wire_change_property_win_u32,"ax",@progbits
	.p2align 4
	.globl	wire_change_property_win_u32
	.type	wire_change_property_win_u32, @function
wire_change_property_win_u32:
	# Input: %rdi = window, %rsi = property, %rdx = type, %rcx = uint32 value
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwcpwu_ret
	subq	$40, %rsp
	movl	$0x00070012, (%rsp)     # opcode = 18, mode = 0, len = 7 (28 bytes)
	movl	%edi, 4(%rsp)
	movl	%esi, 8(%rsp)
	movl	%edx, 12(%rsp)
	movl	$32, 16(%rsp)
	movl	$1, 20(%rsp)
	movl	%ecx, 24(%rsp)
	movq	%rsp, %rdi
	movl	$28, %esi
	call	wire_send_buf
	addq	$40, %rsp
.Lwcpwu_ret:
	ret
	.size	wire_change_property_win_u32, .-wire_change_property_win_u32

	.section	.text.wire_change_property_win_bytes,"ax",@progbits
	.p2align 4
	.globl	wire_change_property_win_bytes
	.type	wire_change_property_win_bytes, @function
wire_change_property_win_bytes:
	# Input: %rdi = window, %rsi = property, %rdx = type, %rcx = data, %r8 = len
	movq	xw(%rip), %rax
	testq	%rax, %rax
	je	.Lwcpwb_ret
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movl	%edi, %ebp
	movl	%esi, %r12d
	movl	%edx, %r13d
	movq	%rcx, %r14
	movl	%r8d, %ebx
	movq	%rax, %rdi
	call	*XFlush@GOTPCREL(%rip)
	movq	xw(%rip), %rax
	movl	%ebp, %edi
	movl	%r12d, %esi
	movl	%r13d, %edx
	movq	%r14, %rcx
	movl	%ebx, %r8d
	subq	$80, %rsp               # 24B hdr + 48B iovec[3] + 8B pad
	movl	%r8d, %r9d              # str_len
	movl	%r8d, %r10d
	negl	%r10d
	andl	$3, %r10d               # pad (0..3)
	leal	24(%r9,%r10), %r11d
	shrl	$2, %r11d               # req_len in 4B words
	movb	$18, (%rsp)             # opcode = X_ChangeProperty (18)
	movb	$0, 1(%rsp)             # mode = PropModeReplace (0)
	movw	%r11w, 2(%rsp)          # req_len
	movl	%edi, 4(%rsp)           # window
	movl	%esi, 8(%rsp)           # property
	movl	%edx, 12(%rsp)          # type
	movl	$8, 16(%rsp)            # format = 8
	movl	%r9d, 20(%rsp)          # nitems = len
	# iov[0] = hdr (24B)
	leaq	(%rsp), %rbx
	movq	%rbx, 24(%rsp)
	movq	$24, 32(%rsp)
	# iov[1] = data (len)
	movq	%rcx, 40(%rsp)
	movl	%r9d, %r9d
	movq	%r9, 48(%rsp)
	# iov[2] = pad (0..3)
	movl	$0, 72(%rsp)
	leaq	72(%rsp), %rbx
	movq	%rbx, 56(%rsp)
	movl	%r10d, %r10d
	movq	%r10, 64(%rsp)
	movl	$2, %edx
	movl	$3, %ebx
	testl	%r10d, %r10d
	cmovne	%ebx, %edx              # iovcnt = 2 or 3
	movl	16(%rax), %edi          # fd
	leaq	24(%rsp), %rsi          # iov
	movl	$20, %eax               # SYS_writev (20)
	syscall
	movq	xw(%rip), %rax
	incq	152(%rax)
	addq	$80, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
.Lwcpwb_ret:
	ret
	.size	wire_change_property_win_bytes, .-wire_change_property_win_bytes

	.section	.text.fast_wcwidth,"ax",@progbits
	.p2align 4
	.globl	fast_wcwidth
	.type	fast_wcwidth, @function
fast_wcwidth:
	# Input: %edi = Unicode codepoint (ucs)
	# Output: %eax = -1 (ctrl), 0 (zero-width/combining), 1 (normal), 2 (wide)
	testl	%edi, %edi
	je	.Lfw_zero
	cmpl	$0x20, %edi
	jb	.Lfw_ctrl
	cmpl	$0x7f, %edi
	jb	.Lfw_one                # ASCII fast-path (0x20..0x7e)
	cmpl	$0xa0, %edi
	jb	.Lfw_ctrl               # C1 controls (0x7f..0x9f)
	# Combining marks / zero-width
	cmpl	$0x0300, %edi
	jb	.Lfw_one
	cmpl	$0x036f, %edi
	jbe	.Lfw_zero
	cmpl	$0x1100, %edi
	jb	.Lfw_one
	# Wide ranges (>= 0x1100)
	cmpl	$0x115f, %edi
	jbe	.Lfw_two
	cmpl	$0x1ab0, %edi
	jb	.Lfw_one
	cmpl	$0x1aff, %edi
	jbe	.Lfw_zero
	cmpl	$0x1dc0, %edi
	jb	.Lfw_one
	cmpl	$0x1dff, %edi
	jbe	.Lfw_zero
	cmpl	$0x200b, %edi
	jb	.Lfw_one
	cmpl	$0x200f, %edi
	jbe	.Lfw_zero
	cmpl	$0x202a, %edi
	jb	.Lfw_one
	cmpl	$0x202e, %edi
	jbe	.Lfw_zero
	cmpl	$0x20d0, %edi
	jb	.Lfw_one
	cmpl	$0x20ff, %edi
	jbe	.Lfw_zero
	cmpl	$0x2329, %edi
	je	.Lfw_two
	cmpl	$0x232a, %edi
	je	.Lfw_two
	cmpl	$0x2e80, %edi
	jb	.Lfw_one
	cmpl	$0x303e, %edi
	jbe	.Lfw_two
	cmpl	$0x3040, %edi
	jb	.Lfw_one
	cmpl	$0xa4cf, %edi
	jbe	.Lfw_two
	cmpl	$0xac00, %edi
	jb	.Lfw_one
	cmpl	$0xd7a3, %edi
	jbe	.Lfw_two
	cmpl	$0xf900, %edi
	jb	.Lfw_one
	cmpl	$0xfaff, %edi
	jbe	.Lfw_two
	cmpl	$0xfe00, %edi
	jb	.Lfw_one
	cmpl	$0xfe0f, %edi
	jbe	.Lfw_zero
	cmpl	$0xfe19, %edi
	jbe	.Lfw_two
	cmpl	$0xfe20, %edi
	jb	.Lfw_one
	cmpl	$0xfe2f, %edi
	jbe	.Lfw_zero
	cmpl	$0xfe6f, %edi
	jbe	.Lfw_two
	cmpl	$0xff00, %edi
	jb	.Lfw_one
	cmpl	$0xff60, %edi
	jbe	.Lfw_two
	cmpl	$0xffe0, %edi
	jb	.Lfw_one
	cmpl	$0xffe6, %edi
	jbe	.Lfw_two
	cmpl	$0x1f300, %edi
	jb	.Lfw_one
	cmpl	$0x1faff, %edi
	jbe	.Lfw_two
	cmpl	$0x20000, %edi
	jb	.Lfw_one
	cmpl	$0x3fffd, %edi
	jbe	.Lfw_two
	cmpl	$0xe0100, %edi
	jb	.Lfw_one
	cmpl	$0xe01ef, %edi
	jbe	.Lfw_zero
.Lfw_one:
	movl	$1, %eax
	ret
.Lfw_two:
	movl	$2, %eax
	ret
.Lfw_zero:
	xorl	%eax, %eax
	ret
.Lfw_ctrl:
	movl	$-1, %eax
	ret
	.size	fast_wcwidth, .-fast_wcwidth

	.section	.text.xseticontitle,"ax",@progbits
	.p2align 4
	.globl	xseticontitle
	.type	xseticontitle, @function
xseticontitle:
	pushq	%rbx
	movq	opt_title(%rip), %rax
	testq	%rdi, %rdi
	cmove	%rax, %rdi
	cmpb	$0, (%rdi)
	cmove	%rax, %rdi
	movq	%rdi, %rbx

	# 1. Send XA_WM_ICON_NAME (37) with XA_STRING (31)
	movl	$37, %edi
	movl	$31, %esi
	movq	%rbx, %rdx
	call	wire_change_property_string

	# 2. Send _NET_WM_ICON_NAME (64+xw) with UTF8_STRING (xsel)
	movl	64+xw(%rip), %edi
	testl	%edi, %edi
	je	.Lxseticontitle_done
	movl	xsel(%rip), %esi
	movl	$31, %eax
	testl	%esi, %esi
	cmovel	%eax, %esi
	movq	%rbx, %rdx
	call	wire_change_property_string

.Lxseticontitle_done:
	popq	%rbx
	ret
	.size	xseticontitle, .-xseticontitle

	.section	.text.xsettitle,"ax",@progbits
	.p2align 4
	.globl	xsettitle
	.type	xsettitle, @function
xsettitle:
	pushq	%rbx
	movq	opt_title(%rip), %rax
	testq	%rdi, %rdi
	cmove	%rax, %rdi
	cmpb	$0, (%rdi)
	cmove	%rax, %rdi
	movq	%rdi, %rbx

	# 1. Send XA_WM_NAME (39) with XA_STRING (31)
	movl	$39, %edi
	movl	$31, %esi
	movq	%rbx, %rdx
	call	wire_change_property_string

	# 2. Send _NET_WM_NAME (56+xw) with UTF8_STRING (xsel)
	movl	56+xw(%rip), %edi
	testl	%edi, %edi
	je	.Lxsettitle_done
	movl	xsel(%rip), %esi
	movl	$31, %eax
	testl	%esi, %esi
	cmovel	%eax, %esi
	movq	%rbx, %rdx
	call	wire_change_property_string

.Lxsettitle_done:
	popq	%rbx
	ret
	.size	xsettitle, .-xsettitle
	.section	.text.resettitle,"ax",@progbits
	.p2align 4
	.globl	resettitle
	.type	resettitle, @function
resettitle:
	xorl	%edi, %edi
	jmp	xsettitle
	.size	resettitle, .-resettitle
	.section	.text.xstartdraw,"ax",@progbits
	.p2align 4
	.globl	xstartdraw
	.type	xstartdraw, @function
xstartdraw:
	movl	24+win(%rip), %eax
	andl	$1, %eax
	ret
	.size	xstartdraw, .-xstartdraw
	.section	.text.xdrawline,"ax",@progbits
	.p2align 4
	.globl	xdrawline
	.type	xdrawline, @function
xdrawline:
	# Blank-row fast path: no selection, non-reverse, all spaces with uniform palette bg & mode==0
	cmpl	%ecx, %esi
	jge	.Lblank_skip_ret
	cmpl	$-1, 28+sel(%rip)
	jne	.Lxdrawline_full
	testb	$32, 24+win(%rip)
	jne	.Lxdrawline_full
	movslq	%esi, %rax
	imulq	$14, %rax, %r9
	addq	%rdi, %r9
	movl	10(%r9), %r10d          # bg0
	cmpl	$260, %r10d
	jae	.Lxdrawline_full
	movl	%ecx, %r8d
	subl	%esi, %r8d              # count = x2 - x1
	movq	%r9, %r11
.Lblank_check_loop:
	cmpl	$32, (%r11)
	jne	.Lxdrawline_full
	cmpw	$0, 4(%r11)
	jne	.Lxdrawline_full
	cmpl	%r10d, 10(%r11)
	jne	.Lxdrawline_full
	addq	$14, %r11
	subl	$1, %r8d
	jne	.Lblank_check_loop
	# Entire slice is blank spaces with uniform palette bg -> single XftDrawRect!
	movl	%ecx, %r8d
	subl	%esi, %r8d
	imull	20+win(%rip), %r8d      # width = (x2 - x1) * cw
	imull	20+win(%rip), %esi
	addl	$2, %esi                # winx = 2 + x1 * cw
	imull	16+win(%rip), %edx
	addl	$2, %edx                # winy = 2 + y * ch
	movl	%edx, %ecx              # arg4: y = winy
	movl	%esi, %edx              # arg3: x = winx
	movl	16+win(%rip), %r9d      # arg6: height = ch
	movslq	%r10d, %rax
	salq	$4, %rax
	addq	dc(%rip), %rax
	movq	%rax, %rsi              # arg2: XftColor* bg
	movq	112+xw(%rip), %rdi      # arg1: xw.draw
	jmp	*XftDrawRect@GOTPCREL(%rip)
.Lblank_skip_ret:
	ret
.Lxdrawline_full:
	pushq	%r15
	movl	%edx, %r8d
	pushq	%r14
	pushq	%r13
	movl	%esi, %r13d
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-72(%rsp), %rsp
	movl	%edx, 24(%rsp)
	movslq	%esi, %rdx
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	movq	32+xw(%rip), %rbx
	leaq	(%rdi,%rax,2), %r12
	movl	%ecx, %eax
	subl	%esi, %eax
	movl	%ecx, 20(%rsp)
	movl	%eax, %edx
	movl	%esi, %ecx
	movq	%rbx, %rdi
	movq	%r12, %rsi
	movl	%r10d, 40(%rsp)
	movq	%rbx, 32(%rsp)
	call	xmakeglyphfontspecs
	movl	20(%rsp), %r9d
	cmpl	%r13d, %r9d
	jle	.L1069
	xorl	%r11d, %r11d
	xorl	%r15d, %r15d
	testl	%eax, %eax
	movl	%eax, %r14d
	jle	.L1069
	movb	$1, row_clip_active(%rip)
	movl	40(%rsp), %r10d
	movl	44(%rsp), %r8d
	movl	%r9d, 40(%rsp)
	movl	%r11d, 28(%rsp)
	movl	%ebp, %r9d
	jmp	.L1077
.L1075:
	movl	%r8d, 54(%rsp)
	movw	%r9w, 52(%rsp)
	movq	48(%rsp), %rdx
	movl	%r10d, 58(%rsp)
	movq	%rdx, (%rsp)
	movq	54(%rsp), %rdx
	movl	24(%rsp), %ecx
	movq	%rdx, 6(%rsp)
	movq	32(%rsp), %rdi
	movl	28(%rsp), %edx
	movl	%eax, 44(%rsp)
	movl	%r15d, %esi
	call	xdrawglyphfontspecs
	movslq	%r15d, %rdx
	salq	$4, %rdx
	movl	44(%rsp), %eax
	addq	%rdx, 32(%rsp)
	subl	%r15d, %r14d
.L1074:
	movl	20(%rsp), %ecx
	movw	%ax, 52(%rsp)
	movl	%ecx, 48(%rsp)
	movl	%ebx, 54(%rsp)
	movl	%ebp, 58(%rsp)
	movl	%r13d, 28(%rsp)
	movl	$1, %r15d
.L1076:
	movl	%ebp, %r10d
	movl	%ebx, %r8d
	movl	%eax, %r9d
.L1073:
	addl	$1, %r13d
	addq	$14, %r12
	cmpl	%r13d, 40(%rsp)
	jle	.L1080
	cmpl	%r14d, %r15d
	jge	.L1080
.L1077:
	movzwl	4(%r12), %r11d
	cmpw	$1024, %r11w
	je	.L1073
	movl	(%r12), %eax
	movl	%eax, 20(%rsp)
	xorl	%eax, %eax
	cmpl	$-1, 28+sel(%rip)
	je	.L1077_nosel
	movl	24(%rsp), %esi
	movl	%r13d, %edi
	call	selected
	movzbl	%al, %eax
.L1077_nosel:
	movl	6(%r12), %ebx
	movl	10(%r12), %ebp
	sall	$5, %eax
	xorl	%r11d, %eax
	testl	%r15d, %r15d
	je	.L1074
	cmpw	%r9w, %ax
	jne	.L1075
	cmpl	%r8d, %ebx
	jne	.L1075
	cmpl	%r10d, %ebp
	jne	.L1075
	movl	20(%rsp), %edi
	cmpl	48(%rsp), %edi
	je	.Lnot_bd_base
	cmpl	$0x2500, %edi
	jb	.Lnot_bd_curr
	cmpl	$0x257f, %edi
	jbe	.L1075
.Lnot_bd_curr:
	movl	48(%rsp), %edi
	cmpl	$0x2500, %edi
	jb	.Lnot_bd_base
	cmpl	$0x257f, %edi
	jbe	.L1075
.Lnot_bd_base:
	addl	$1, %r15d
	jmp	.L1076
.L1080:
	testl	%r15d, %r15d
	movl	28(%rsp), %r11d
	jne	.L1099
.L1069:
	cmpb	$2, row_clip_active(%rip)
	movb	$0, row_clip_active(%rip)
	jne	.Lxdrawline_ret
	movq	112+xw(%rip), %rdi
	xorl	%esi, %esi
	call	*XftDrawSetClip@GOTPCREL(%rip)
.Lxdrawline_ret:
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1099:
	movl	%r8d, 54(%rsp)
	movw	%r9w, 52(%rsp)
	movq	48(%rsp), %rax
	movl	%r10d, 58(%rsp)
	movq	%rax, (%rsp)
	movq	54(%rsp), %rax
	movl	24(%rsp), %ecx
	movq	32(%rsp), %rdi
	movq	%rax, 6(%rsp)
	movl	%r15d, %esi
	movl	%r11d, %edx
	call	xdrawglyphfontspecs
	jmp	.L1069
	.size	xdrawline, .-xdrawline
	.section	.text.xfinishdraw,"ax",@progbits
	.p2align 4
	.globl	xfinishdraw
	.type	xfinishdraw, @function
xfinishdraw:
	xorl	%edi, %edi
	movl	12+win(%rip), %esi
xfinishdraw_region:
	# Input: %edi = y_px, %esi = h_px
	testl	%esi, %esi
	jle	.Lxfd_ret
	subq	$40, %rsp
	movl	%edi, %r9d
	movq	xw(%rip), %rdi
	movl	%esi, %eax
	movq	24+xw(%rip), %rsi
	movq	16+xw(%rip), %rdx
	movq	240+dc(%rip), %rcx
	xorl	%r8d, %r8d
	movl	8+win(%rip), %r10d
	movq	%r10, (%rsp)
	movq	%rax, 8(%rsp)
	movq	$0, 16(%rsp)
	movl	%r9d, %eax
	movq	%rax, 24(%rsp)
	call	*XCopyArea@GOTPCREL(%rip)
	addq	$40, %rsp
.Lxfd_ret:
	ret
	.size	xfinishdraw, .-xfinishdraw
	.section	.rodata.xximspot.str1.1,"aMS",@progbits,1
.LC72:
	.string	"preeditAttributes"
	.section	.text.xximspot,"ax",@progbits
	.p2align 4
	.globl	xximspot
	.type	xximspot, @function
xximspot:
	ret
	.size	xximspot, .-xximspot
	.section	.text.draw,"ax",@progbits
	.p2align 4
	.globl	draw
	.type	draw, @function
draw:
	testb	$1, 24+win(%rip)
	je	.L1130
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-72(%rsp), %rsp
	movl	$0x7fffffff, 48(%rsp)   # min_y
	movl	$-1, 52(%rsp)           # max_y
	movl	60+term(%rip), %r13d
	movl	4+term(%rip), %ebp
	testl	%r13d, %r13d
	js	.L1120
	cmpl	%ebp, %r13d
	jl	.L1134
	leal	-1(%rbp), %esi
	movslq	%esi, %rdx
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	addq	%rax, %rax
	jmp	.L1109
.L1120:
	xorl	%eax, %eax
	xorl	%esi, %esi
.L1109:
	movl	64+term(%rip), %ecx
	movl	48+term(%rip), %r12d
	testl	%ecx, %ecx
	movl	term(%rip), %r8d
	movl	%ecx, 44(%rsp)
	movl	%esi, 60+term(%rip)
	js	.L1121
	cmpl	%r8d, %ecx
	jge	.L1112
.L1133:
	movslq	%ecx, %rdi
	salq	$3, %rdi
.L1111:
	movq	8+term(%rip), %rdx
	movl	%ecx, 64+term(%rip)
	movq	(%rdx,%rdi), %r9
	testb	$4, 5(%r9,%rax)
	je	.L1113
	subl	$1, %esi
	movl	%esi, 60+term(%rip)
.L1113:
	movslq	52+term(%rip), %rax
	movslq	%r12d, %r10
	movq	(%rdx,%rax,8), %rsi
	movq	%rax, %rdi
	leaq	0(,%r10,8), %rax
	subq	%r10, %rax
	testb	$4, 5(%rsi,%rax,2)
	leaq	(%rax,%rax), %r14
	je	.L1114
	subl	$1, %r12d
	subq	$14, %r14
.L1114:
	testl	%r8d, %r8d
	jle	.L1115
	movslq	%r8d, %r15
	movq	24+term(%rip), %rax
	movq	%rax, 32(%rsp)
	xorl	%ebx, %ebx
	.p2align 4
.Ldirty_pair_loop:
	leaq	2(%rbx), %rcx
	cmpq	%r15, %rcx
	ja	.Ldirty_single
	cmpq	$0, (%rax,%rbx,4)
	jne	.Ldirty_single
	movq	%rcx, %rbx
	cmpq	%r15, %rbx
	jb	.Ldirty_pair_loop
	jmp	.Ldirty_done
.Ldirty_single:
	movl	(%rax,%rbx,4), %ecx
	testl	%ecx, %ecx
	je	.Ldirty_next
	movl	$0, (%rax,%rbx,4)
	cmpl	48(%rsp), %ebx
	jge	.Ldirty_chk_max
	movl	%ebx, 48(%rsp)
.Ldirty_chk_max:
	cmpl	52(%rsp), %ebx
	jle	.Ldirty_do_draw
	movl	%ebx, 52(%rsp)
.Ldirty_do_draw:
	movq	(%rdx,%rbx,8), %rdi
	movl	%ebx, %edx
	movl	%ebp, %ecx
	xorl	%esi, %esi
	call	xdrawline
	movq	8+term(%rip), %rdx
	movq	32(%rsp), %rax
.Ldirty_next:
	incq	%rbx
	cmpq	%r15, %rbx
	jb	.Ldirty_pair_loop
.Ldirty_done:
	movslq	64+term(%rip), %rax
	movq	(%rdx,%rax,8), %r9
	movq	%rax, %rcx
	movslq	52+term(%rip), %rax
	movq	(%rdx,%rax,8), %rsi
	movq	%rax, %rdi
.L1115:
	# Skip cursor + XCopyArea + XFlush completely if nothing changed!
	cmpl	$0, 52(%rsp)
	jge	.Ldraw_has_work
	cmpl	60+term(%rip), %r12d
	jne	.Ldraw_has_work
	cmpl	%ecx, %edi
	jne	.Ldraw_has_work
	cmpb	$0, cursor_dirty(%rip)
	jne	.Ldraw_has_work
	cmpb	$0, force_full_blit(%rip)
	jne	.Ldraw_has_work
	xorl	%eax, %eax
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.Ldraw_has_work:
	movb	$0, cursor_dirty(%rip)
	# Include old cursor row (%ecx) and new cursor row (%edi) in [min_y, max_y]
	cmpl	48(%rsp), %ecx
	jge	1f
	movl	%ecx, 48(%rsp)
1:	cmpl	52(%rsp), %ecx
	jle	2f
	movl	%ecx, 52(%rsp)
2:	cmpl	48(%rsp), %edi
	jge	3f
	movl	%edi, 48(%rsp)
3:	cmpl	52(%rsp), %edi
	jle	4f
	movl	%edi, 52(%rsp)
4:
	movslq	60+term(%rip), %r8
	leaq	0(,%r8,8), %rax
	subq	%r8, %rax
	leaq	(%r9,%rax,2), %rax
	movq	%r8, %rdx
	movq	(%rax), %r8
	movq	%r8, 16(%rsp)
	movq	6(%rax), %rax
	movq	%rax, 22(%rsp)
	movq	(%rsi,%r14), %rax
	movq	%rax, (%rsp)
	movq	6(%rsi,%r14), %rax
	movl	%edi, %esi
	movq	%rax, 6(%rsp)
	movl	%r12d, %edi
	call	xdrawcursor
	movl	52+term(%rip), %eax
	movl	%r12d, 60+term(%rip)
	movl	%eax, 64+term(%rip)
	cmpb	$0, g_kitty_active(%rip)
	je	.Ldraw_no_kitty
	call	kitty_draw
	movb	$1, force_full_blit(%rip)
.Ldraw_no_kitty:
	cmpb	$0, force_full_blit(%rip)
	je	.Ldraw_partial_blit
	movb	$0, force_full_blit(%rip)
	xorl	%edi, %edi
	movl	12+win(%rip), %esi
	call	xfinishdraw_region
	jmp	.Ldraw_blitted
.Ldraw_partial_blit:
	movl	48(%rsp), %eax          # min_y
	movl	52(%rsp), %edx          # max_y
	xorl	%edi, %edi              # y_px = 0 if min_y <= 0
	testl	%eax, %eax
	jle	.Ldpb_y_ok
	movl	%eax, %edi
	imull	16+win(%rip), %edi
	addl	$2, %edi
.Ldpb_y_ok:
	movl	term(%rip), %ecx
	subl	$1, %ecx
	cmpl	%ecx, %edx
	jl	.Ldpb_end_calc
	movl	12+win(%rip), %esi      # end_px = win.h
	jmp	.Ldpb_do_blit
.Ldpb_end_calc:
	leal	1(%rdx), %esi
	imull	16+win(%rip), %esi
	addl	$2, %esi
.Ldpb_do_blit:
	subl	%edi, %esi              # h_px = end_px - y_px
	call	xfinishdraw_region
.Ldraw_blitted:
	movl	$1, %eax
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1121:
	xorl	%edi, %edi
	xorl	%ecx, %ecx
	jmp	.L1111
.L1112:
	leal	-1(%r8), %ecx
	jmp	.L1133
.L1134:
	movslq	%r13d, %rdx
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	addq	%rax, %rax
	movl	%r13d, %esi
	jmp	.L1109
.L1130:
	xorl	%eax, %eax
	ret
	.size	draw, .-draw
	.section	.text.mark_all_dirty,"ax",@progbits
	.p2align 4
	.type	mark_all_dirty, @function
mark_all_dirty:
	movb	$1, force_full_blit(%rip)
	xorl	%edi, %edi
	movl	term(%rip), %esi
	subl	$1, %esi
	jmp	tsetdirt
	.size	mark_all_dirty, .-mark_all_dirty
	.section	.text.redraw,"ax",@progbits
	.p2align 4
	.globl	redraw
	.type	redraw, @function
redraw:
	movb	$1, force_full_blit(%rip)
	movl	term(%rip), %eax
	xorl	%edx, %edx
	testl	%eax, %eax
	leal	-1(%rax), %ecx
	jle	.L1136
	movl	%ecx, %edx
	xorl	%ecx, %ecx
.L1136:
	movslq	%ecx, %rdi
	subl	%ecx, %edx
	movq	24+term(%rip), %rsi
	addq	%rdi, %rdx
	leaq	4(%rsi,%rdx,4), %rdx
	leaq	(%rsi,%rdi,4), %rax
	movq	%rdx, %rcx
	subq	%rax, %rcx
	andl	$4, %ecx
	je	.L1137
	movl	$1, (%rax)
	addq	$4, %rax
	cmpq	%rdx, %rax
	je	.L1145
	.p2align 5
	.p2align 4
.L1137:
	movl	$1, (%rax)
	movl	$1, 4(%rax)
	addq	$8, %rax
	cmpq	%rdx, %rax
	jne	.L1137
.L1145:
	jmp	draw
	.size	redraw, .-redraw
	.section	.text.expose,"ax",@progbits
	.p2align 4
	.type	expose, @function
expose:
	cmpl	$0, 56(%rdi)
	jne	.Lexpose_ret
	testb	$4, 26+win(%rip)
	jne	.Lexpose_sync_blit
	movb	$1, force_full_blit(%rip)
	subq	$8, %rsp
	call	draw
	movq	xw(%rip), %rdi
	addq	$8, %rsp
	jmp	*XFlush@GOTPCREL(%rip)
.Lexpose_sync_blit:
	subq	$8, %rsp
	call	xfinishdraw
	movq	xw(%rip), %rdi
	addq	$8, %rsp
	jmp	*XFlush@GOTPCREL(%rip)
.Lexpose_ret:
	ret
	.size	expose, .-expose
	.section	.text.zoomabs,"ax",@progbits
	.p2align 4
	.type	zoomabs, @function
zoomabs:
	pushq	%rbp
	pushq	%rbx
	movq	%rdi, %rbx
	leaq	-8(%rsp), %rsp
	movl	frclen(%rip), %eax
	testl	%eax, %eax
	jle	.L1158
	leaq	xw(%rip), %rbp
	.p2align 4
.L1159:
	subl	$1, %eax
	movl	%eax, frclen(%rip)
	cltq
	salq	$4, %rax
	addq	frc(%rip), %rax
	movq	(%rax), %rsi
	movq	0(%rbp), %rdi
	call	*XftFontClose@GOTPCREL(%rip)
	movl	frclen(%rip), %eax
	testl	%eax, %eax
	jg	.L1159
.L1158:
	leaq	16+dc(%rip), %rdi
	call	xunloadfont
	leaq	72+dc(%rip), %rdi
	call	xunloadfont
	leaq	128+dc(%rip), %rdi
	call	xunloadfont
	leaq	184+dc(%rip), %rdi
	call	xunloadfont
	movss	(%rbx), %xmm0
	movq	usedfont(%rip), %rdi
	cvtss2sd	%xmm0, %xmm0
	call	xloadfonts
	xorl	%esi, %esi
	xorl	%edi, %edi
	call	cresize
	movl	term(%rip), %eax
	xorl	%edx, %edx
	testl	%eax, %eax
	leal	-1(%rax), %ecx
	jle	.L1160
	movl	%ecx, %edx
	xorl	%ecx, %ecx
.L1160:
	movslq	%ecx, %rdi
	subl	%ecx, %edx
	movq	24+term(%rip), %rsi
	addq	%rdi, %rdx
	leaq	4(%rsi,%rdx,4), %rdx
	leaq	(%rsi,%rdi,4), %rax
	movq	%rdx, %rcx
	subq	%rax, %rcx
	andl	$4, %ecx
	je	.L1161
	movl	$1, (%rax)
	addq	$4, %rax
	cmpq	%rax, %rdx
	je	.L1170
	.p2align 5
	.p2align 4
.L1161:
	movl	$1, (%rax)
	movl	$1, 4(%rax)
	addq	$8, %rax
	cmpq	%rax, %rdx
	jne	.L1161
.L1170:
	call	draw
	xorl	%edi, %edi
	call	*malloc_trim@GOTPCREL(%rip)
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	jmp	xhints
	.size	zoomabs, .-zoomabs
	.section	.text.zoomreset,"ax",@progbits
	.p2align 4
	.type	zoomreset, @function
zoomreset:
	leaq	-24(%rsp), %rsp
	movsd	defaultfontsize(%rip), %xmm0
	xorpd	%xmm1, %xmm1
	movq	%fs:40, %rax
	movq	%rax, 8(%rsp)
	xorl	%eax, %eax
	comisd	%xmm1, %xmm0
	jbe	.L1172
	movq	%rsp, %rdi
	cvtsd2ss	%xmm0, %xmm0
	movss	%xmm0, (%rsp)
	call	zoomabs
.L1172:
	movq	8(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1178
	leaq	24(%rsp), %rsp
	ret
.L1178:
	.p2align 4,,5
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	zoomreset, .-zoomreset
	.section	.text.zoom,"ax",@progbits
	.p2align 4
	.type	zoom, @function
zoom:
	leaq	-24(%rsp), %rsp
	movss	(%rdi), %xmm0
	movq	%rsp, %rdi
	cvtss2sd	%xmm0, %xmm0
	addsd	usedfontsize(%rip), %xmm0
	movq	%fs:40, %rax
	movq	%rax, 8(%rsp)
	xorl	%eax, %eax
	cvtsd2ss	%xmm0, %xmm0
	movss	%xmm0, (%rsp)
	call	zoomabs
	movq	8(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1182
	leaq	24(%rsp), %rsp
	ret
.L1182:
	.p2align 4,,5
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	zoom, .-zoom
	.section	.text.xsetpointermotion,"ax",@progbits
	.p2align 4
	.globl	xsetpointermotion
	.type	xsetpointermotion, @function
xsetpointermotion:
	movq	200+xw(%rip), %rax
	movq	%rax, %rdx
	orq	$64, %rdx
	andq	$-65, %rax
	testl	%edi, %edi
	cmovne	%rdx, %rax
	movq	%rax, 200+xw(%rip)
	jmp	wire_sync_event_mask
	.size	xsetpointermotion, .-xsetpointermotion
	.section	.text.xsetmode,"ax",@progbits
	.p2align 4
	.globl	xsetmode
	.type	xsetmode, @function
xsetmode:
	movl	24+win(%rip), %eax
	movl	%esi, %edx
	notl	%esi
	orl	%eax, %edx
	andl	%eax, %esi
	testl	%edi, %edi
	cmovne	%edx, %esi
	xorl	%esi, %eax
	movl	%esi, 24+win(%rip)
	testl	$128, %eax
	je	.Lxsm_chk_sync
	movb	$1, cursor_dirty(%rip)
.Lxsm_chk_sync:
	testl	$262144, %eax
	je	.Lxsm_chk_rev
	testl	$262144, %esi
	jne	.Lxsm_chk_rev
	movb	$1, sync_just_ended(%rip)
.Lxsm_chk_rev:
	testb	$32, %al
	jne	.L1200
	ret
.L1200:
	subq	$8, %rsp
	movl	12+win(%rip), %ecx
	movl	8+win(%rip), %edx
	xorl	%esi, %esi
	xorl	%edi, %edi
	call	xclear
	addq	$8, %rsp
	movb	$1, force_full_blit(%rip)
	movl	term(%rip), %eax
	xorl	%edx, %edx
	testl	%eax, %eax
	leal	-1(%rax), %ecx
	jg	.L1201
.L1190:
	movslq	%ecx, %rdi
	subl	%ecx, %edx
	movq	24+term(%rip), %rsi
	addq	%rdi, %rdx
	leaq	4(%rsi,%rdx,4), %rdx
	leaq	(%rsi,%rdi,4), %rax
	movq	%rdx, %rcx
	subq	%rax, %rcx
	andl	$4, %ecx
	je	.L1191
	movl	$1, (%rax)
	addq	$4, %rax
	cmpq	%rdx, %rax
	je	.L1199
	.p2align 5
	.p2align 4
.L1191:
	movl	$1, (%rax)
	movl	$1, 4(%rax)
	addq	$8, %rax
	cmpq	%rdx, %rax
	jne	.L1191
.L1199:
	jmp	draw
.L1201:
	movl	%ecx, %edx
	xorl	%ecx, %ecx
	jmp	.L1190
	.size	xsetmode, .-xsetmode
	.section	.rodata.tsetmode.constprop.0.str1.8,"aMS",@progbits,1
	.align 8
.LC73:
	.string	"erresc: unknown private set/reset mode %d\n"
	.align 8
.LC74:
	.string	"erresc: unknown set/reset mode %d\n"
	.section	.text.tsetmode.constprop.0,"ax",@progbits
	.p2align 4
	.type	tsetmode.constprop.0, @function
tsetmode.constprop.0:
	pushq	%r15
	movslq	%edx, %rdx
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	524+csiescseq(%rip), %rbx
	leaq	(%rbx,%rdx,4), %r15
	leaq	-24(%rsp), %rsp
	cmpq	%r15, %rbx
	jnb	.L1202
	testl	%edi, %edi
	movl	524+csiescseq(%rip), %edx
	movl	%esi, %ebp
	leaq	.L1263(%rip), %r12
	jne	.L1302
.L1205:
	cmpl	$20, %edx
	ja	.L1261
	movl	%edx, %eax
	movslq	(%r12,%rax,4), %rax
	addq	%r12, %rax
	jmp	*%rax
	.section	.rodata.tsetmode.constprop.0,"a",@progbits
	.align 4
	.align 4
.L1263:
	.long	.L1288-.L1263
	.long	.L1261-.L1263
	.long	.L1266-.L1263
	.long	.L1261-.L1263
	.long	.L1265-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1264-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1261-.L1263
	.long	.L1262-.L1263
	.section	.text.tsetmode.constprop.0
.L1261:
	movq	stderr(%rip), %rdi
	leaq	.LC74(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
.L1288:
	addq	$4, %rbx
	cmpq	%r15, %rbx
	jnb	.L1202
.L1273:
	movl	(%rbx), %edx
	jmp	.L1205
.L1266:
	movl	$64, %esi
	movl	%ebp, %edi
	addq	$4, %rbx
	call	xsetmode
	cmpq	%r15, %rbx
	jb	.L1273
.L1202:
	leaq	24(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1262:
	testl	%ebp, %ebp
	movl	76+term(%rip), %eax
	je	.L1271
	addq	$4, %rbx
	orl	$8, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1205
.L1264:
	testl	%ebp, %ebp
	movl	76+term(%rip), %eax
	jne	.L1270
	addq	$4, %rbx
	orl	$16, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1205
.L1265:
	testl	%ebp, %ebp
	movl	76+term(%rip), %eax
	je	.L1269
	addq	$4, %rbx
	orl	$2, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1205
.L1269:
	addq	$4, %rbx
	andl	$-3, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1205
.L1270:
	addq	$4, %rbx
	andl	$-17, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1205
.L1271:
	addq	$4, %rbx
	andl	$-9, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1205
.L1302:
	movl	%esi, %r14d
	xorl	$1, %r14d
	leaq	.L1211(%rip), %r12
	leaq	.L1223(%rip), %r13
	.p2align 4
.L1204:
	cmpl	$1049, %edx
	jg	.L1206
	cmpl	$999, %edx
	jle	.L1303
	leal	-1000(%rdx), %eax
	cmpl	$49, %eax
	ja	.L1208
	movslq	(%r12,%rax,4), %rax
	addq	%r12, %rax
	jmp	*%rax
	.section	.rodata.tsetmode.constprop.0
	.align 4
	.align 4
.L1211:
	.long	.L1220-.L1211
	.long	.L1294-.L1211
	.long	.L1219-.L1211
	.long	.L1218-.L1211
	.long	.L1217-.L1211
	.long	.L1294-.L1211
	.long	.L1216-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1294-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1214-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1208-.L1211
	.long	.L1213-.L1211
	.long	.L1212-.L1211
	.long	.L1210-.L1211
	.section	.text.tsetmode.constprop.0
.L1206:
	cmpl	$2004, %edx
	movl	$65536, %esi
	je	.L1289
	cmpl	$2026, %edx
	movl	$262144, %esi
	je	.L1289
	.p2align 4
.L1208:
	movq	stderr(%rip), %rdi
	leaq	.LC73(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	.p2align 4
.L1294:
	addq	$4, %rbx
	cmpq	%r15, %rbx
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1204
.L1210:
	movl	allowaltscreen(%rip), %edx
	testl	%edx, %edx
	je	.L1294
	movl	%ebp, %edi
	xorl	$1, %edi
	call	tcursor
.L1213:
	movl	allowaltscreen(%rip), %eax
	testl	%eax, %eax
	je	.L1294
	movl	76+term(%rip), %eax
	andl	$4, %eax
	movl	%eax, %r8d
	shrl	$2, %r8d
	testl	%eax, %eax
	jne	.L1304
.L1253:
	cmpl	%r8d, %ebp
	je	.L1257
	movq	8+term(%rip), %rax
	movq	16+term(%rip), %rdx
	movq	%rax, 16+term(%rip)
	movl	term(%rip), %eax
	xorl	$4, 76+term(%rip)
	xorl	%ecx, %ecx
	testl	%eax, %eax
	movq	%rdx, 8+term(%rip)
	leal	-1(%rax), %edx
	jg	.L1255
	movl	%edx, %ecx
	xorl	%edx, %edx
.L1255:
	movslq	%ecx, %rdi
	subl	%ecx, %edx
	movq	24+term(%rip), %rsi
	addq	%rdi, %rdx
	leaq	4(%rsi,%rdx,4), %rdx
	leaq	(%rsi,%rdi,4), %rax
	movq	%rdx, %rcx
	subq	%rax, %rcx
	andl	$4, %ecx
	je	.L1256
	movl	$1, (%rax)
	addq	$4, %rax
	cmpq	%rax, %rdx
	je	.L1257
	.p2align 5
	.p2align 4
.L1256:
	movl	$1, (%rax)
	movl	$1, 4(%rax)
	addq	$8, %rax
	cmpq	%rax, %rdx
	jne	.L1256
.L1257:
	cmpl	$1049, (%rbx)
	jne	.L1294
.L1212:
	movl	%r14d, %edi
	addq	$4, %rbx
	call	tcursor
	cmpq	%r15, %rbx
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1204
.L1218:
	movq	200+xw(%rip), %rax
	movq	16+xw(%rip), %rsi
	movq	%rax, %rdx
	orq	$64, %rdx
	andq	$-65, %rax
	testl	%ebp, %ebp
	cmovne	%rdx, %rax
	movq	%rax, 200+xw(%rip)
	call	wire_sync_event_mask
	movl	$49176, %esi
	xorl	%edi, %edi
	call	xsetmode
	movl	$32768, %esi
	.p2align 4
.L1289:
	movl	%ebp, %edi
	call	xsetmode
	jmp	.L1294
.L1219:
	andq	$-65, 200+xw(%rip)
	call	wire_sync_event_mask
	movl	$49176, %esi
	xorl	%edi, %edi
	call	xsetmode
	movl	$16, %esi
	jmp	.L1289
.L1220:
	andq	$-65, 200+xw(%rip)
	call	wire_sync_event_mask
	movl	$49176, %esi
	xorl	%edi, %edi
	call	xsetmode
	movl	$8, %esi
	jmp	.L1289
.L1214:
	movl	$1024, %esi
	jmp	.L1289
.L1216:
	movl	$512, %esi
	jmp	.L1289
.L1217:
	movl	$8192, %esi
	jmp	.L1289
.L1303:
	cmpl	$47, %edx
	ja	.L1208
	movl	%edx, %eax
	movslq	0(%r13,%rax,4), %rax
	addq	%r13, %rax
	jmp	*%rax
	.section	.rodata.tsetmode.constprop.0
	.align 4
	.align 4
.L1223:
	.long	.L1294-.L1223
	.long	.L1230-.L1223
	.long	.L1294-.L1223
	.long	.L1294-.L1223
	.long	.L1294-.L1223
	.long	.L1229-.L1223
	.long	.L1228-.L1223
	.long	.L1227-.L1223
	.long	.L1294-.L1223
	.long	.L1226-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1294-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1294-.L1223
	.long	.L1294-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1225-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1294-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1208-.L1223
	.long	.L1213-.L1223
	.section	.text.tsetmode.constprop.0
.L1225:
	movl	%ebp, %edi
	xorl	$1, %edi
	movl	$128, %esi
	addq	$4, %rbx
	call	xsetmode
	cmpq	%r15, %rbx
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1204
.L1226:
	andq	$-65, 200+xw(%rip)
	call	wire_sync_event_mask
	movl	$49176, %esi
	xorl	%edi, %edi
	call	xsetmode
	movl	$16384, %esi
	jmp	.L1289
.L1227:
	testl	%ebp, %ebp
	movl	76+term(%rip), %eax
	je	.L1237
	addq	$4, %rbx
	orl	$1, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1204
.L1228:
	testl	%ebp, %ebp
	movzbl	56+term(%rip), %eax
	jne	.L1305
	andl	$-3, %eax
	movb	%al, 56+term(%rip)
	xorl	%esi, %esi
.L1235:
	xorl	%edi, %edi
	addq	$4, %rbx
	call	tmoveto
	cmpq	%r15, %rbx
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1204
.L1229:
	movl	$32, %esi
	jmp	.L1289
.L1230:
	movl	$256, %esi
	jmp	.L1289
.L1305:
	orl	$2, %eax
	movl	68+term(%rip), %esi
	movb	%al, 56+term(%rip)
	jmp	.L1235
.L1237:
	addq	$4, %rbx
	andl	$-2, %eax
	cmpq	%r15, %rbx
	movl	%eax, 76+term(%rip)
	jnb	.L1202
	movl	(%rbx), %edx
	jmp	.L1204
.L1304:
	movl	term(%rip), %eax
	xorl	%esi, %esi
	leal	-1(%rax), %ecx
	movl	4+term(%rip), %eax
	xorl	%edi, %edi
	leal	-1(%rax), %edx
	movl	%r8d, 12(%rsp)
	call	tclearregion
	movl	12(%rsp), %r8d
	jmp	.L1253
	.size	tsetmode.constprop.0, .-tsetmode.constprop.0
	.section	.text.xsetcursor,"ax",@progbits
	.p2align 4
	.globl	xsetcursor
	.type	xsetcursor, @function
xsetcursor:
	cmpl	$7, %edi
	movl	$1, %eax
	ja	.L1306
	movl	%edi, 28+win(%rip)
	movb	$1, cursor_dirty(%rip)
	xorl	%eax, %eax
.L1306:
	ret
	.size	xsetcursor, .-xsetcursor
	.section	.text.xbell,"ax",@progbits
	.p2align 4
	.globl	xbell
	.type	xbell, @function
xbell:
	testb	$2, 24+win(%rip)
	jne	.Lxbell_ret
	xorl	%edi, %edi              # percent = 0
	call	wire_bell
	movl	$1, %edi
	jmp	xseturgency
.Lxbell_ret:
	ret
	.size	xbell, .-xbell
	.section	.rodata.tputc.str1.1,"aMS",@progbits,1
.LC75:
	.string	"erresc: unknown csi "
	.section	.rodata.tputc.str1.8,"aMS",@progbits,1
	.align 8
.LC76:
	.string	"erresc(default): gfx attr %d unknown\n"
	.section	.rodata.tputc.str1.1
.LC77:
	.string	"\033[0n"
.LC78:
	.string	"\033[%i;%iR"
.LC_DECRQM_PRIV:
	.string	"\033[?%d;%d$y"
.LC_DECRQM_ANSI:
	.string	"\033[%d;%d$y"
	.section	.rodata.tputc.str1.8
	.align 8
.LC79:
	.string	"esc unhandled charset: ESC ( %c\n"
	.align 8
.LC80:
	.string	"erresc: unknown sequence ESC 0x%02X '%c'\n"
	.section	.text.unlikely.tputc,"ax",@progbits
.LCOLDB83:
	.section	.text.tputc,"ax",@progbits
.LHOTB83:
	.p2align 4
	.type	tputc, @function
tputc:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-88(%rsp), %rsp
	cmpl	$31, %edi
	movq	%fs:40, %r14
	movq	%r14, 72(%rsp)
	movl	%edi, %r14d
	movl	76+term(%rip), %r8d
	jbe	.L1560
	cmpl	$127, %r14d
	je	.L1560
	leal	-128(%r14), %r9d
	xorl	%r13d, %r13d
	cmpl	$31, %r9d
	jbe	.L1642
	cmpl	$126, %r14d
	ja	.L1643
	.p2align 4
.L1315:
	andl	$32, %r8d
	movb	%r14b, 28(%rsp)
	jne	.L1317
	movl	$1, (%rsp)
	movl	$1, %r12d
.L1328:
	movl	80+term(%rip), %eax
	testb	$4, %al
	je	.L1334
	cmpl	$27, %r14d
	ja	.L1562
	cmpl	$6, %r14d
	jbe	.L1322
	movl	$218103936, %edx
	btq	%r14, %rdx
	jnc	.L1322
.L1335:
	andl	$-6, %eax
	orl	$16, %eax
	movl	%eax, 80+term(%rip)
.L1334:
	testl	%r13d, %r13d
	movl	80+term(%rip), %edx
	jne	.L1331
.L1326:
	movl	%edx, %eax
	andl	$1, %eax
	leaq	term(%rip), %rbp
	movl	%eax, (%rsp)
	jne	.L1644
	movl	48+term(%rip), %r8d
	movslq	52+term(%rip), %rsi
	cmpl	$-1, 28+sel(%rip)
	je	.L1538
	movl	%r8d, %edi
	call	selected
	testl	%eax, %eax
	je	.L1538
	movl	24+sel(%rip), %esi
	movl	16+sel(%rip), %edi
	movl	$0, sel(%rip)
	movl	$-1, 28+sel(%rip)
	call	tsetdirt
	movslq	52+term(%rip), %rsi
	movl	48+term(%rip), %r8d
.L1538:
	movslq	%r8d, %rdx
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	movq	8+term(%rip), %rdx
	movq	(%rdx,%rsi,8), %rdx
	leaq	(%rdx,%rax,2), %rbx
	movl	76+term(%rip), %eax
	testb	$1, %al
	je	.L1539
	testb	$1, 56+term(%rip)
	jne	.L1645
.L1539:
	testb	$2, %al
	movl	4+term(%rip), %edi
	leal	(%r12,%r8), %edx
	je	.L1540
	cmpl	%edi, %edx
	jl	.L1646
.L1540:
	cmpl	%edi, %edx
	jg	.L1541
	movl	52+term(%rip), %edx
.L1542:
	movl	%r14d, %edi
	movl	%r8d, %esi
	call	tsetchar.constprop.0
	cmpl	$2, %r12d
	movl	48+term(%rip), %edi
	movl	4+term(%rip), %eax
	movl	%r14d, 104+term(%rip)
	je	.L1647
.L1546:
	addl	%r12d, %edi
	cmpl	%eax, %edi
	jl	.L1648
	orb	$1, 56+term(%rip)
	.p2align 4
.L1312:
	movq	72(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1649
	leaq	88(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1560:
	cmpl	$126, %r14d
	movl	$1, %r13d
	jbe	.L1315
.L1643:
	testb	$64, %r8b
	je	.L1315
	leaq	28(%rsp), %rcx
	movq	%rcx, %rsi
	movl	%r14d, %edi
	movq	%rcx, 8(%rsp)
	call	utf8encode
	testl	%r13d, %r13d
	movq	8(%rsp), %rcx
	movl	%eax, (%rsp)
	jne	.L1650
	movl	%r14d, %edi
	movq	%rcx, 8(%rsp)
	call	fast_wcwidth
	movl	%eax, %r12d
	cmpl	$-1, %r12d
	movl	76+term(%rip), %eax
	movq	8(%rsp), %rcx
	je	.L1651
	testb	$32, %al
	jne	.L1327
	movl	80+term(%rip), %edx
	testb	$4, %dl
	je	.L1326
	.p2align 4
.L1322:
	movq	24+strescseq(%rip), %r12
	movslq	(%rsp), %rbx
	movq	16+strescseq(%rip), %rsi
	leaq	(%r12,%rbx), %rbp
	cmpq	%rsi, %rbp
	movq	8+strescseq(%rip), %rax
	jb	.L1337
	movabsq	$9223372036854775805, %rax
	cmpq	%rsi, %rax
	jb	.L1312
	movq	8+strescseq(%rip), %rdi
	addq	%rsi, %rsi
	movq	%rsi, 16+strescseq(%rip)
	call	*realloc@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L1652
	movq	%rax, 8+strescseq(%rip)
.L1337:
	leaq	28(%rsp), %rsi
	leaq	(%rax,%r12), %rdi
	movq	%rbx, %rdx
	call	*memmove@GOTPCREL(%rip)
	movq	%rbp, 24+strescseq(%rip)
	jmp	.L1312
.L1642:
	testb	$64, %r8b
	movl	$1, %r13d
	je	.L1315
	leaq	28(%rsp), %rcx
	movq	%rcx, %rsi
	movl	%r14d, %edi
	movq	%rcx, (%rsp)
	call	utf8encode
	andl	$32, %r8d
	movq	(%rsp), %rcx
	jne	.L1555
	movl	80+term(%rip), %eax
	testb	$4, %al
	je	.L1312
	andl	$-6, %eax
	orl	$16, %eax
	movl	%eax, 80+term(%rip)
	.p2align 4
.L1331:
	movl	76+term(%rip), %eax
	testb	$64, %al
	je	.L1341
	leal	-128(%r14), %edx
	cmpl	$31, %edx
	jbe	.L1312
.L1341:
	cmpb	$-97, %r14b
	ja	.L1342
	leaq	.L1344(%rip), %rcx
	movzbl	%r14b, %edx
	movslq	(%rcx,%rdx,4), %rdx
	addq	%rcx, %rdx
	jmp	*%rdx
	.section	.rodata.tputc,"a",@progbits
	.align 4
	.align 4
.L1344:
	.long	.L1638-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1638-.L1344
	.long	.L1342-.L1344
	.long	.L1357-.L1344
	.long	.L1356-.L1344
	.long	.L1355-.L1344
	.long	.L1354-.L1344
	.long	.L1354-.L1344
	.long	.L1354-.L1344
	.long	.L1353-.L1344
	.long	.L1352-.L1344
	.long	.L1352-.L1344
	.long	.L1342-.L1344
	.long	.L1638-.L1344
	.long	.L1342-.L1344
	.long	.L1638-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1351-.L1344
	.long	.L1342-.L1344
	.long	.L1350-.L1344
	.long	.L1349-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1638-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1347-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1346-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1343-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1345-.L1344
	.long	.L1342-.L1344
	.long	.L1342-.L1344
	.long	.L1343-.L1344
	.long	.L1343-.L1344
	.long	.L1343-.L1344
	.section	.text.tputc
.L1317:
	movl	iofd(%rip), %ebp
	cmpl	$-1, %ebp
	jne	.L1653
	movl	$1, (%rsp)
	movl	$1, %r12d
	jmp	.L1328
.L1644:
	testb	$2, %dl
	jne	.L1654
	testb	$64, %dl
	jne	.L1655
	testb	$8, %dl
	.p2align 4,,2
	jne	.L1656
	testb	$32, %dl
	.p2align 4,,2
	jne	.L1657
	leal	-35(%r14), %eax
	cmpb	$76, %al
	ja	.L1514
	leaq	.L1516(%rip), %rcx
	movzbl	%al, %eax
	movslq	(%rcx,%rax,4), %rax
	addq	%rcx, %rax
	jmp	*%rax
	.section	.rodata.tputc
	.align 4
	.align 4
.L1516:
	.long	.L1532-.L1516
	.long	.L1514-.L1516
	.long	.L1531-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1530-.L1516
	.long	.L1530-.L1516
	.long	.L1530-.L1516
	.long	.L1530-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1529-.L1516
	.long	.L1528-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1527-.L1516
	.long	.L1526-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1525-.L1516
	.long	.L1524-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1523-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1522-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1517-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1521-.L1516
	.long	.L1520-.L1516
	.long	.L1519-.L1516
	.long	.L1517-.L1516
	.long	.L1517-.L1516
	.long	.L1517-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1518-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1517-.L1516
	.long	.L1514-.L1516
	.long	.L1514-.L1516
	.long	.L1515-.L1516
	.long	.L1515-.L1516
	.section	.text.tputc
.L1653:
	movl	$1, %r12d
	movl	$1, (%rsp)
	leaq	28(%rsp), %rcx
.L1329:
	movslq	(%rsp), %r15
	movq	%rcx, %rbx
	jmp	.L1333
.L1658:
	addq	%rax, %rbx
	subq	%rax, %r15
	je	.L1328
.L1333:
	movq	%r15, %rdx
	movq	%rbx, %rsi
	movl	%ebp, %edi
	call	*write@GOTPCREL(%rip)
	testq	%rax, %rax
	jns	.L1658
	jmp	.L1332
.L1350:
	movl	52+term(%rip), %edx
	movl	48+term(%rip), %esi
	movl	$63, %edi
	call	tsetchar.constprop.0
.L1351:
	leaq	csiescseq(%rip), %rdx
	movl	$75, %ecx
	xorl	%eax, %eax
	movq	%rdx, %rdi
	rep stosq
	.p2align 4
.L1342:
	movl	80+term(%rip), %eax
	andl	$-21, %eax
	movl	%eax, 80+term(%rip)
.L1358:
	testl	%eax, %eax
	jne	.L1312
	movl	$0, 104+term(%rip)
	jmp	.L1312
.L1541:
	testb	$1, 76+term(%rip)
	jne	.L1659
	movl	52+term(%rip), %esi
	subl	%r12d, %edi
	call	tmoveto
.L1544:
	movslq	48+term(%rip), %rcx
	movslq	52+term(%rip), %rsi
	leaq	0(,%rcx,8), %rax
	subq	%rcx, %rax
	movq	%rcx, %r8
	movq	8+term(%rip), %rcx
	movq	%rsi, %rdx
	movq	(%rcx,%rsi,8), %rcx
	leaq	(%rcx,%rax,2), %rbx
	jmp	.L1542
.L1650:
	andl	$32, %r8d
	je	.L1660
	movl	iofd(%rip), %ebp
	cmpl	$-1, %ebp
	jne	.L1329
	movl	80+term(%rip), %eax
	testb	$4, %al
	je	.L1331
	.p2align 4
.L1562:
	leal	-128(%r14), %r9d
.L1330:
	cmpl	$31, %r9d
	ja	.L1322
	jmp	.L1335
.L1654:
	movq	512+csiescseq(%rip), %rax
	leaq	csiescseq(%rip), %r15
	movb	%r14b, (%r15,%rax)
	subl	$64, %r14d
	leaq	1(%rax), %r8
	cmpl	$62, %r14d
	movq	%r8, 512+csiescseq(%rip)
	jbe	.L1583
	cmpq	$510, %r8
	jbe	.L1312
.L1583:
	cmpb	$63, csiescseq(%rip)
	movl	$0, 80+term(%rip)
	movl	$0, 588+csiescseq(%rip)
	leaq	csiescseq(%rip), %rbx
	jne	.L1370
	movb	$1, 520+csiescseq(%rip)
	addq	$1, %rbx
.L1370:
	addq	%r15, %r8
	cmpq	%r8, %rbx
	movb	$0, 1(%r15,%rax)
	jnb	.L1371
	movl	$59, %r14d
	leaq	16(%rsp), %r12
	movabsq	$9223372036854775807, %r13
	jmp	.L1375
.L1570:
	movl	$58, %r14d
.L1373:
	movq	512+csiescseq(%rip), %r8
	movsbl	%cl, %r9d
	leaq	1(%rdx), %rax
	addq	%r15, %r8
	cmpl	%r14d, %r9d
	movq	%rax, %rbx
	jne	.L1374
	cmpl	$16, %esi
	je	.L1374
	cmpq	%r8, %rax
	jnb	.L1661
.L1375:
	movl	$10, %edx
	movq	$0, 16(%rsp)
	movq	%r12, %rsi
	movq	%rbx, %rdi
	call	*strtol@GOTPCREL(%rip)
	movq	16(%rsp), %rdx
	xorl	%ecx, %ecx
	cmpq	%rbx, %rdx
	je	.L1372
	leaq	(%rax,%r13), %rcx
	cmpq	$-3, %rcx
	movl	$-1, %ecx
	cmovbe	%eax, %ecx
.L1372:
	movslq	588+csiescseq(%rip), %rax
	cmpl	$59, %r14d
	leal	1(%rax), %esi
	movl	%esi, 588+csiescseq(%rip)
	movl	%ecx, 524(%r15,%rax,4)
	movzbl	(%rdx), %ecx
	jne	.L1570
	cmpb	$58, %cl
	movl	$58, %eax
	cmove	%eax, %r14d
	jmp	.L1373
.L1647:
	leal	1(%rdi), %edx
	orw	$512, 4(%rbx)
	cmpl	%eax, %edx
	jge	.L1546
	cmpw	$512, 18(%rbx)
	je	.L1662
.L1548:
	movl	$0, 14(%rbx)
	movl	48+term(%rip), %edi
	movw	$1024, 18(%rbx)
	jmp	.L1546
.L1648:
	movl	52+term(%rip), %esi
	call	tmoveto
	jmp	.L1312
.L1659:
	movl	$1, %edi
	call	tnewline
	.p2align 4,,3
	jmp	.L1544
.L1660:
	testb	$4, 80+term(%rip)
	jne	.L1322
	movl	76+term(%rip), %eax
	jmp	.L1341
.L1657:
	cmpb	$56, %r14b
	je	.L1663
	.p2align 4
.L1505:
	movl	$0, 80+term(%rip)
	jmp	.L1312
.L1651:
	testb	$32, %al
	jne	.L1324
	movl	80+term(%rip), %edx
	movl	$1, %r12d
	testb	$4, %dl
	je	.L1326
	jmp	.L1322
.L1514:
	call	*__ctype_b_loc@GOTPCREL(%rip)
	movq	%rax, %rdx
	movq	(%rdx), %rdx
	movzbl	%r14b, %eax
	testb	$64, 1(%rdx,%rax,2)
	je	.L1580
	movzbl	%r14b, %r14d
	movl	%r14d, %ecx
.L1537:
	movq	stderr(%rip), %rdi
	movl	%r14d, %edx
	leaq	.LC80(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	jmp	.L1505
.L1352:
	movzbl	%r14b, %r14d
	movl	$15, %eax
	subl	%r14d, %eax
	movl	%eax, 88+term(%rip)
.L1638:
	movl	80+term(%rip), %eax
	jmp	.L1358
.L1343:
	movzbl	%r14b, %edi
	call	tstrsequence
	movl	80+term(%rip), %eax
	jmp	.L1358
.L1354:
	movl	52+term(%rip), %ebx
	andl	$8, %eax
	cmpl	72+term(%rip), %ebx
	je	.L1664
	addl	$1, %ebx
.L1362:
	movl	48+term(%rip), %r10d
	xorl	%edi, %edi
	testl	%eax, %eax
	movl	%ebx, %esi
	cmove	%r10d, %edi
	call	tmoveto
	movl	80+term(%rip), %eax
	jmp	.L1358
.L1517:
	movzbl	%r14b, %edi
	call	tstrsequence
	jmp	.L1312
.L1530:
	movzbl	%r14b, %eax
	subl	$40, %eax
	orl	$8, %edx
	movl	%eax, 92+term(%rip)
	movl	%edx, 80+term(%rip)
	jmp	.L1312
.L1353:
	movl	52+term(%rip), %esi
	xorl	%edi, %edi
	call	tmoveto
	movl	80+term(%rip), %eax
	jmp	.L1358
.L1345:
	movq	vtiden(%rip), %rbx
	movq	%rbx, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rsi
	xorl	%edx, %edx
	movq	%rbx, %rdi
	call	ttywrite
	jmp	.L1342
.L1347:
	movl	52+term(%rip), %ebx
	cmpl	72+term(%rip), %ebx
	je	.L1665
	addl	$1, %ebx
.L1366:
	movl	%ebx, %esi
	xorl	%edi, %edi
	call	tmoveto
	jmp	.L1342
.L1349:
	leaq	csiescseq(%rip), %rdx
	xorl	%eax, %eax
	movl	$75, %ecx
	movq	%rdx, %rdi
	rep stosq
	movl	80+term(%rip), %eax
	andl	$-43, %eax
	orl	$1, %eax
	movl	%eax, 80+term(%rip)
	jmp	.L1312
.L1346:
	movslq	48+term(%rip), %rdx
	movq	96+term(%rip), %rax
	movl	$1, (%rax,%rdx,4)
	jmp	.L1342
.L1355:
	movl	48+term(%rip), %eax
	movl	4+term(%rip), %ecx
	cmpl	%ecx, %eax
	jnb	.L1359
	addl	$1, %eax
	cmpl	%ecx, %eax
	jnb	.L1359
	movq	96+term(%rip), %rsi
	movl	%eax, %edx
	leaq	(%rsi,%rdx,4), %rdx
	jmp	.L1360
	.p2align 5
.L1666:
	addl	$1, %eax
	addq	$4, %rdx
	cmpl	%ecx, %eax
	jnb	.L1359
.L1360:
	movl	(%rdx), %r11d
	testl	%r11d, %r11d
	je	.L1666
.L1359:
	subl	$1, %ecx
	cmpl	%eax, %ecx
	cmova	%eax, %ecx
	movl	80+term(%rip), %eax
	movl	%ecx, 48+term(%rip)
	jmp	.L1358
.L1356:
	movl	48+term(%rip), %eax
	movl	52+term(%rip), %esi
	leal	-1(%rax), %edi
	call	tmoveto
	movl	80+term(%rip), %eax
	jmp	.L1358
.L1357:
	testb	$16, 80+term(%rip)
	je	.L1364
	call	strhandle
	jmp	.L1342
.L1515:
	movzbl	%r14b, %eax
	subl	$108, %eax
	movl	%eax, 88+term(%rip)
	jmp	.L1505
.L1522:
	movl	52+term(%rip), %edi
	cmpl	68+term(%rip), %edi
	je	.L1667
	leal	-1(%rdi), %esi
	movl	48+term(%rip), %edi
	call	tmoveto
	jmp	.L1505
.L1523:
	movslq	48+term(%rip), %rdx
	movq	96+term(%rip), %rax
	movl	$1, (%rax,%rdx,4)
	jmp	.L1505
.L1532:
	orl	$32, %edx
	movl	%edx, 80+term(%rip)
	jmp	.L1312
.L1531:
	orl	$64, %edx
	movl	%edx, 80+term(%rip)
	jmp	.L1312
.L1526:
	movl	$4, %esi
	xorl	%edi, %edi
	call	xsetmode
	jmp	.L1505
.L1527:
	movl	$4, %esi
	movl	$1, %edi
	call	xsetmode
	jmp	.L1505
.L1528:
	movzbl	76+term(%rip), %eax
	shrb	$2, %al
	andl	$1, %eax
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	c.6(%rip), %rax
	leaq	(%rax,%rdx,4), %rax
	movdqu	(%rax), %xmm0
	movl	20(%rax), %esi
	movdqa	%xmm0, 32+term(%rip)
	movl	16(%rax), %edi
	movdqu	12(%rax), %xmm0
	movdqu	%xmm0, 44+term(%rip)
	call	tmoveto
	jmp	.L1505
.L1529:
	movzbl	76+term(%rip), %eax
	movdqa	32+term(%rip), %xmm0
	shrb	$2, %al
	andl	$1, %eax
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	c.6(%rip), %rax
	leaq	(%rax,%rdx,4), %rax
	movdqu	%xmm0, (%rax)
	movdqu	44+term(%rip), %xmm0
	movdqu	%xmm0, 12(%rax)
	jmp	.L1505
.L1518:
	call	treset
	xorl	%edi, %edi
	call	xsettitle
	call	xloadcols
	movl	$128, %esi
	xorl	%edi, %edi
	call	xsetmode
	jmp	.L1505
.L1519:
	andl	$16, %edx
	je	.L1505
	.p2align 4,,8
	call	strhandle
	.p2align 4,,5
	jmp	.L1505
.L1520:
	orl	$2, %edx
	movl	%edx, 80+term(%rip)
	jmp	.L1312
.L1521:
	movq	vtiden(%rip), %rbx
	movq	%rbx, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rsi
	xorl	%edx, %edx
	movq	%rbx, %rdi
	call	ttywrite
	jmp	.L1505
.L1524:
	movl	52+term(%rip), %ebx
	cmpl	72+term(%rip), %ebx
	je	.L1668
	addl	$1, %ebx
.L1535:
	movl	%ebx, %esi
	xorl	%edi, %edi
	call	tmoveto
	jmp	.L1505
.L1525:
	movl	52+term(%rip), %eax
	cmpl	72+term(%rip), %eax
	je	.L1669
	movl	48+term(%rip), %edi
	leal	1(%rax), %esi
	call	tmoveto
	jmp	.L1505
.L1661:
	movzbl	1(%rdx), %ecx
	movq	%rax, %rdx
	leaq	1(%rax), %rax
.L1374:
	cmpq	%r8, %rax
	movb	%cl, 592+csiescseq(%rip)
	jnb	.L1376
	movzbl	1(%rdx), %edx
	subl	$32, %ecx
	cmpb	$85, %cl
	movb	%dl, 593+csiescseq(%rip)
	ja	.L1411
	leaq	.L1379(%rip), %rsi
	movzbl	%cl, %ecx
	movslq	(%rsi,%rcx,4), %rax
	addq	%rsi, %rax
	jmp	*%rax
	.section	.rodata.tputc
	.align 4
	.align 4
.L1379:
	.long	.L1410-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.Ldecrqm-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1409-.L1379
	.long	.L1408-.L1379
	.long	.L1389-.L1379
	.long	.L1393-.L1379
	.long	.L1407-.L1379
	.long	.L1406-.L1379
	.long	.L1405-.L1379
	.long	.L1394-.L1379
	.long	.L1388-.L1379
	.long	.L1404-.L1379
	.long	.L1403-.L1379
	.long	.L1402-.L1379
	.long	.L1401-.L1379
	.long	.L1400-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1399-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1398-.L1379
	.long	.L1397-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1396-.L1379
	.long	.L1411-.L1379
	.long	.L1395-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1394-.L1379
	.long	.L1393-.L1379
	.long	.L1392-.L1379
	.long	.L1391-.L1379
	.long	.L1390-.L1379
	.long	.L1389-.L1379
	.long	.L1388-.L1379
	.long	.L1387-.L1379
	.long	.L1386-.L1379
	.long	.L1385-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1384-.L1379
	.long	.L1383-.L1379
	.long	.L1382-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1411-.L1379
	.long	.L1381-.L1379
	.long	.L1380-.L1379
	.long	.L1411-.L1379
	.long	.L1378-.L1379
	.section	.text.tputc
.L1411:
	movq	stderr(%rip), %rcx
	movl	$20, %edx
	movl	$1, %esi
	leaq	.LC75(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	call	csidump
	jmp	.L1312
.Ldecrqm:
	cmpb	$112, 593+csiescseq(%rip)
	jne	.L1411
	movl	524+csiescseq(%rip), %ecx
	xorl	%r8d, %r8d
	leaq	.LC_DECRQM_ANSI(%rip), %rdx
	cmpb	$0, 520+csiescseq(%rip)
	je	.Ldecrqm_reply
	leaq	.LC_DECRQM_PRIV(%rip), %rdx
	cmpl	$2026, %ecx
	jne	1f
	movl	$2, %r8d
	movl	$1, %eax
	testb	$4, 26+win(%rip)
	cmovne	%eax, %r8d
	jmp	.Ldecrqm_reply
1:	cmpl	$2004, %ecx
	jne	.Ldecrqm_reply
	movl	$2, %r8d
	movl	$1, %eax
	testb	$1, 26+win(%rip)
	cmovne	%eax, %r8d
.Ldecrqm_reply:
	leaq	32(%rsp), %rbx
	movq	%rbx, %rdi
	movl	$40, %esi
	xorl	%eax, %eax
	call	*snprintf@GOTPCREL(%rip)
	movslq	%eax, %rsi
	xorl	%edx, %edx
	movq	%rbx, %rdi
	call	ttywrite
	jmp	.L1312
.L1388:
	movl	524+csiescseq(%rip), %edx
	movl	(%rsp), %ecx
	movl	528+csiescseq(%rip), %eax
	testl	%edx, %edx
	movl	68+term(%rip), %ebp
	cmove	%ecx, %edx
	testl	%eax, %eax
	movl	%edx, 524+csiescseq(%rip)
	cmove	%ecx, %eax
	leal	-1(%rax), %edi
	movl	%eax, 528+csiescseq(%rip)
	xorl	%eax, %eax
	testb	$2, 56+term(%rip)
	cmovne	%ebp, %eax
	leal	-1(%rdx,%rax), %esi
	call	tmoveto
	jmp	.L1312
.L1394:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %r12d
	testl	%eax, %eax
	movl	52+term(%rip), %esi
	cmove	%r12d, %eax
	leal	-1(%rax), %edi
	movl	%eax, 524+csiescseq(%rip)
	call	tmoveto
	jmp	.L1312
.L1393:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %ecx
	testl	%eax, %eax
	movl	52+term(%rip), %esi
	cmove	%ecx, %eax
	movl	%eax, 524+csiescseq(%rip)
	addl	48+term(%rip), %eax
	movl	%eax, %edi
	call	tmoveto
	jmp	.L1312
.L1389:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %r8d
	testl	%eax, %eax
	movl	48+term(%rip), %edi
	cmove	%r8d, %eax
	movl	%eax, 524+csiescseq(%rip)
	addl	52+term(%rip), %eax
	movl	%eax, %esi
	call	tmoveto
	jmp	.L1312
.L1405:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %r14d
	testl	%eax, %eax
	movl	52+term(%rip), %esi
	cmove	%r14d, %eax
	xorl	%edi, %edi
	subl	%eax, %esi
	movl	%eax, 524+csiescseq(%rip)
	call	tmoveto
	jmp	.L1312
.L1406:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %r15d
	testl	%eax, %eax
	cmove	%r15d, %eax
	xorl	%edi, %edi
	movl	%eax, 524+csiescseq(%rip)
	addl	52+term(%rip), %eax
	movl	%eax, %esi
	call	tmoveto
	jmp	.L1312
.L1407:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %edx
	testl	%eax, %eax
	movl	48+term(%rip), %edi
	cmove	%edx, %eax
	movl	52+term(%rip), %esi
	subl	%eax, %edi
	movl	%eax, 524+csiescseq(%rip)
	call	tmoveto
	jmp	.L1312
.L1408:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %r9d
	testl	%eax, %eax
	movl	52+term(%rip), %esi
	cmove	%r9d, %eax
	movl	48+term(%rip), %edi
	subl	%eax, %esi
	movl	%eax, 524+csiescseq(%rip)
	call	tmoveto
	jmp	.L1312
.L1409:
	movl	524+csiescseq(%rip), %ecx
	testl	%ecx, %ecx
	jne	.L1413
	movl	(%rsp), %ecx
	movl	$1, 524+csiescseq(%rip)
.L1414:
	movl	4+term(%rip), %eax
	movl	%eax, %edx
	subl	48+term(%rip), %edx
	cmpl	%ecx, %edx
	cmovg	%ecx, %edx
.L1415:
	movslq	48+term(%rip), %rsi
	movslq	52+term(%rip), %rcx
	leal	(%rsi,%rdx), %ebx
	subl	%ebx, %eax
	movq	8+term(%rip), %rdx
	cltq
	movq	(%rdx,%rcx,8), %rcx
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	0(,%rsi,8), %rax
	subq	%rsi, %rax
	movq	%rsi, %rbp
	movslq	%ebx, %rsi
	leaq	(%rcx,%rax,2), %r8
	leaq	0(,%rsi,8), %rax
	subq	%rsi, %rax
	addq	%rdx, %rdx
	leaq	(%rcx,%rax,2), %rdi
	movq	%r8, %rsi
	call	*memmove@GOTPCREL(%rip)
	movl	52+term(%rip), %esi
	leal	-1(%rbx), %edx
	movl	%esi, %ecx
	movl	%ebp, %edi
	call	tclearregion
	jmp	.L1312
.L1403:
	movl	524+csiescseq(%rip), %eax
	cmpl	$1, %eax
	je	.L1444
	cmpl	$2, %eax
	je	.L1445
	testl	%eax, %eax
	jne	.L1411
	movl	4+term(%rip), %eax
	movl	52+term(%rip), %esi
	movl	48+term(%rip), %edi
	leal	-1(%rax), %edx
	movl	%esi, %ecx
	call	tclearregion
	movl	term(%rip), %ecx
	movl	52+term(%rip), %eax
	subl	$1, %ecx
	cmpl	%ecx, %eax
	jge	.L1312
	movl	4+term(%rip), %ebx
	leal	1(%rax), %esi
	leal	-1(%rbx), %edx
	xorl	%edi, %edi
	call	tclearregion
	jmp	.L1312
.L1399:
	movl	524+csiescseq(%rip), %edx
	testl	%edx, %edx
	jne	.L1454
	movl	(%rsp), %edx
	movl	$1, 524+csiescseq(%rip)
.L1455:
	movl	4+term(%rip), %eax
	movl	%eax, %ebx
	subl	48+term(%rip), %ebx
	cmpl	%edx, %ebx
	cmovg	%edx, %ebx
.L1456:
	movl	48+term(%rip), %esi
	movq	8+term(%rip), %rdx
	leal	(%rsi,%rbx), %ecx
	subl	%ecx, %eax
	movslq	52+term(%rip), %rdi
	cltq
	movq	(%rdx,%rdi,8), %rdi
	movslq	%ecx, %rcx
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	0(,%rcx,8), %rax
	subq	%rcx, %rax
	leaq	(%rdi,%rax,2), %r8
	movslq	%esi, %rax
	leaq	0(,%rax,8), %rcx
	subq	%rax, %rcx
	addq	%rdx, %rdx
	leaq	(%rdi,%rcx,2), %rdi
	movq	%r8, %rsi
	call	*memmove@GOTPCREL(%rip)
	movl	4+term(%rip), %eax
	movl	52+term(%rip), %esi
	leal	-1(%rax), %edx
	subl	%ebx, %eax
	movl	%eax, %edi
	movl	%esi, %ecx
	call	tclearregion
	jmp	.L1312
.L1400:
	movl	524+csiescseq(%rip), %esi
	movl	(%rsp), %r9d
	testl	%esi, %esi
	movl	52+term(%rip), %edi
	cmove	%r9d, %esi
	cmpl	%edi, 68+term(%rip)
	movl	%esi, 524+csiescseq(%rip)
	jg	.L1312
	cmpl	72+term(%rip), %edi
	jg	.L1312
	call	tscrollup
	.p2align 4,,2
	jmp	.L1312
.L1404:
	movl	524+csiescseq(%rip), %edi
	movl	(%rsp), %ebx
	testl	%edi, %edi
	cmove	%ebx, %edi
	movl	%edi, 524+csiescseq(%rip)
	call	tputtab
	jmp	.L1312
.L1401:
	movl	524+csiescseq(%rip), %esi
	movl	(%rsp), %r10d
	testl	%esi, %esi
	movl	52+term(%rip), %edi
	cmove	%r10d, %esi
	cmpl	%edi, 68+term(%rip)
	movl	%esi, 524+csiescseq(%rip)
	jg	.L1312
	cmpl	72+term(%rip), %edi
	jg	.L1312
	call	tscrolldown
	.p2align 4,,2
	jmp	.L1312
.L1402:
	movl	524+csiescseq(%rip), %eax
	cmpl	$1, %eax
	je	.L1641
	cmpl	$2, %eax
	je	.L1448
	testl	%eax, %eax
	jne	.L1312
	movl	52+term(%rip), %esi
	movl	4+term(%rip), %eax
	movl	48+term(%rip), %edi
	leal	-1(%rax), %edx
	movl	%esi, %ecx
	call	tclearregion
	jmp	.L1312
.L1378:
	cmpb	$0, 520+csiescseq(%rip)
	jne	.L1411
	movzbl	76+term(%rip), %eax
	leaq	c.6(%rip), %rdx
	shrb	$2, %al
	andl	$1, %eax
	imulq	$28, %rax, %rax
	addq	%rdx, %rax
	movdqu	(%rax), %xmm0
	movl	20(%rax), %esi
	movdqa	%xmm0, 32+term(%rip)
	movl	16(%rax), %edi
	movdqu	12(%rax), %xmm0
	movdqu	%xmm0, 44+term(%rip)
	call	tmoveto
	jmp	.L1312
.L1380:
	movzbl	76+term(%rip), %eax
	movdqa	32+term(%rip), %xmm0
	shrb	$2, %al
	andl	$1, %eax
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	c.6(%rip), %rax
	leaq	(%rax,%rdx,4), %rax
	movdqu	%xmm0, (%rax)
	movdqu	44+term(%rip), %xmm0
	movdqu	%xmm0, 12(%rax)
	jmp	.L1312
.L1387:
	movl	524+csiescseq(%rip), %eax
	testl	%eax, %eax
	je	.L1437
	cmpl	$3, %eax
	jne	.L1411
	movslq	4+term(%rip), %rdx
	movq	96+term(%rip), %rdi
	salq	$2, %rdx
	xorl	%esi, %esi
	call	*memset@GOTPCREL(%rip)
	jmp	.L1312
.L1390:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %ecx
	testl	%eax, %eax
	movl	68+term(%rip), %esi
	cmove	%ecx, %eax
	xorl	%edx, %edx
	testb	$2, 56+term(%rip)
	movl	48+term(%rip), %edi
	cmovne	%esi, %edx
	movl	%eax, 524+csiescseq(%rip)
	leal	-1(%rax,%rdx), %esi
	call	tmoveto
	jmp	.L1312
.L1383:
	movl	588+csiescseq(%rip), %ebp
	xorl	%eax, %eax
	testl	%ebp, %ebp
	movl	$0, 16(%rsp)
	leaq	524+csiescseq(%rip), %rbx
	leaq	.L1463(%rip), %r12
	jle	.L1312
.L1460:
	cltq
	movl	(%rbx,%rax,4), %edx
	cmpl	$58, %edx
	ja	.L1461
	movl	%edx, %eax
	movslq	(%r12,%rax,4), %rax
	addq	%r12, %rax
	jmp	*%rax
	.section	.rodata.tputc
	.align 4
	.align 4
.L1463:
	.long	.L1483-.L1463
	.long	.L1482-.L1463
	.long	.L1481-.L1463
	.long	.L1480-.L1463
	.long	.L1479-.L1463
	.long	.L1478-.L1463
	.long	.L1478-.L1463
	.long	.L1477-.L1463
	.long	.L1476-.L1463
	.long	.L1475-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1474-.L1463
	.long	.L1473-.L1463
	.long	.L1472-.L1463
	.long	.L1471-.L1463
	.long	.L1461-.L1463
	.long	.L1470-.L1463
	.long	.L1469-.L1463
	.long	.L1468-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1467-.L1463
	.long	.L1466-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1465-.L1463
	.long	.L1464-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1461-.L1463
	.long	.L1462-.L1463
	.section	.text.tputc
.L1461:
	leal	-30(%rdx), %eax
	cmpl	$7, %eax
	jbe	.L1639
	leal	-40(%rdx), %eax
	cmpl	$7, %eax
	jbe	.L1640
	leal	-90(%rdx), %eax
	cmpl	$7, %eax
	ja	.L1489
	subl	$82, %edx
	movl	%edx, 38+term(%rip)
.L1484:
	movl	16(%rsp), %eax
	addl	$1, %eax
	cmpl	%eax, %ebp
	movl	%eax, 16(%rsp)
	jg	.L1460
	jmp	.L1312
.L1384:
	movsbl	520+csiescseq(%rip), %edi
	movl	588+csiescseq(%rip), %edx
	xorl	%esi, %esi
	call	tsetmode.constprop.0
	jmp	.L1312
.L1385:
	movl	524+csiescseq(%rip), %ebx
	cmpl	$5, %ebx
	ja	.L1312
	leaq	.L1420(%rip), %rdx
	movl	%ebx, %eax
	movslq	(%rdx,%rax,4), %rax
	addq	%rdx, %rax
	jmp	*%rax
	.section	.rodata.tputc
	.align 4
	.align 4
.L1420:
	.long	.L1424-.L1420
	.long	.L1423-.L1420
	.long	.L1422-.L1420
	.long	.L1312-.L1420
	.long	.L1421-.L1420
	.long	.L1419-.L1420
	.section	.text.tputc
.L1386:
	movsbl	520+csiescseq(%rip), %edi
	movl	588+csiescseq(%rip), %edx
	movl	$1, %esi
	call	tsetmode.constprop.0
	jmp	.L1312
.L1381:
	cmpb	$0, 520+csiescseq(%rip)
	jne	.L1411
	movl	524+csiescseq(%rip), %eax
	movl	528+csiescseq(%rip), %edx
	testl	%eax, %eax
	je	.L1495
	testl	%edx, %edx
	jne	.L1496
.L1553:
	movl	term(%rip), %edx
.L1496:
	subl	$1, %eax
	movl	%edx, 528+csiescseq(%rip)
	leal	-1(%rdx), %esi
	jns	.L1551
	testl	%esi, %esi
	js	.L1670
	movl	term(%rip), %edx
	cmpl	%edx, %esi
	jge	.L1582
	movl	%esi, %eax
	xorl	%esi, %esi
.L1500:
	testb	$2, 56+term(%rip)
	movl	%esi, 68+term(%rip)
	movl	%eax, 72+term(%rip)
	jne	.L1501
	xorl	%esi, %esi
.L1501:
	xorl	%edi, %edi
	call	tmoveto
	jmp	.L1312
.L1382:
	movl	524+csiescseq(%rip), %eax
	cmpl	$5, %eax
	je	.L1492
	cmpl	$6, %eax
	jne	.L1411
	movl	52+term(%rip), %eax
	leaq	32(%rsp), %rbx
	leal	1(%rax), %ecx
	movl	48+term(%rip), %eax
	movq	%rbx, %rdi
	leal	1(%rax), %r8d
	leaq	.LC78(%rip), %rdx
	movl	$40, %esi
	xorl	%eax, %eax
	call	*snprintf@GOTPCREL(%rip)
	movslq	%eax, %rsi
	xorl	%edx, %edx
	movq	%rbx, %rdi
	call	ttywrite
	jmp	.L1312
.L1395:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %edi
	testl	%eax, %eax
	cmove	%edi, %eax
	movl	%eax, 524+csiescseq(%rip)
	negl	%eax
	movl	%eax, %edi
	call	tputtab
	jmp	.L1312
.L1391:
	movl	524+csiescseq(%rip), %edi
	testl	%edi, %edi
	jne	.L1312
	movq	vtiden(%rip), %rbx
	movq	%rbx, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rsi
	xorl	%edx, %edx
	movq	%rbx, %rdi
	call	ttywrite
	jmp	.L1312
.L1392:
	movdqa	.LC81(%rip), %xmm1
	movd	524+csiescseq(%rip), %xmm0
	pminsd	%xmm1, %xmm0
	movdqa	.LC82(%rip), %xmm1
	movl	104+term(%rip), %esi
	pmaxsd	%xmm1, %xmm0
	testl	%esi, %esi
	movd	%xmm0, 524+csiescseq(%rip)
	je	.L1312
	pcmpeqd	%xmm1, %xmm1
	paddd	%xmm1, %xmm0
	movd	%xmm0, 524+csiescseq(%rip)
.L1432:
	movl	104+term(%rip), %edi
	call	tputc
	movl	524+csiescseq(%rip), %eax
	leal	-1(%rax), %edx
	testl	%eax, %eax
	movl	%edx, 524+csiescseq(%rip)
	jg	.L1432
	jmp	.L1312
.L1397:
	movl	524+csiescseq(%rip), %esi
	movl	(%rsp), %r11d
	testl	%esi, %esi
	movl	68+term(%rip), %edi
	cmove	%r11d, %esi
	movl	%esi, 524+csiescseq(%rip)
	call	tscrolldown
	jmp	.L1312
.L1398:
	cmpb	$0, 520+csiescseq(%rip)
	jne	.L1312
	movl	524+csiescseq(%rip), %esi
	movl	68+term(%rip), %edi
	testl	%esi, %esi
	cmove	(%rsp), %esi
	movl	%esi, 524+csiescseq(%rip)
	call	tscrollup
	jmp	.L1312
.L1396:
	movl	524+csiescseq(%rip), %eax
	movl	(%rsp), %r8d
	testl	%eax, %eax
	movl	52+term(%rip), %esi
	cmove	%r8d, %eax
	movl	48+term(%rip), %edi
	movl	%esi, %ecx
	leal	-1(%rax,%rdi), %edx
	movl	%eax, 524+csiescseq(%rip)
	call	tclearregion
	jmp	.L1312
.L1410:
	cmpb	$113, %dl
	jne	.L1411
	movl	524+csiescseq(%rip), %eax
	cmpl	$7, %eax
	ja	.L1411
	movl	%eax, 28+win(%rip)
	movb	$1, cursor_dirty(%rip)
	jmp	.L1312
.L1478:
	orw	$16, 36+term(%rip)
	jmp	.L1484
.L1462:
	leaq	16(%rsp), %rdi
	movl	%ebp, %esi
	call	tdefcolor.constprop.0
	jmp	.L1484
.L1464:
	movl	defaultbg(%rip), %eax
.L1640:
	movl	%eax, 42+term(%rip)
	jmp	.L1484
.L1465:
	leaq	16(%rsp), %rdi
	movl	%ebp, %esi
	call	tdefcolor.constprop.0
	cmpl	$-1, %eax
	jne	.L1640
	jmp	.L1484
.L1466:
	movl	defaultfg(%rip), %eax
.L1639:
	movl	%eax, 38+term(%rip)
	jmp	.L1484
.L1467:
	leaq	16(%rsp), %rdi
	movl	%ebp, %esi
	call	tdefcolor.constprop.0
	cmpl	$-1, %eax
	jne	.L1639
	jmp	.L1484
.L1479:
	orw	$8, 36+term(%rip)
	jmp	.L1484
.L1476:
	orw	$64, 36+term(%rip)
	jmp	.L1484
.L1477:
	orw	$32, 36+term(%rip)
	jmp	.L1484
.L1480:
	orw	$4, 36+term(%rip)
	jmp	.L1484
.L1481:
	orw	$2, 36+term(%rip)
	jmp	.L1484
.L1482:
	orw	$1, 36+term(%rip)
	jmp	.L1484
.L1483:
	movl	defaultfg(%rip), %eax
	andw	$-256, 36+term(%rip)
	movl	%eax, 38+term(%rip)
	movl	defaultbg(%rip), %eax
	movl	%eax, 42+term(%rip)
	jmp	.L1484
.L1468:
	andw	$-129, 36+term(%rip)
	jmp	.L1484
.L1469:
	andw	$-65, 36+term(%rip)
	jmp	.L1484
.L1470:
	andw	$-33, 36+term(%rip)
	jmp	.L1484
.L1471:
	andw	$-17, 36+term(%rip)
	jmp	.L1484
.L1472:
	andw	$-9, 36+term(%rip)
	jmp	.L1484
.L1473:
	andw	$-5, 36+term(%rip)
	jmp	.L1484
.L1474:
	andw	$-4, 36+term(%rip)
	jmp	.L1484
.L1475:
	orw	$128, 36+term(%rip)
	jmp	.L1484
.L1419:
	orl	$32, 76+term(%rip)
	jmp	.L1312
.L1421:
	andl	$-33, 76+term(%rip)
	jmp	.L1312
.L1422:
	call	getsel
	testq	%rax, %rax
	movq	%rax, %rbp
	je	.L1312
	movl	iofd(%rip), %r12d
	cmpl	$-1, %r12d
	je	.L1429
	movq	%rax, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rbx
	movq	%rbp, %r13
	jmp	.L1428
.L1431:
	movq	%rbx, %rdx
	movq	%r13, %rsi
	movl	%r12d, %edi
	call	*write@GOTPCREL(%rip)
	testq	%rax, %rax
	js	.L1430
	subq	%rax, %rbx
	addq	%rax, %r13
.L1428:
	testq	%rbx, %rbx
	jne	.L1431
.L1429:
	movq	%rbp, %rdi
	call	*free@GOTPCREL(%rip)
	jmp	.L1312
.L1423:
	movl	52+term(%rip), %edi
	call	tdumpline
	.p2align 4,,2
	jmp	.L1312
.L1424:
	cmpl	$0, term(%rip)
	jle	.L1312
.L1425:
	movl	%ebx, %edi
	addl	$1, %ebx
	call	tdumpline
	cmpl	0(%rbp), %ebx
	jl	.L1425
	jmp	.L1312
.L1646:
	subl	%r8d, %edi
	subl	%r12d, %edi
	movslq	%edi, %rax
	movslq	%r12d, %rcx
	leaq	0(,%rax,8), %rdx
	subq	%rax, %rdx
	leaq	0(,%rcx,8), %rax
	subq	%rcx, %rax
	addq	%rdx, %rdx
	leaq	(%rbx,%rax,2), %rdi
	movq	%rbx, %rsi
	call	*memmove@GOTPCREL(%rip)
	movl	48+term(%rip), %r8d
	movl	4+term(%rip), %edi
	andw	$-513, 4(%rbx)
	leal	(%r12,%r8), %edx
	jmp	.L1540
.L1645:
	orw	$256, 4(%rbx)
	movl	$1, %edi
	call	tnewline
	movslq	48+term(%rip), %rdx
	movslq	52+term(%rip), %rcx
	leaq	0(,%rdx,8), %rax
	subq	%rdx, %rax
	movq	%rdx, %r8
	movq	8+term(%rip), %rdx
	movq	(%rdx,%rcx,8), %rdx
	leaq	(%rdx,%rax,2), %rbx
	movl	76+term(%rip), %eax
	jmp	.L1539
.L1555:
	movl	iofd(%rip), %ebp
	movl	%eax, (%rsp)
	cmpl	$-1, %ebp
	jne	.L1329
	movl	80+term(%rip), %eax
	testb	$4, %al
	jne	.L1330
	jmp	.L1331
.L1655:
	cmpb	$71, %r14b
	je	.L1671
	cmpb	$64, %r14b
	.p2align 4,,3
	jne	.L1505
	andl	$-65, 76+term(%rip)
	jmp	.L1505
.L1376:
	subl	$64, %ecx
	cmpb	$53, %cl
	movb	$0, 593+csiescseq(%rip)
	ja	.L1411
	leaq	.L1554(%rip), %rdx
	movzbl	%cl, %ecx
	movslq	(%rdx,%rcx,4), %rax
	addq	%rdx, %rax
	jmp	*%rax
	.section	.rodata.tputc
	.align 4
	.align 4
.L1554:
	.long	.L1409-.L1554
	.long	.L1408-.L1554
	.long	.L1389-.L1554
	.long	.L1393-.L1554
	.long	.L1407-.L1554
	.long	.L1406-.L1554
	.long	.L1405-.L1554
	.long	.L1394-.L1554
	.long	.L1388-.L1554
	.long	.L1404-.L1554
	.long	.L1403-.L1554
	.long	.L1402-.L1554
	.long	.L1401-.L1554
	.long	.L1400-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1399-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1398-.L1554
	.long	.L1397-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1396-.L1554
	.long	.L1411-.L1554
	.long	.L1395-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1394-.L1554
	.long	.L1393-.L1554
	.long	.L1392-.L1554
	.long	.L1391-.L1554
	.long	.L1390-.L1554
	.long	.L1389-.L1554
	.long	.L1388-.L1554
	.long	.L1387-.L1554
	.long	.L1386-.L1554
	.long	.L1385-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1384-.L1554
	.long	.L1383-.L1554
	.long	.L1382-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1411-.L1554
	.long	.L1381-.L1554
	.long	.L1380-.L1554
	.long	.L1411-.L1554
	.long	.L1378-.L1554
	.section	.text.tputc
.L1656:
	movsbl	%r14b, %r14d
	leaq	cs.5(%rip), %rbx
	movl	%r14d, %esi
	movq	%rbx, %rdi
	call	*strchr@GOTPCREL(%rip)
	testq	%rax, %rax
	je	.L1672
	subq	%rbx, %rax
	leaq	vcs.4(%rip), %rcx
	movslq	92+term(%rip), %rdx
	movl	(%rcx,%rax,4), %eax
	movb	%al, 84(%rbp,%rdx)
	jmp	.L1505
.L1327:
	movl	iofd(%rip), %ebp
	cmpl	$-1, %ebp
	jne	.L1329
	movl	80+term(%rip), %eax
	testb	$4, %al
	movl	%eax, %edx
	je	.L1326
	jmp	.L1562
.L1662:
	addl	$2, %edi
	cmpl	%eax, %edi
	jge	.L1548
	movl	$32, 28(%rbx)
	andw	$-1025, 32(%rbx)
	jmp	.L1548
.L1663:
	movl	4+term(%rip), %edx
	xorl	%r12d, %r12d
	testl	%edx, %edx
	jle	.L1505
	.p2align 4
.L1511:
	movl	0(%rbp), %eax
	xorl	%ebx, %ebx
	testl	%eax, %eax
	jle	.L1513
	.p2align 4
.L1512:
	movl	%ebx, %edx
	movl	%r12d, %esi
	movl	$69, %edi
	addl	$1, %ebx
	call	tsetchar.constprop.0
	cmpl	0(%rbp), %ebx
	jl	.L1512
.L1513:
	addl	$1, %r12d
	cmpl	4+term(%rip), %r12d
	jl	.L1511
	jmp	.L1505
.L1324:
	movl	iofd(%rip), %ebp
	cmpl	$-1, %ebp
	jne	.L1561
	movl	80+term(%rip), %edx
	movl	$1, %r12d
	testb	$4, %dl
	movl	%edx, %eax
	jne	.L1562
	jmp	.L1326
.L1671:
	orl	$64, 76+term(%rip)
	jmp	.L1505
.L1364:
	call	xbell
	jmp	.L1342
.L1561:
	movl	$1, %r12d
	.p2align 4,,2
	jmp	.L1329
.L1672:
	movq	stderr(%rip), %rdi
	movl	%r14d, %edx
	leaq	.LC79(%rip), %rsi
	call	*fprintf@GOTPCREL(%rip)
	jmp	.L1505
.L1665:
	movl	68+term(%rip), %edi
	movl	$1, %esi
	call	tscrollup
	jmp	.L1366
.L1664:
	movl	68+term(%rip), %edi
	movl	$1, %esi
	movl	%eax, (%rsp)
	call	tscrollup
	movl	(%rsp), %eax
	jmp	.L1362
.L1371:
	movzbl	(%rbx), %ecx
	movq	%rbx, %rdx
	leaq	1(%rbx), %rax
	jmp	.L1374
.L1580:
	movl	$46, %ecx
	movzbl	%r14b, %r14d
	jmp	.L1537
.L1669:
	movl	68+term(%rip), %edi
	movl	$1, %esi
	call	tscrollup
	jmp	.L1505
.L1667:
	movl	$1, %esi
	call	tscrolldown
	.p2align 4,,3
	jmp	.L1505
.L1668:
	movl	68+term(%rip), %edi
	movl	$1, %esi
	call	tscrollup
	jmp	.L1535
.L1454:
	jns	.L1455
	movl	4+term(%rip), %eax
	xorl	%ebx, %ebx
	.p2align 4,,3
	jmp	.L1456
.L1413:
	.p2align 4,,3
	jns	.L1414
	movl	4+term(%rip), %eax
	xorl	%edx, %edx
	jmp	.L1415
.L1437:
	movslq	48+term(%rip), %rdx
	movq	96+term(%rip), %rax
	xorl	%r13d, %r13d
	movl	%r13d, (%rax,%rdx,4)
	jmp	.L1312
.L1649:
	call	*__stack_chk_fail@GOTPCREL(%rip)
.L1492:
	xorl	%edx, %edx
	movl	$4, %esi
	leaq	.LC77(%rip), %rdi
	call	ttywrite
	jmp	.L1312
.L1551:
	movl	term(%rip), %edx
	cmpl	%edx, %eax
	jl	.L1498
	leal	-1(%rdx), %eax
.L1498:
	testl	%esi, %esi
	js	.L1577
	cmpl	%esi, %edx
	jg	.L1499
.L1558:
	leal	-1(%rdx), %esi
.L1499:
	cmpl	%eax, %esi
	jl	.L1500
	xchgl	%eax, %esi
	.p2align 4,,2
	jmp	.L1500
.L1495:
	testl	%edx, %edx
	movl	$1, 524+csiescseq(%rip)
	leal	-1(%rdx), %esi
	jne	.L1551
	movl	(%rsp), %eax
	jmp	.L1553
.L1444:
	movl	52+term(%rip), %esi
	testl	%esi, %esi
	jle	.L1446
	movl	4+term(%rip), %eax
	leal	-1(%rsi), %ecx
	leal	-1(%rax), %edx
	xorl	%esi, %esi
	xorl	%edi, %edi
	call	tclearregion
.L1641:
	movl	52+term(%rip), %esi
.L1446:
	movl	48+term(%rip), %edx
	movl	%esi, %ecx
	xorl	%edi, %edi
	call	tclearregion
	jmp	.L1312
.L1448:
	movl	52+term(%rip), %esi
	movl	4+term(%rip), %eax
	movl	%esi, %ecx
	leal	-1(%rax), %edx
	xorl	%edi, %edi
	call	tclearregion
	jmp	.L1312
.L1445:
	movl	term(%rip), %eax
	xorl	%esi, %esi
	leal	-1(%rax), %ecx
	movl	4+term(%rip), %eax
	xorl	%edi, %edi
	leal	-1(%rax), %edx
	call	tclearregion
	jmp	.L1312
.L1582:
	xorl	%eax, %eax
	jmp	.L1558
.L1670:
	xorl	%eax, %eax
	xorl	%esi, %esi
	.p2align 4,,5
	jmp	.L1500
.L1577:
	xorl	%esi, %esi
	.p2align 4,,3
	jmp	.L1499
.L1652:
	.p2align 4,,5
	call	xrealloc.part.0
.L1489:
	leal	-100(%rdx), %eax
	cmpl	$7, %eax
	ja	.L1490
	subl	$92, %edx
	movl	%edx, 42+term(%rip)
	jmp	.L1484
.L1490:
	movq	stderr(%rip), %rdi
	leaq	.LC76(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
	call	csidump
	jmp	.L1484
	.section	.text.unlikely.tputc
	.type	tputc.cold, @function
tputc.cold:
.L1430:
	.p2align 4,,8
	call	tprinter.part.0
	.p2align 4,,8
	jmp	.L1429
.L1332:
	.p2align 4,,8
	call	tprinter.part.0
	.p2align 4,,8
	jmp	.L1328
	.section	.text.tputc
	.size	tputc, .-tputc
	.section	.text.unlikely.tputc
	.size	tputc.cold, .-tputc.cold
.LCOLDE83:
	.section	.text.tputc
.LHOTE83:
	.section	.text.twrite,"ax",@progbits
	.p2align 4
	.type	twrite, @function
twrite:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-24(%rsp), %rsp
	movq	%fs:40, %rax
	movq	%rax, 8(%rsp)
	xorl	%eax, %eax
	testl	%esi, %esi
	jle	.L1684
	movq	%rdi, %r13
	movl	%esi, %r12d
	movl	%edx, %r14d
	xorl	%ebp, %ebp
	jmp	.L1682
.L1675:
	movzbl	(%rdi), %ebx
	movl	$1, %r15d
	movl	%ebx, 4(%rsp)
.L1676:
	testl	%r14d, %r14d
	je	.L1677
	cmpl	$31, %ebx
	jbe	.L1685
	cmpl	$127, %ebx
	je	.L1685
	leal	-128(%rbx), %eax
	cmpl	$31, %eax
	ja	.L1677
	movl	$94, %edi
	andl	$127, %ebx
	movl	%ebx, 4(%rsp)
	call	tputc
	movl	$91, %edi
	call	tputc
	.p2align 4
.L1677:
	movl	%ebx, %edi
	addl	%r15d, %ebp
	call	tputc
	cmpl	%ebp, %r12d
	jle	.L1673
.L1682:
	movslq	%ebp, %rdi
	addq	%r13, %rdi
	# Batched ASCII fast-path (no call tputc per byte)
	testl	%r14d, %r14d
	jne	.L1682_normal
	cmpl	$0, 80+term(%rip)       # term.esc == 0
	jne	.L1682_normal
	movl	76+term(%rip), %eax
	andl	$0x62, %eax             # MODE_UTF8(0x40), !MODE_INSERT(2), !MODE_PRINT(32)
	cmpl	$0x40, %eax
	jne	.L1682_normal
	testb	$1, 56+term(%rip)       # !CURSOR_WRAPNEXT
	jne	.L1682_normal
	cmpl	$-1, 28+sel(%rip)       # no active selection
	jne	.L1682_normal
	movslq	88+term(%rip), %rax
	leaq	term(%rip), %rdx
	cmpb	$0, 84(%rdx,%rax)       # trantbl[charset] != CS_GRAPHIC0
	je	.L1682_normal
	movl	4+term(%rip), %ecx
	subl	$1, %ecx
	movl	48+term(%rip), %eax     # term.c.x
	subl	%eax, %ecx              # rem_cols = (col - 1) - x
	jle	.L1682_normal
	movl	%r12d, %edx
	subl	%ebp, %edx              # rem_bytes = len - i
	cmpl	%edx, %ecx
	cmovg	%edx, %ecx              # limit = min(rem_cols, rem_bytes)
	cmpl	$2, %ecx
	jl	.L1682_normal

	# Setup row pointer & template
	movslq	52+term(%rip), %rsi     # y
	movq	8+term(%rip), %rdx
	movq	(%rdx,%rsi,8), %r8      # term.line[y]
	movslq	%eax, %rdx
	imulq	$14, %rdx, %rdx
	addq	%rdx, %r8               # &term.line[y][x]
	movq	32+term(%rip), %r9      # attr head
	movq	38+term(%rip), %r10     # fg/bg
	xorl	%r11d, %r11d            # count = 0
	.p2align 4
.Ltwrite_ascii_loop:
	movzbl	(%rdi), %eax
	leal	-32(%rax), %edx
	cmpl	$94, %edx               # 0x20 <= byte <= 0x7e
	ja	.Ltwrite_ascii_done
	testw	$0x600, 4(%r8)          # wide or dummy cell?
	jne	.Ltwrite_ascii_done
	movq	%r9, (%r8)
	movl	%eax, (%r8)
	movq	%r10, 6(%r8)
	incq	%rdi
	addq	$14, %r8
	incl	%r11d
	cmpl	%ecx, %r11d
	jb	.Ltwrite_ascii_loop
.Ltwrite_ascii_done:
	testl	%r11d, %r11d
	je	.L1682_normal
	movq	24+term(%rip), %rax
	movl	$1, (%rax,%rsi,4)       # term.dirty[y] = 1
	addl	%r11d, 48+term(%rip)    # term.c.x += count
	addl	%r11d, %ebp             # i += count
	movzbl	-1(%rdi), %eax
	movl	%eax, 104+term(%rip)    # term.lastc
	cmpl	%ebp, %r12d
	jle	.L1673
.L1682_normal:
	testb	$64, 76+term(%rip)
	je	.L1675
	movzbl	(%rdi), %ebx
	testb	%bl, %bl
	jns	.Lascii_fast
	movl	%r12d, %edx
	subl	%ebp, %edx
	movslq	%edx, %rdx
	leaq	4(%rsp), %rsi
	call	utf8decode
	testq	%rax, %rax
	movl	%eax, %r15d
	je	.L1673
	movl	4(%rsp), %ebx
	jmp	.L1676
.Lascii_fast:
	movl	$1, %r15d
	movl	%ebx, 4(%rsp)
	jmp	.L1676
.L1685:
	leal	-9(%rbx), %eax
	cmpl	$1, %eax
	jbe	.L1677
	cmpl	$13, %ebx
	je	.L1677
	xorl	$64, %ebx
	movl	$94, %edi
	movl	%ebx, 4(%rsp)
	addl	%r15d, %ebp
	call	tputc
	movl	%ebx, %edi
	call	tputc
	cmpl	%ebp, %r12d
	jg	.L1682
	.p2align 4
.L1673:
	movq	8(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1697
	leaq	24(%rsp), %rsp
	popq	%rbx
	movl	%ebp, %eax
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1684:
	xorl	%ebp, %ebp
	jmp	.L1673
.L1697:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	twrite, .-twrite
	.section	.rodata.ttyread.str1.1,"aMS",@progbits,1
.LC84:
	.string	"couldn't read from shell: %s\n"
	.section	.text.ttyread,"ax",@progbits
	.p2align 4
	.globl	ttyread
	.type	ttyread, @function
ttyread:
	pushq	%rbp
	movl	$16384, %edx
	pushq	%rbx
	leaq	buf.8(%rip), %rbp
	leaq	-8(%rsp), %rsp
	movslq	buflen.9(%rip), %rsi
	movl	cmdfd(%rip), %edi
	subq	%rsi, %rdx
	addq	%rbp, %rsi
	xorl	%eax, %eax              # SYS_read (0)
	syscall
	testq	%rax, %rax
	js	.L1699
	testl	%eax, %eax
	movq	%rax, %rbx
	je	.L1703
	movl	buflen.9(%rip), %esi
	xorl	%edx, %edx
	addl	%eax, %esi
	movq	%rbp, %rdi
	movl	%esi, buflen.9(%rip)
	call	twrite
	movl	buflen.9(%rip), %edx
	subl	%eax, %edx
	testl	%edx, %edx
	movl	%edx, buflen.9(%rip)
	jle	.L1701
	cltq
	movslq	%edx, %rdx
	leaq	(%rax,%rbp), %rsi
	movq	%rbp, %rdi
	call	*memmove@GOTPCREL(%rip)
.L1701:
	leaq	8(%rsp), %rsp
	movslq	%ebx, %rax
	popq	%rbx
	popq	%rbp
	ret
.L1703:
	xorl	%edi, %edi
	call	*exit@GOTPCREL(%rip)
.L1699:
	negl	%eax
	movl	%eax, %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC84(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	ttyread, .-ttyread
	.section	.rodata.ttywriteraw.str1.1,"aMS",@progbits,1
.LC85:
	.string	"select failed: %s\n"
.LC86:
	.string	"write error on tty: %s\n"
	.section	.text.ttywriteraw,"ax",@progbits
	.p2align 4
	.type	ttywriteraw, @function
ttywriteraw:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-296(%rsp), %rsp
	movq	%rdi, 8(%rsp)
	movq	%fs:40, %rax
	movq	%rax, 280(%rsp)
	xorl	%eax, %eax
	testq	%rsi, %rsi
	je	.L1704
	movl	cmdfd(%rip), %r8d
	movq	%rsi, %r14
	movl	$256, %r13d
	leaq	16(%rsp), %rbp
	leaq	144(%rsp), %rbx
	xorl	%r12d, %r12d
	.p2align 4
.L1705:
	movq	%r12, %rax
	movl	$16, %ecx
	movq	%rbp, %rdi
	testl	%r8d, %r8d
	rep stosq
	movl	$16, %ecx
	movq	%rbx, %rdi
	rep stosq
	leal	63(%r8), %eax
	cmovns	%r8d, %eax
	movl	%r8d, %ecx
	movl	$1, %r15d
	sarl	$6, %eax
	movq	%r15, %rdx
	salq	%cl, %rdx
	cltq
	movq	%rdx, 16(%rsp,%rax,8)
	movq	%rdx, 144(%rsp,%rax,8)
	leal	1(%r8), %edi
	xorl	%r9d, %r9d
	xorl	%r8d, %r8d
	xorl	%ecx, %ecx
	movq	%rbp, %rdx
	movq	%rbx, %rsi
	call	*pselect@GOTPCREL(%rip)
	testl	%eax, %eax
	js	.L1727
	movl	cmdfd(%rip), %r8d
	movq	%r15, %r10
	testl	%r8d, %r8d
	leal	63(%r8), %eax
	cmovns	%r8d, %eax
	movl	%r8d, %ecx
	sarl	$6, %eax
	salq	%cl, %r10
	movslq	%eax, %rdx
	movq	%r10, %rsi
	andq	16(%rsp,%rdx,8), %rsi
	jne	.L1728
.L1708:
	cltq
	andq	144(%rsp,%rax,8), %r10
	je	.L1705
	call	ttyread
	movq	%rax, %r13
.L1726:
	movl	cmdfd(%rip), %r8d
	jmp	.L1705
.L1727:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	cmpl	$4, %edi
	je	.L1726
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC85(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L1728:
	cmpq	%r13, %r14
	movq	%r13, %rdx
	cmovbe	%r14, %rdx
	movq	8(%rsp), %rsi
	movl	%r8d, %edi
	movl	$1, %eax                # SYS_write (1)
	syscall
	testq	%rax, %rax
	movq	%rax, %r15
	js	.L1729
	cmpq	%r14, %rax
	jnb	.L1704
	cmpq	%r13, %r14
	jb	.L1730
.L1710:
	movl	cmdfd(%rip), %r8d
	subq	%r15, %r14
	addq	%r15, 8(%rsp)
	testl	%r8d, %r8d
	leal	63(%r8), %eax
	cmovns	%r8d, %eax
	movl	%r8d, %ecx
	movl	$1, %r10d
	sarl	$6, %eax
	salq	%cl, %r10
	jmp	.L1708
.L1730:
	call	ttyread
	movq	%rax, %r13
	jmp	.L1710
.L1704:
	movq	280(%rsp), %rax
	subq	%fs:40, %rax
	.p2align 4,,3
	jne	.L1731
	leaq	296(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1731:
	call	*__stack_chk_fail@GOTPCREL(%rip)
.L1729:
	negl	%eax
	movl	%eax, %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC86(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	ttywriteraw, .-ttywriteraw
	.section	.text.unpack_wire_event,"ax",@progbits
	.p2align 4
	.type	unpack_wire_event, @function
unpack_wire_event:
	# Input: %rsi = wire_buf (32 bytes), %rbx = XEvent (192 bytes), %rbp = xw
	# Clobbers: %rax, %rcx, %rdx, %rdi, %r8, %r9, %r10, %r11
	xorl	%eax, %eax
	movl	$24, %ecx
	movq	%rbx, %rdi
	rep stosq

	movzbl	(%rsi), %eax
	movl	%eax, %edx
	andl	$0x7f, %edx             # %edx = type
	movl	%edx, (%rbx)            # event.type = type

	shrl	$7, %eax
	movl	%eax, 16(%rbx)          # event.xany.send_event

	movzwq	2(%rsi), %rax
	movq	%rax, 8(%rbx)           # event.xany.serial

	movq	0(%rbp), %rax           # xw.dpy
	movq	%rax, 24(%rbx)          # event.xany.display

	cmpl	$2, %edx
	je	.Lw_key                 # KeyPress
	cmpl	$3, %edx
	je	.Lw_key                 # KeyRelease
	cmpl	$4, %edx
	je	.Lw_btn                 # ButtonPress
	cmpl	$5, %edx
	je	.Lw_btn                 # ButtonRelease
	cmpl	$6, %edx
	je	.Lw_motion              # MotionNotify
	cmpl	$9, %edx
	je	.Lw_focus               # FocusIn
	cmpl	$10, %edx
	je	.Lw_focus               # FocusOut
	cmpl	$12, %edx
	je	.Lw_expose              # Expose
	cmpl	$15, %edx
	je	.Lw_vis                 # VisibilityNotify
	cmpl	$17, %edx
	je	.Lw_destroy             # DestroyNotify
	cmpl	$18, %edx
	je	.Lw_unmap               # UnmapNotify
	cmpl	$19, %edx
	je	.Lw_map                 # MapNotify
	cmpl	$22, %edx
	je	.Lw_config              # ConfigureNotify
	cmpl	$28, %edx
	je	.Lw_prop                # PropertyNotify
	cmpl	$29, %edx
	je	.Lw_selclear            # SelectionClear
	cmpl	$30, %edx
	je	.Lw_selreq              # SelectionRequest
	cmpl	$31, %edx
	je	.Lw_selnotify           # SelectionNotify
	cmpl	$33, %edx
	je	.Lw_client              # ClientMessage
	ret

.Lw_key:
	movzbl	1(%rsi), %eax
	movl	%eax, 84(%rbx)          # keycode
	movl	4(%rsi), %eax
	movq	%rax, 56(%rbx)          # time
	movl	8(%rsi), %eax
	movq	%rax, 40(%rbx)          # root
	movl	12(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movl	16(%rsi), %eax
	movq	%rax, 48(%rbx)          # subwindow
	movswl	20(%rsi), %eax
	movl	%eax, 72(%rbx)          # x_root
	movswl	22(%rsi), %eax
	movl	%eax, 76(%rbx)          # y_root
	movswl	24(%rsi), %eax
	movl	%eax, 64(%rbx)          # x
	movswl	26(%rsi), %eax
	movl	%eax, 68(%rbx)          # y
	movzwl	28(%rsi), %eax
	movl	%eax, 80(%rbx)          # state
	movzbl	30(%rsi), %eax
	movl	%eax, 88(%rbx)          # same_screen
	ret

.Lw_btn:
	movzbl	1(%rsi), %eax
	movl	%eax, 84(%rbx)          # button
	movl	4(%rsi), %eax
	movq	%rax, 56(%rbx)          # time
	movl	8(%rsi), %eax
	movq	%rax, 40(%rbx)          # root
	movl	12(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movl	16(%rsi), %eax
	movq	%rax, 48(%rbx)          # subwindow
	movswl	20(%rsi), %eax
	movl	%eax, 72(%rbx)          # x_root
	movswl	22(%rsi), %eax
	movl	%eax, 76(%rbx)          # y_root
	movswl	24(%rsi), %eax
	movl	%eax, 64(%rbx)          # x
	movswl	26(%rsi), %eax
	movl	%eax, 68(%rbx)          # y
	movzwl	28(%rsi), %eax
	movl	%eax, 80(%rbx)          # state
	movzbl	30(%rsi), %eax
	movl	%eax, 88(%rbx)          # same_screen
	ret

.Lw_motion:
	movzbl	1(%rsi), %eax
	movb	%al, 84(%rbx)           # is_hint
	movl	4(%rsi), %eax
	movq	%rax, 56(%rbx)
	movl	8(%rsi), %eax
	movq	%rax, 40(%rbx)
	movl	12(%rsi), %eax
	movq	%rax, 32(%rbx)
	movl	16(%rsi), %eax
	movq	%rax, 48(%rbx)
	movswl	20(%rsi), %eax
	movl	%eax, 72(%rbx)
	movswl	22(%rsi), %eax
	movl	%eax, 76(%rbx)
	movswl	24(%rsi), %eax
	movl	%eax, 64(%rbx)
	movswl	26(%rsi), %eax
	movl	%eax, 68(%rbx)
	movzwl	28(%rsi), %eax
	movl	%eax, 80(%rbx)
	movzbl	30(%rsi), %eax
	movl	%eax, 88(%rbx)
	ret

.Lw_focus:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movzbl	1(%rsi), %eax
	movl	%eax, 40(%rbx)          # mode
	movzbl	2(%rsi), %eax
	movl	%eax, 44(%rbx)          # detail
	ret

.Lw_expose:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movswl	8(%rsi), %eax
	movl	%eax, 40(%rbx)          # x
	movswl	10(%rsi), %eax
	movl	%eax, 44(%rbx)          # y
	movswl	12(%rsi), %eax
	movl	%eax, 48(%rbx)          # width
	movswl	14(%rsi), %eax
	movl	%eax, 52(%rbx)          # height
	movswl	16(%rsi), %eax
	movl	%eax, 56(%rbx)          # count
	ret

.Lw_vis:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movzbl	8(%rsi), %eax
	movl	%eax, 40(%rbx)          # state
	ret

.Lw_destroy:
.Lw_unmap:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	ret

.Lw_map:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # event
	movl	8(%rsi), %eax
	movq	%rax, 40(%rbx)          # window
	movzbl	12(%rsi), %eax
	movl	%eax, 48(%rbx)          # override_redirect
	ret

.Lw_config:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # event
	movl	8(%rsi), %eax
	movq	%rax, 40(%rbx)          # window
	movl	12(%rsi), %eax
	movq	%rax, 72(%rbx)          # above
	movswl	16(%rsi), %eax
	movl	%eax, 48(%rbx)          # x
	movswl	18(%rsi), %eax
	movl	%eax, 52(%rbx)          # y
	movzwl	20(%rsi), %eax
	movl	%eax, 56(%rbx)          # width
	movzwl	22(%rsi), %eax
	movl	%eax, 60(%rbx)          # height
	movzwl	24(%rsi), %eax
	movl	%eax, 64(%rbx)          # border_width
	movzbl	26(%rsi), %eax
	movl	%eax, 80(%rbx)          # override_redirect
	ret

.Lw_prop:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movl	8(%rsi), %eax
	movq	%rax, 40(%rbx)          # atom
	movl	12(%rsi), %eax
	movq	%rax, 48(%rbx)          # time
	movzbl	16(%rsi), %eax
	movl	%eax, 56(%rbx)          # state
	ret

.Lw_client:
	movl	4(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movl	8(%rsi), %eax
	movq	%rax, 40(%rbx)          # message_type
	movzbl	1(%rsi), %eax
	movl	%eax, 48(%rbx)          # format
	movq	12(%rsi), %rax
	movq	%rax, 56(%rbx)
	movq	20(%rsi), %rax
	movq	%rax, 64(%rbx)
	movl	28(%rsi), %eax
	movl	%eax, 72(%rbx)
	ret

.Lw_selclear:
	movl	4(%rsi), %eax
	movq	%rax, 48(%rbx)          # time
	movl	8(%rsi), %eax
	movq	%rax, 32(%rbx)          # window
	movl	12(%rsi), %eax
	movq	%rax, 40(%rbx)          # selection
	ret

.Lw_selreq:
	movl	4(%rsi), %eax
	movq	%rax, 72(%rbx)          # time
	movl	8(%rsi), %eax
	movq	%rax, 32(%rbx)          # owner
	movl	12(%rsi), %eax
	movq	%rax, 40(%rbx)          # requestor
	movl	16(%rsi), %eax
	movq	%rax, 48(%rbx)          # selection
	movl	20(%rsi), %eax
	movq	%rax, 56(%rbx)          # target
	movl	24(%rsi), %eax
	movq	%rax, 64(%rbx)          # property
	ret

.Lw_selnotify:
	movl	4(%rsi), %eax
	movq	%rax, 64(%rbx)          # time
	movl	8(%rsi), %eax
	movq	%rax, 32(%rbx)          # requestor
	movl	12(%rsi), %eax
	movq	%rax, 40(%rbx)          # selection
	movl	16(%rsi), %eax
	movq	%rax, 48(%rbx)          # target
	movl	20(%rsi), %eax
	movq	%rax, 56(%rbx)          # property
	ret
	.size	unpack_wire_event, .-unpack_wire_event
	.section	.rodata.run.str1.1,"aMS",@progbits,1
.LC89:
	.string	"/bin/sh"
.LC89_wire_comment:
	.string	"fiftasm-wire-event-reader"
	.section	.text.run,"ax",@progbits
	.p2align 4
	.type	run, @function
run:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	leaq	xw(%rip), %rbp
	pushq	%rbx
	leaq	-456(%rsp), %rsp
	movq	xw(%rip), %rdi
	movq	%fs:40, %r13
	movq	%r13, 440(%rsp)
	movl	8+win(%rip), %r13d
	movl	12+win(%rip), %r14d
	movq	xw(%rip), %rax
	movl	16(%rax), %eax          # dpy->fd (XConnectionNumber)
	movl	%eax, %r12d
	leaq	240(%rsp), %rbx
	.p2align 4
.L1736:
	movq	0(%rbp), %rdi
	movq	%rbx, %rsi
	call	*XNextEvent@GOTPCREL(%rip)
	xorl	%esi, %esi
	movq	%rbx, %rdi
	call	*XFilterEvent@GOTPCREL(%rip)
	movl	%eax, %edx
	testl	%edx, %edx
	movl	240(%rsp), %eax
	jne	.L1733
	cmpl	$22, %eax
	je	.L1775
.L1733:
	cmpl	$19, %eax
	jne	.L1736
	movq	opt_cmd(%rip), %rcx
	movq	opt_io(%rip), %rdx
	movq	opt_line(%rip), %rdi
	leaq	.LC89(%rip), %rsi
	call	ttynew
	movl	%eax, %r15d
	movl	%r14d, %esi
	movl	%r13d, %edi
	call	cresize
	xorl	%edi, %edi
	call	*malloc_trim@GOTPCREL(%rip)
	# Initialize pollfd array fds[2] at 112(%rsp)
	movl	%r15d, 112(%rsp)          # fds[0].fd = cmdfd
	movw	$1, 116(%rsp)             # fds[0].events = POLLIN (0x0001)
	movw	$0, 118(%rsp)             # fds[0].revents = 0
	movl	%r12d, 120(%rsp)          # fds[1].fd = xfd
	movw	$1, 124(%rsp)             # fds[1].events = POLLIN (0x0001)
	movw	$0, 126(%rsp)             # fds[1].revents = 0

	movq	$0, 48(%rsp)              # lastblink.tv_sec = 0
	movq	$0, 56(%rsp)              # lastblink.tv_nsec = 0
	movl	$0, 44(%rsp)              # drawing = 0
	movb	$0, 17(%rsp)              # sync_timer_active = 0
	movq	.LC44(%rip), %rax         # timeout = -1.0
	movq	%rax, 24(%rsp)
.L1737:
	movw	$0, 118(%rsp)             # clear fds[0].revents
	movw	$0, 126(%rsp)             # clear fds[1].revents
	movq	0(%rbp), %rdi             # xw.dpy
	call	*XPending@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L1753

	movsd	24(%rsp), %xmm0
	xorpd	%xmm1, %xmm1
	xorl	%edx, %edx                # NULL = infinite wait
	comisd	%xmm1, %xmm0
	jb	.L1738
	mulsd	.LC91(%rip), %xmm0        # ms -> ns
	cvttsd2siq %xmm0, %rax
	xorl	%edx, %edx
	movq	$1000000000, %rcx
	divq	%rcx
	movq	%rax, (%rsp)              # ts.tv_sec
	movq	%rdx, 8(%rsp)             # ts.tv_nsec
	movq	%rsp, %rdx                # arg3: &ts
.L1738:
	leaq	112(%rsp), %rdi           # arg1: struct pollfd fds[2]
	movl	$2, %esi                  # arg2: nfds = 2
	# arg3: const struct timespec *tmo_p in %rdx
	xorl	%r10d, %r10d              # arg4: sigmask = NULL
	movl	$8, %r8d                  # arg5: sigsetsize = 8
	movl	$271, %eax                # SYS_ppoll
	syscall
	testq	%rax, %rax
	jns	.L1740
	cmpq	$-4, %rax                 # -EINTR?
	je	.L1737
	negl	%eax
	movl	%eax, %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC85(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L1775:
	movl	296(%rsp), %r13d
	movl	300(%rsp), %r14d
	jmp	.L1736
.L1753:
	movq	$0x000000000, 24(%rsp)
	movq	$0, (%rsp)
	movq	$0, 8(%rsp)
	movq	%rsp, %rdx
	jmp	.L1738
.L1740:
	leaq	96(%rsp), %rsi
	movl	$1, %edi
	call	*clock_gettime@GOTPCREL(%rip)
	testb	$0x19, 118(%rsp)          # POLLIN | POLLERR | POLLHUP on cmdfd
	jne	.L1776
.L1742:
	xorl	%r12d, %r12d
	leaq	handler(%rip), %r15

	# Direct Wire Event Reader (Zero Heap Queue Allocation)
	testb	$0x19, 126(%rsp)          # POLLIN | POLLERR | POLLHUP on xfd
	je	.L1743

.Lwire_event_loop:
	# 1. MSG_PEEK at next 32 bytes from xfd (120(%rsp))
	movl	$45, %eax                 # SYS_recvfrom
	movl	120(%rsp), %edi           # xfd
	leaq	160(%rsp), %rsi           # wire_buf
	movl	$32, %edx                 # len = 32
	movl	$0x42, %r10d              # flags = MSG_PEEK | MSG_DONTWAIT
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	syscall
	cmpq	$32, %rax
	jne	.L1743                    # Socket drained or not 32 bytes

	# 2. Inspect opcode: packet[0] & 0x7f
	movzbl	160(%rsp), %eax
	andl	$0x7f, %eax
	cmpl	$2, %eax
	jl	.L1743                    # Error (0) or Reply (1): fallback to Xlib
	cmpl	$34, %eax
	jg	.L1743                    # Extension events (> 34): fallback to Xlib

	# 3. Consume the 32 bytes from socket
	movl	$45, %eax                 # SYS_recvfrom
	movl	120(%rsp), %edi           # xfd
	leaq	160(%rsp), %rsi           # wire_buf
	movl	$32, %edx                 # len = 32
	movl	$0x40, %r10d              # flags = MSG_DONTWAIT
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	syscall

	# 4. Unpack into 240(%rsp) (%rbx)
	leaq	160(%rsp), %rsi           # arg1: wire_buf
	call	unpack_wire_event

	# 5. Filter event
	xorl	%esi, %esi
	movq	%rbx, %rdi
	call	*XFilterEvent@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.Lwire_next_event

	# 6. Dispatch to handler
	movslq	240(%rsp), %rax
	movq	(%r15,%rax,8), %rax
	testq	%rax, %rax
	je	.Lwire_next_event
	movq	%rbx, %rdi
	call	*%rax

.Lwire_next_event:
	movl	$1, %r12d
	jmp	.Lwire_event_loop
.L1745:
	movq	0(%rbp), %rdi
	movq	%rbx, %rsi
	call	*XNextEvent@GOTPCREL(%rip)
	xorl	%esi, %esi
	movq	%rbx, %rdi
	call	*XFilterEvent@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L1744
	movslq	240(%rsp), %rax
	movq	(%r15,%rax,8), %rax
	testq	%rax, %rax
	je	.L1744
	movq	%rbx, %rdi
	call	*%rax
.L1744:
	movl	$1, %r12d
.L1743:
	movq	0(%rbp), %rdi
	call	*XPending@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L1745
	testb	$0x19, 118(%rsp)
	jne	.L1758
	testl	%r12d, %r12d
	je	.L1746
.L1758:
	cmpb	$0, sync_just_ended(%rip)
	je	.L1758_normal
	movb	$0, sync_just_ended(%rip)
	testb	$4, 26+win(%rip)
	je	.L1746
.L1758_normal:
	cmpl	$0, 44(%rsp)
	movq	96(%rsp), %rax
	movq	104(%rsp), %rdx
	jne	.L1777
	movsd	.LC87(%rip), %xmm6
	movq	%rdx, 72(%rsp)
	movq	%rax, 64(%rsp)
	movsd	%xmm6, 24(%rsp)
	movl	$1, 44(%rsp)
	jmp	.L1737
.L1777:
	movq	64(%rsp), %rcx
	movsd	.LC92(%rip), %xmm1
	subq	%rcx, %rax
	imulq	$1000, %rax, %rax
	cvtsi2sdq	%rax, %xmm2
	movq	72(%rsp), %rax
	subq	%rax, %rdx
	cvtsi2sdq	%rdx, %xmm0
	divsd	.LC91(%rip), %xmm0
	addsd	%xmm0, %xmm2
	movsd	%xmm1, %xmm0
	subsd	%xmm2, %xmm0
	divsd	%xmm1, %xmm0
	addsd	%xmm0, %xmm0
	movsd	%xmm0, %xmm4
	movsd	%xmm0, 24(%rsp)
	xorpd	%xmm0, %xmm0
	comisd	%xmm0, %xmm4
	ja	.L1737
.L1746:
	# Synchronized Output (Mode 2026, bit 18 = 0x40000): hold redraw up to 200ms until CSI ? 2026 l
	testb	$4, 26+win(%rip)
	je	.Lsync_ready
	movq	96(%rsp), %rax
	movq	104(%rsp), %rdx
	cmpb	$0, 17(%rsp)
	jne	.Lsync_check_elapsed
	movq	%rax, 80(%rsp)
	movq	%rdx, 88(%rsp)
	movb	$1, 17(%rsp)
	movl	$1, 44(%rsp)
	movl	$200, %eax
	cvtsi2sdl	%eax, %xmm0
	movsd	%xmm0, 24(%rsp)
	jmp	.L1737
.Lsync_check_elapsed:
	subq	80(%rsp), %rax
	imulq	$1000, %rax, %rax
	cvtsi2sdq	%rax, %xmm2
	subq	88(%rsp), %rdx
	cvtsi2sdq	%rdx, %xmm0
	divsd	.LC91(%rip), %xmm0
	addsd	%xmm0, %xmm2
	movl	$200, %eax
	cvtsi2sdl	%eax, %xmm0
	subsd	%xmm2, %xmm0
	xorpd	%xmm1, %xmm1
	comisd	%xmm1, %xmm0
	jbe	.Lsync_expired
	movsd	%xmm0, 24(%rsp)
	jmp	.L1737
.Lsync_expired:
	andb	$-5, 26+win(%rip)
	movb	$0, 17(%rsp)
.Lsync_ready:
	movl	$16, %edi
	call	tattrset
	movq	.LC44(%rip), %rcx
	testl	%eax, %eax
	movq	%rcx, 24(%rsp)
	je	.L1748
	movq	96(%rsp), %r11
	movq	56(%rsp), %rcx
	movq	%r11, %rax
	subq	%rcx, %rax
	imulq	$1000, %rax, %rax
	movq	104(%rsp), %r12
	movq	48(%rsp), %rcx
	cvtsi2sdq	%rax, %xmm0
	movq	%r12, %rax
	subq	%rcx, %rax
	cvtsi2sdq	%rax, %xmm1
	divsd	.LC91(%rip), %xmm1
	addsd	%xmm1, %xmm0
	movsd	.LC88(%rip), %xmm1
	movsd	%xmm1, %xmm5
	subsd	%xmm0, %xmm5
	xorpd	%xmm0, %xmm0
	comisd	%xmm5, %xmm0
	movsd	%xmm5, 24(%rsp)
	jnb	.L1778
.L1748:
	movb	$0, 17(%rsp)
	movb	$0, sync_just_ended(%rip)
	call	draw
	testl	%eax, %eax
	je	.L1748_noflush
	movq	0(%rbp), %rdi
	call	*XFlush@GOTPCREL(%rip)
.L1748_noflush:
	xorl	%eax, %eax
	movl	%eax, 44(%rsp)
	jmp	.L1737
.L1776:
	movzbl	26+win(%rip), %eax
	andl	$4, %eax
	movb	%al, 16(%rsp)
	call	ttyread
	cmpb	$0, 16(%rsp)
	jne	.L1742
	testb	$4, 26+win(%rip)
	je	.L1742
	movq	96(%rsp), %rax
	movq	104(%rsp), %rdx
	movq	%rax, 80(%rsp)
	movq	%rdx, 88(%rsp)
	movb	$1, 17(%rsp)
	jmp	.L1742
.L1778:
	movsd	.LC93(%rip), %xmm0
	movl	24+win(%rip), %eax
	comisd	%xmm5, %xmm0
	jbe	.L1750
	orb	$8, %ah
.L1750:
	xorb	$8, %ah
	movl	$16, %edi
	movl	%eax, 24+win(%rip)
	call	tsetdirtattr
	movq	%r12, 48(%rsp)
	movq	%r11, 56(%rsp)
	movsd	%xmm1, 24(%rsp)
	jmp	.L1748
	.size	run, .-run
	.section	.rodata.ttywrite.str1.1,"aMS",@progbits,1
.LC94:
	.string	"\r\n"
	.section	.text.ttywrite,"ax",@progbits
	.p2align 4
	.globl	ttywrite
	.type	ttywrite, @function
ttywrite:
	pushq	%r14
	testl	%edx, %edx
	pushq	%r13
	movl	76+term(%rip), %eax
	pushq	%r12
	movq	%rsi, %r12
	pushq	%rbp
	movq	%rdi, %rbp
	pushq	%rbx
	je	.L1780
	testb	$16, %al
	jne	.L1797
.L1780:
	testb	$8, %al
	je	.L1781
	testq	%r12, %r12
	leaq	.LC94(%rip), %r14
	jne	.L1782
	jmp	.L1779
.L1784:
	movq	%r12, %rdx
	movq	%rbp, %rdi
	movl	$13, %esi
	call	*memchr@GOTPCREL(%rip)
	movq	%rax, %rbx
	testq	%rbx, %rbx
	leaq	0(%rbp,%r12), %rax
	cmove	%rax, %rbx
	movq	%rbp, %rdi
	movq	%rbx, %r13
	subq	%rbp, %r13
	movq	%r13, %rsi
	call	ttywriteraw
	subq	%r13, %r12
	movq	%rbx, %rbp
	je	.L1779
.L1782:
	cmpb	$13, 0(%rbp)
	jne	.L1784
	movl	$2, %esi
	movq	%r14, %rdi
	movl	$1, %r13d
	addq	$1, %rbp
	call	ttywriteraw
	subq	%r13, %r12
	jne	.L1782
.L1779:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
.L1781:
	popq	%rbx
	movq	%rbp, %rdi
	popq	%rbp
	movq	%r12, %rsi
	popq	%r12
	popq	%r13
	popq	%r14
	jmp	ttywriteraw
.L1797:
	movl	$1, %edx
	call	twrite
	movl	76+term(%rip), %eax
	jmp	.L1780
	.size	ttywrite, .-ttywrite
	.section	.rodata.osc_color_response.str1.1,"aMS",@progbits,1
.LC95:
	.string	"osc4"
.LC96:
	.string	"osc"
	.section	.rodata.osc_color_response.str1.8,"aMS",@progbits,1
	.align 8
.LC97:
	.string	"erresc: failed to fetch %s color %d\n"
	.section	.rodata.osc_color_response.str1.1
.LC98:
	.string	"truncation occurred"
	.section	.rodata.osc_color_response.str1.8
	.align 8
.LC99:
	.string	"error: %s while printing %s response\n"
	.section	.rodata.osc_color_response.str1.1
.LC100:
	.string	""
	.section	.rodata.osc_color_response.str1.8
	.align 8
.LC101:
	.string	"\033]%s%d;rgb:%02x%02x/%02x%02x/%02x%02x\007"
	.section	.rodata.osc_color_response.str1.1
.LC102:
	.string	"4;"
	.section	.text.osc_color_response,"ax",@progbits
	.p2align 4
	.type	osc_color_response, @function
osc_color_response:
	pushq	%rbx
	leaq	-96(%rsp), %rsp
	testl	%edx, %edx
	movq	%fs:40, %r8
	movq	%r8, 88(%rsp)
	movl	%edi, %r8d
	je	.L1799
	testl	%r8d, %r8d
	js	.L1809
	movq	8+dc(%rip), %rbx
	movslq	%r8d, %rax
	leaq	-1(%rbx), %rdx
	cmpq	%rax, %rdx
	jb	.L1809
	salq	$4, %rax
	addq	dc(%rip), %rax
	movzbl	13(%rax), %ecx
	movzbl	11(%rax), %edx
	movzbl	9(%rax), %r9d
	leaq	48(%rsp), %rbx
	movl	%ecx, 32(%rsp)
	movl	%ecx, 24(%rsp)
	movl	%edx, 16(%rsp)
	movl	%edx, 8(%rsp)
	leaq	.LC102(%rip), %rcx
	xorl	%eax, %eax
	movl	%r9d, (%rsp)
	leaq	.LC101(%rip), %rdx
	movl	$32, %esi
	movq	%rbx, %rdi
	call	*snprintf@GOTPCREL(%rip)
	cmpl	$31, %eax
	leaq	.LC95(%rip), %rcx
	jg	.L1805
.L1806:
	movslq	%eax, %rsi
	movl	$1, %edx
	movq	%rbx, %rdi
	call	ttywrite
	jmp	.L1798
.L1799:
	testl	%esi, %esi
	js	.L1810
	movq	8+dc(%rip), %rbx
	movslq	%esi, %rax
	leaq	-1(%rbx), %rdx
	cmpq	%rax, %rdx
	jb	.L1810
	salq	$4, %rax
	addq	dc(%rip), %rax
	movzbl	13(%rax), %ecx
	movzbl	11(%rax), %edx
	movzbl	9(%rax), %r9d
	leaq	48(%rsp), %rbx
	movl	%ecx, 32(%rsp)
	movl	%ecx, 24(%rsp)
	movl	%edx, 16(%rsp)
	movl	%edx, 8(%rsp)
	leaq	.LC100(%rip), %rcx
	xorl	%eax, %eax
	movl	%r9d, (%rsp)
	leaq	.LC101(%rip), %rdx
	movl	$32, %esi
	movq	%rbx, %rdi
	call	*snprintf@GOTPCREL(%rip)
	cmpl	$31, %eax
	leaq	.LC96(%rip), %rcx
	jle	.L1806
.L1805:
	movq	stderr(%rip), %rdi
	leaq	.LC98(%rip), %rdx
	leaq	.LC99(%rip), %rsi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
.L1798:
	movq	88(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1815
	leaq	96(%rsp), %rsp
	popq	%rbx
	ret
.L1810:
	movl	%esi, %r8d
	leaq	.LC96(%rip), %rdx
.L1800:
	movq	88(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1815
	movq	stderr(%rip), %rdi
	leaq	96(%rsp), %rsp
	movl	%r8d, %ecx
	leaq	.LC97(%rip), %rsi
	xorl	%eax, %eax
	popq	%rbx
	jmp	*fprintf@GOTPCREL(%rip)
.L1809:
	leaq	.LC95(%rip), %rdx
	jmp	.L1800
.L1815:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	osc_color_response, .-osc_color_response
	.section	.rodata.strhandle.str1.1,"aMS",@progbits,1
.LC103:
	.string	"(null)"
.LC104:
	.string	"foreground"
.LC105:
	.string	"background"
.LC106:
	.string	"cursor"
.LC107:
	.string	"erresc: invalid %s color: %s\n"
	.section	.rodata.strhandle.str1.8,"aMS",@progbits,1
	.align 8
.LC108:
	.string	"erresc: invalid color j=%d, p=%s\n"
	.section	.rodata.strhandle.str1.1
.LC109:
	.string	"erresc: %s color not found\n"
.LC110:
	.string	"erresc: unknown str "
.LC111:
	.string	"ESC%c"
.LC112:
	.string	"ESC\\\n"
	.section	.text.strhandle,"ax",@progbits
	.p2align 4
	.type	strhandle, @function
strhandle:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-72(%rsp), %rsp
	movq	%fs:40, %rax
	movq	%rax, 56(%rsp)
	movl	defaultfg(%rip), %eax
	movl	%eax, (%rsp)
	leaq	.LC104(%rip), %rax
	movq	%rax, 8(%rsp)
	movl	defaultbg(%rip), %eax
	movq	24+strescseq(%rip), %rdx
	movl	%eax, 16(%rsp)
	leaq	.LC105(%rip), %rax
	movq	%rax, 24(%rsp)
	movl	defaultcs(%rip), %eax
	andl	$-21, 80+term(%rip)
	movl	%eax, 32(%rsp)
	leaq	.LC106(%rip), %rax
	movq	%rax, 40(%rsp)
	movq	8+strescseq(%rip), %rax
	movl	$0, 160+strescseq(%rip)
	movb	$0, (%rax,%rdx)
	cmpb	$95, strescseq(%rip)     # APC ('_')?
	jne	.Lnot_kitty_apc
	cmpb	$71, (%rax)             # 'G' (Kitty Graphics)?
	jne	.Lnot_kitty_apc
	movq	%rax, %rdi
	movq	%rdx, %rsi
	call	kitty_handle
	jmp	.L1816
.Lnot_kitty_apc:
	movzbl	(%rax), %ecx
	testb	%cl, %cl
	je	.L1817
	movl	$1, %esi
	leaq	24+strescseq(%rip), %rdi
.L1823:
	cmpb	$59, %cl
	movq	%rax, (%rdi,%rsi,8)
	movsbl	%cl, %edx
	jne	.L1818
	jmp	.L1819
	.p2align 5
.L1820:
	movsbl	1(%rax), %edx
	addq	$1, %rax
	cmpl	$59, %edx
	je	.L1819
.L1818:
	testl	%edx, %edx
	jne	.L1820
	movl	%esi, %ebx
.L1822:
	movq	32+strescseq(%rip), %rbp
	movzbl	strescseq(%rip), %r12d
	xorl	%esi, %esi
	movl	$10, %edx
	movq	%rbp, %rdi
	movl	%ebx, 160+strescseq(%rip)
	call	*strtol@GOTPCREL(%rip)
	cmpb	$93, %r12b
	jne	.L1966
	cmpl	$52, %eax
	movl	%eax, %edi
	jg	.L1829
	testl	%eax, %eax
	js	.L1838
	cmpl	$52, %eax
	ja	.L1838
	leaq	.L1831(%rip), %rcx
	movl	%eax, %edx
	movslq	(%rcx,%rdx,4), %rdx
	addq	%rcx, %rdx
	jmp	*%rdx
	.section	.rodata.strhandle,"a",@progbits
	.align 4
	.align 4
.L1831:
	.long	.L1836-.L1831
	.long	.L1835-.L1831
	.long	.L1834-.L1831
	.long	.L1838-.L1831
	.long	.L1833-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1832-.L1831
	.long	.L1832-.L1831
	.long	.L1832-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1838-.L1831
	.long	.L1830-.L1831
	.section	.text.strhandle
.L1817:
	movzbl	strescseq(%rip), %eax
	cmpb	$95, %al
	jg	.L1901
	cmpb	$93, %al
	jg	.L1816
	cmpb	$80, %al
	je	.L1816
	cmpb	$93, %al
	.p2align 4,,5
	je	.L1816
.L1838:
	movq	stderr(%rip), %rcx
	movl	$20, %edx
	movl	$1, %esi
	leaq	.LC110(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	movsbl	strescseq(%rip), %edx
	movq	stderr(%rip), %rdi
	xorl	%eax, %eax
	leaq	.LC111(%rip), %rsi
	call	*fprintf@GOTPCREL(%rip)
	xorl	%ebp, %ebp
	cmpq	$0, 24+strescseq(%rip)
	leaq	.LC4(%rip), %r13
	leaq	.LC3(%rip), %r14
	leaq	.LC1(%rip), %r15
	jne	.L1886
	jmp	.L1895
.L1890:
	cmpl	$10, %ebx
	je	.L1967
	cmpl	$13, %ebx
	.p2align 4,,5
	je	.L1968
	cmpl	$27, %ebx
	.p2align 4,,2
	je	.L1969
	movl	%ebx, %edx
	movq	%r13, %rsi
	movq	%r12, %rdi
	xorl	%eax, %eax
	call	*fprintf@GOTPCREL(%rip)
.L1891:
	addq	$1, %rbp
	cmpq	24+strescseq(%rip), %rbp
	jnb	.L1895
.L1886:
	movq	8+strescseq(%rip), %rax
	movq	stderr(%rip), %r12
	movzbl	(%rax,%rbp), %ebx
	testl	%ebx, %ebx
	je	.L1970
	call	*__ctype_b_loc@GOTPCREL(%rip)
	movq	%rax, %rdx
	movq	(%rdx), %rdx
	movl	%ebx, %eax
	testb	$64, 1(%rdx,%rax,2)
	je	.L1890
	movq	%r12, %rsi
	movl	%ebx, %edi
	addq	$1, %rbp
	call	*putc@GOTPCREL(%rip)
	cmpq	24+strescseq(%rip), %rbp
	jb	.L1886
.L1895:
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	movq	stderr(%rip), %rcx
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	movl	$5, %edx
	movl	$1, %esi
	leaq	.LC112(%rip), %rdi
	popq	%r15
	jmp	*fwrite@GOTPCREL(%rip)
.L1819:
	addq	$1, %rsi
	cmpq	$17, %rsi
	leaq	1(%rax), %rdx
	movb	$0, (%rax)
	je	.L1903
	movzbl	1(%rax), %ecx
	movq	%rdx, %rax
	jmp	.L1823
.L1901:
	cmpb	$107, %al
	jne	.L1838
	movq	32+strescseq(%rip), %rbp
.L1828:
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	movq	%rbp, %rdi
.L1961:
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	xsettitle
.L1966:
	jle	.L1971
	cmpb	$95, %r12b
	jg	.L1972
	.p2align 4
.L1816:
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L1969:
	movq	%r12, %rcx
	movl	$4, %edx
	movl	$1, %esi
	movq	%r14, %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L1891
.L1967:
	movq	%r12, %rcx
	movl	$4, %edx
	movl	$1, %esi
	movq	%r15, %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L1891
.L1968:
	movq	%r12, %rcx
	movl	$4, %edx
	movl	$1, %esi
	leaq	.LC2(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L1891
.L1829:
	cmpl	$104, %eax
	je	.L1837
	subl	$110, %eax
	cmpl	$2, %eax
	.p2align 4,,2
	ja	.L1838
	cmpl	$1, %ebx
	jne	.L1838
	cltq
	salq	$4, %rax
	movl	(%rsp,%rax), %edi
	xorl	%esi, %esi
	movq	%rax, %rbx
	call	xsetcolorname
	testl	%eax, %eax
	je	.L1874
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	movq	8(%rsp,%rbx), %rdx
	movq	stderr(%rip), %rdi
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	leaq	.LC109(%rip), %rsi
	xorl	%eax, %eax
	popq	%r15
	jmp	*fprintf@GOTPCREL(%rip)
.L1970:
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	movq	%r12, %rsi
	popq	%r12
	popq	%r13
	popq	%r14
	movl	$10, %edi
	popq	%r15
	jmp	*putc@GOTPCREL(%rip)
.L1972:
	cmpb	$107, %r12b
	je	.L1828
	jmp	.L1838
.L1837:
	cmpl	$1, %ebx
	.p2align 4,,4
	je	.L1879
	movq	40+strescseq(%rip), %rdi
	movl	$10, %edx
	xorl	%esi, %esi
	call	*strtol@GOTPCREL(%rip)
	movl	%eax, %ebx
.L1878:
	xorl	%esi, %esi
	movl	%ebx, %edi
	call	xsetcolorname
	testl	%eax, %eax
	leaq	.LC103(%rip), %rbp
	je	.L1874
.L1897:
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	movq	stderr(%rip), %rdi
	leaq	72(%rsp), %rsp
	movl	%ebx, %edx
	popq	%rbx
	movq	%rbp, %rcx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	leaq	.LC108(%rip), %rsi
	xorl	%eax, %eax
	popq	%r15
	jmp	*fprintf@GOTPCREL(%rip)
.L1832:
	cmpl	$1, %ebx
	je	.L1838
	movq	40+strescseq(%rip), %rbp
	leal	-10(%rax), %ebx
	movzbl	0(%rbp), %eax
	subl	$63, %eax
	jne	.L1871
	movzbl	1(%rbp), %eax
.L1871:
	movslq	%ebx, %rbx
	salq	$4, %rbx
	testl	%eax, %eax
	movl	(%rsp,%rbx), %ecx
	jne	.L1872
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	xorl	%edx, %edx
	movl	%ecx, %esi
.L1963:
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	osc_color_response
.L1833:
	cmpl	$2, %ebx
	jle	.L1838
	movq	48+strescseq(%rip), %rbp
	movq	40+strescseq(%rip), %rdi
	xorl	%esi, %esi
	movl	$10, %edx
	call	*strtol@GOTPCREL(%rip)
	testq	%rbp, %rbp
	movl	%eax, %ebx
	je	.L1878
	cmpb	$63, 0(%rbp)
	jne	.L1881
	cmpb	$0, 1(%rbp)
	jne	.L1881
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	movl	$1, %edx
	xorl	%esi, %esi
	movl	%ebx, %edi
	jmp	.L1963
.L1830:
	cmpl	$2, %ebx
	jle	.L1816
	movl	allowwindowops(%rip), %eax
	testl	%eax, %eax
	je	.L1816
	movq	48+strescseq(%rip), %rbx
	movq	%rbx, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rdx
	andq	$-4, %rax
	addq	$4, %rax
	testb	$3, %dl
	cmove	%rdx, %rax
	shrq	$2, %rax
	leaq	1(%rax,%rax,2), %rdi
	call	*malloc@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, %r12
	je	.L1847
	movzbl	(%rbx), %ebp
	movq	%rax, %r13
	testb	%bpl, %bpl
	leaq	base64_digits.7(%rip), %r14
	je	.L1849
.L1848:
	call	*__ctype_b_loc@GOTPCREL(%rip)
	movq	(%rax), %rax
	jmp	.L1869
	.p2align 5
.L1851:
	movzbl	1(%rbx), %ebp
	addq	$1, %rbx
	testb	%bpl, %bpl
	je	.L1905
.L1869:
	movzbl	%bpl, %edx
	testb	$64, 1(%rax,%rdx,2)
	je	.L1851
	movzbl	(%r14,%rbp), %esi
	addq	$1, %rbx
	cmpb	$-1, %sil
	sete	%r10b
.L1850:
	movzbl	(%rbx), %edx
	testb	%dl, %dl
	jne	.L1853
	jmp	.L1849
	.p2align 5
.L1855:
	movzbl	1(%rbx), %edx
	addq	$1, %rbx
	testb	%dl, %dl
	je	.L1906
.L1853:
	movzbl	%dl, %ecx
	testb	$64, 1(%rax,%rcx,2)
	je	.L1855
	movsbl	(%r14,%rdx), %edi
	addq	$1, %rbx
	cmpb	$-1, %dil
	sete	%r9b
	movl	%edi, %r8d
	orl	%r10d, %r9d
.L1854:
	movzbl	(%rbx), %edx
	testb	%dl, %dl
	jne	.L1857
	jmp	.L1973
	.p2align 5
.L1860:
	movzbl	1(%rbx), %edx
	addq	$1, %rbx
	testb	%dl, %dl
	je	.L1907
.L1857:
	movzbl	%dl, %ecx
	testb	$64, 1(%rax,%rcx,2)
	je	.L1860
	movsbl	(%r14,%rdx), %r10d
	addq	$1, %rbx
	movl	%r10d, %r11d
	jmp	.L1965
	.p2align 5
.L1865:
	addq	$1, %rbx
.L1965:
	movzbl	(%rbx), %edx
	testb	%dl, %dl
	je	.L1908
	movzbl	%dl, %ecx
	testb	$64, 1(%rax,%rcx,2)
	je	.L1865
	movzbl	(%r14,%rdx), %edx
	addq	$1, %rbx
.L1863:
	testb	%r9b, %r9b
	jne	.L1849
	movl	%edi, %eax
	sarl	$4, %eax
	andl	$3, %eax
	sall	$2, %esi
	orl	%esi, %eax
	cmpl	$-1, %r10d
	movb	%al, 0(%r13)
	je	.L1864
	movl	%r10d, %eax
	sarl	$2, %eax
	andl	$15, %eax
	sall	$4, %r8d
	orl	%r8d, %eax
	cmpb	$-1, %dl
	movb	%al, 1(%r13)
	je	.L1974
	sall	$6, %r11d
	addq	$3, %r13
	orl	%edx, %r11d
	movb	%r11b, -1(%r13)
	movzbl	(%rbx), %ebp
	testb	%bpl, %bpl
	jne	.L1848
.L1849:
	xorl	%esi, %esi
	movb	$0, 0(%r13)
	movq	%r12, %rdi
	call	setsel
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	xorl	%edi, %edi
	popq	%r15
	jmp	clipcopy
.L1835:
	cmpl	$1, %ebx
	je	.L1816
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
.L1844:
	movq	40+strescseq(%rip), %rdi
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	xseticontitle
.L1834:
	cmpl	$1, %ebx
	je	.L1816
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	movq	40+strescseq(%rip), %rdi
	jmp	.L1961
.L1836:
	subl	$1, %ebx
	je	.L1816
	movq	40+strescseq(%rip), %rdi
	call	xsettitle
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	je	.L1844
.L1962:
	call	*__stack_chk_fail@GOTPCREL(%rip)
.L1971:
	cmpb	$80, %r12b
	je	.L1816
	.p2align 4,,4
	jmp	.L1838
.L1903:
	movl	$16, %ebx
	.p2align 4,,2
	jmp	.L1822
.L1881:
	movq	%rbp, %rsi
	movl	%ebx, %edi
	call	xsetcolorname
	testl	%eax, %eax
	jne	.L1897
.L1874:
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	tfulldirt
.L1905:
	movl	$1, %r10d
	movl	$-1, %esi
	jmp	.L1850
.L1908:
	movl	$-1, %edx
	jmp	.L1863
.L1907:
	movl	$-1, %r10d
	movl	$-1, %r11d
	jmp	.L1965
.L1906:
	movl	$1, %r9d
	movl	$-1, %edi
	movl	$-1, %r8d
	jmp	.L1854
.L1872:
	movq	%rbp, %rsi
	movl	%ecx, %edi
	call	xsetcolorname
	testl	%eax, %eax
	je	.L1874
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	movq	8(%rsp,%rbx), %rdx
	movq	stderr(%rip), %rdi
	leaq	72(%rsp), %rsp
	popq	%rbx
	movq	%rbp, %rcx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	leaq	.LC107(%rip), %rsi
	xorl	%eax, %eax
	popq	%r15
	jmp	*fprintf@GOTPCREL(%rip)
.L1879:
	xorl	%esi, %esi
	movl	$-1, %edi
	call	xsetcolorname
	testl	%eax, %eax
	je	.L1874
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L1962
	leaq	72(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	xloadcols
.L1973:
	testb	%r9b, %r9b
	jne	.L1849
	movl	%edi, %eax
	sarl	$4, %eax
	andl	$3, %eax
	sall	$2, %esi
	orl	%esi, %eax
	movb	%al, 0(%r13)
.L1864:
	addq	$1, %r13
	jmp	.L1849
.L1974:
	addq	$2, %r13
	jmp	.L1849
.L1847:
	call	*__errno_location@GOTPCREL(%rip)
	movl	(%rax), %edi
	call	*strerror@GOTPCREL(%rip)
	movq	%rax, %rsi
	leaq	.LC30(%rip), %rdi
	xorl	%eax, %eax
	call	die
	.size	strhandle, .-strhandle
	.section	.rodata.selnotify.str1.1,"aMS",@progbits,1
.LC113:
	.string	"INCR"
.LC114:
	.string	"Clipboard allocation failed\n"
.LC115:
	.string	"\033[200~"
.LC116:
	.string	"\033[201~"
	.section	.text.selnotify,"ax",@progbits
	.p2align 4
	.type	selnotify, @function
selnotify:
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-152(%rsp), %rsp
	movq	%fs:40, %r13
	movq	%r13, 136(%rsp)
	movq	%rdi, %r13
	movq	atom_incr(%rip), %rdx
	movl	0(%r13), %eax
	cmpl	$31, %eax
	je	.L2004
	cmpl	$28, %eax
	jne	.L1975
	movq	40(%r13), %rsi
.L1977:
	testq	%rsi, %rsi
	je	.L1975
	leaq	104(%rsp), %rax
	movq	%rax, 64(%rsp)
	leaq	100(%rsp), %rax
	movq	%rax, 56(%rsp)
	leaq	128(%rsp), %rax
	movq	%rax, 72(%rsp)
	movslq	%esi, %rax
	xorl	%ebp, %ebp
	leaq	xw(%rip), %r12
	leaq	120(%rsp), %r15
	leaq	112(%rsp), %r14
	movq	%rax, 88(%rsp)
	movq	%rsi, 48(%rsp)
	movq	%rdx, 80(%rsp)
	.p2align 4
.L1987:
	movq	64(%rsp), %rax
	movq	(%r12), %rdi
	movq	%rax, 24(%rsp)
	movq	56(%rsp), %rax
	movq	48(%rsp), %rdx
	movq	%rax, 16(%rsp)
	movq	72(%rsp), %rax
	movq	16+xw(%rip), %rsi
	xorl	%r9d, %r9d
	movq	%r15, 40(%rsp)
	movq	%r14, 32(%rsp)
	movq	%rax, 8(%rsp)
	movq	$0, (%rsp)
	movl	$2048, %r8d
	movq	%rbp, %rcx
	call	*XGetWindowProperty@GOTPCREL(%rip)
	testl	%eax, %eax
	jne	.L2005
	cmpl	$28, 0(%r13)
	je	.L2006
.L1980:
	movq	80(%rsp), %rax
	cmpq	%rax, 128(%rsp)
	je	.L2007
.L1981:
	movslq	100(%rsp), %rbx
	movq	120(%rsp), %rdi
	imulq	104(%rsp), %rbx
	shrq	$3, %rbx
	addq	%rdi, %rbx
	jmp	.L1983
.L1984:
	leaq	1(%rax), %rdi
	movb	$13, (%rax)
.L1983:
	movq	%rbx, %rdx
	subq	%rdi, %rdx
	movl	$10, %esi
	call	*memchr@GOTPCREL(%rip)
	testq	%rax, %rax
	jne	.L1984
	testb	$1, 26+win(%rip)
	je	.L1985
	testq	%rbp, %rbp
	je	.L2008
.L1985:
	movslq	100(%rsp), %rsi
	movq	120(%rsp), %rdi
	imulq	104(%rsp), %rsi
	movl	$1, %edx
	shrq	$3, %rsi
	call	ttywrite
	testb	$1, 26+win(%rip)
	je	.L1986
	cmpq	$0, 112(%rsp)
	je	.L2009
.L1986:
	movq	120(%rsp), %rdi
	call	*XFree@GOTPCREL(%rip)
	movslq	100(%rsp), %rax
	imulq	104(%rsp), %rax
	shrq	$5, %rax
	addq	%rax, %rbp
.L1982:
	cmpq	$0, 112(%rsp)
	jne	.L1987
	movslq	48(%rsp), %rsi
	movq	16+xw(%rip), %rdi
	call	wire_delete_property
.L1975:
	movq	136(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L2010
	leaq	152(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L2006:
	movq	104(%rsp), %rax
	orq	112(%rsp), %rax
	jne	.L1980
	andq	$-4194305, 200+xw(%rip)
	call	wire_sync_event_mask
	movq	80(%rsp), %rax
	cmpq	%rax, 128(%rsp)
	jne	.L1981
	.p2align 4
.L2007:
	orq	$4194304, 200+xw(%rip)
	call	wire_sync_event_mask
	movq	88(%rsp), %rsi
	movq	16+xw(%rip), %rdi
	call	wire_delete_property
	jmp	.L1982
.L2008:
	xorl	%edx, %edx
	movl	$6, %esi
	leaq	.LC115(%rip), %rdi
	call	ttywrite
	jmp	.L1985
.L2009:
	xorl	%edx, %edx
	movl	$6, %esi
	leaq	.LC116(%rip), %rdi
	call	ttywrite
	jmp	.L1986
.L2004:
	movq	56(%r13), %rsi
	jmp	.L1977
.L2005:
	movq	stderr(%rip), %rcx
	movl	$28, %edx
	movl	$1, %esi
	leaq	.LC114(%rip), %rdi
	call	*fwrite@GOTPCREL(%rip)
	jmp	.L1975
.L2010:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	selnotify, .-selnotify
	.section	.text.propnotify,"ax",@progbits
	.p2align 4
	.type	propnotify, @function
propnotify:
	pushq	%rbx
	movq	%rdi, %rbx
	movq	atom_clipboard(%rip), %rax
	movl	56(%rbx), %edx
	testl	%edx, %edx
	jne	.L2011
	movq	40(%rbx), %rdx
	cmpq	%rax, %rdx
	je	.L2014
	cmpq	$1, %rdx
	je	.L2014
.L2011:
	popq	%rbx
	ret
.L2014:
	movq	%rbx, %rdi
	popq	%rbx
	jmp	selnotify
	.size	propnotify, .-propnotify
	.section	.rodata.focus.str1.1,"aMS",@progbits,1
.LC117:
	.string	"\033[I"
.LC118:
	.string	"\033[O"
	.section	.text.focus,"ax",@progbits
	.p2align 4
	.type	focus, @function
focus:
	cmpl	$1, 40(%rdi)
	je	.L2039
	leaq	-8(%rsp), %rsp
	movb	$1, cursor_dirty(%rip)
	cmpl	$9, (%rdi)
	je	.L2023
.L2025:
	movl	24+win(%rip), %eax
	movl	%eax, %edx
	andl	$-3, %edx
	testb	$32, %ah
	movl	%edx, 24+win(%rip)
	jne	.L2043
.L2019:
	leaq	8(%rsp), %rsp
	ret
.L2023:
	xorl	%edi, %edi
	orl	$2, 24+win(%rip)
	call	xseturgency
	testb	$32, 25+win(%rip)
	je	.L2019
	xorl	%edx, %edx
	movl	$3, %esi
	leaq	.LC117(%rip), %rdi
	leaq	8(%rsp), %rsp
	jmp	ttywrite
.L2043:
	xorl	%edx, %edx
	movl	$3, %esi
	leaq	.LC118(%rip), %rdi
	leaq	8(%rsp), %rsp
	jmp	ttywrite
.L2039:
	ret
	.size	focus, .-focus
	.section	.rodata.mousereport.str1.1,"aMS",@progbits,1
.LC119:
	.string	"\033[<%d;%d;%d%c"
.LC120:
	.string	"\033[M%c%c%c"
	.section	.text.mousereport,"ax",@progbits
	.p2align 4
	.type	mousereport, @function
mousereport:
	pushq	%rbx
	leaq	-64(%rsp), %rsp
	movl	64(%rdi), %eax
	movq	%fs:40, %rcx
	movq	%rcx, 56(%rsp)
	movq	%rdi, %rcx
	subl	$2, %eax
	js	.L2083
	movl	win(%rip), %edx
	cmpl	%edx, %eax
	leal	-1(%rdx), %esi
	cmovge	%esi, %eax
.L2045:
	movl	%eax, %edx
	sarl	$31, %edx
	idivl	20+win(%rip)
	movl	%eax, %esi
	movl	68(%rcx), %eax
	subl	$2, %eax
	js	.L2084
	movl	4+win(%rip), %edx
	cmpl	%edx, %eax
	leal	-1(%rdx), %edi
	cmovge	%edi, %eax
.L2046:
	movl	%eax, %edx
	movl	(%rcx), %r8d
	sarl	$31, %edx
	idivl	16+win(%rip)
	cmpl	$6, %r8d
	movl	80(%rcx), %r9d
	je	.L2117
	movl	84(%rcx), %edi
	leal	-1(%rdi), %r10d
	cmpl	$10, %r10d
	ja	.L2044
	movl	24+win(%rip), %edx
	movl	%edx, %r11d
	andl	$16384, %r11d
	cmpl	$5, %r8d
	je	.L2055
	andl	$512, %edx
	cmpl	$7, %edi
	movl	%esi, ox.1(%rip)
	movl	%eax, oy.0(%rip)
	leal	120(%rdi), %ecx
	jle	.L2118
.L2066:
	testl	%r11d, %r11d
	jne	.L2072
.L2069:
	leal	0(,%r9,4), %edi
	andl	$20, %edi
	andl	$8, %r9d
	movl	%r9d, %r10d
	movl	%edi, %r9d
	orl	%r10d, %r9d
	addl	%r9d, %ecx
	testl	%edx, %edx
	jne	.L2119
.L2059:
	cmpl	$222, %esi
	jg	.L2044
	cmpl	$222, %eax
	jg	.L2044
	leaq	16(%rsp), %rbx
	leal	33(%rax), %r9d
	leal	33(%rsi), %r8d
	addl	$32, %ecx
	movl	$40, %esi
	leaq	.LC120(%rip), %rdx
	movq	%rbx, %rdi
	xorl	%eax, %eax
	call	*snprintf@GOTPCREL(%rip)
	movl	$6, %esi
.L2073:
	xorl	%edx, %edx
	movq	%rbx, %rdi
	call	ttywrite
.L2044:
	movq	56(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L2120
	leaq	64(%rsp), %rsp
	popq	%rbx
	ret
.L2084:
	xorl	%eax, %eax
	jmp	.L2046
.L2083:
	xorl	%eax, %eax
	jmp	.L2045
.L2117:
	cmpl	%esi, ox.1(%rip)
	je	.L2121
.L2048:
	movl	24+win(%rip), %r11d
	testl	$32784, %r11d
	je	.L2044
	testb	$16, %r11b
	movl	buttons(%rip), %edi
	jne	.L2122
.L2085:
	movl	$1, %edx
	movl	$1, %r10d
	.p2align 5
	.p2align 4
.L2051:
	leal	-1(%rdx), %ecx
	movl	%r10d, %ebx
	sall	%cl, %ebx
	testl	%edi, %ebx
	jne	.L2123
	addl	$1, %edx
	cmpl	$12, %edx
	jne	.L2051
	movl	%r11d, %edx
	andl	$16384, %edx
	andl	$512, %r11d
	movl	%esi, ox.1(%rip)
	movl	%eax, oy.0(%rip)
	je	.L2124
	testl	%edx, %edx
	movl	$35, %ecx
	jne	.L2091
	leal	0(,%r9,4), %edx
	andl	$20, %edx
	andl	$8, %r9d
	orl	%r9d, %edx
	leal	35(%rdx), %ecx
	jmp	.L2091
.L2072:
	testl	%edx, %edx
	je	.L2059
.L2091:
	movl	$77, %edx
.L2065:
	leaq	16(%rsp), %rbx
	movl	%edx, (%rsp)
	leal	1(%rax), %r9d
	leal	1(%rsi), %r8d
	leaq	.LC119(%rip), %rdx
	movl	$40, %esi
	movq	%rbx, %rdi
	xorl	%eax, %eax
	call	*snprintf@GOTPCREL(%rip)
	movslq	%eax, %rsi
	jmp	.L2073
.L2118:
	cmpl	$3, %edi
	leal	60(%rdi), %ecx
	cmovle	%r10d, %ecx
	jmp	.L2066
.L2122:
	testl	%edi, %edi
	jne	.L2085
	jmp	.L2044
.L2055:
	testl	%r11d, %r11d
	.p2align 4,,6
	jne	.L2044
	leal	-4(%rdi), %ecx
	cmpl	$1, %ecx
	.p2align 4,,2
	jbe	.L2044
	andb	$2, %dh
	movl	%esi, ox.1(%rip)
	movl	%eax, oy.0(%rip)
	je	.L2125
	cmpl	$7, %edi
	jle	.L2126
	leal	0(,%r9,4), %edx
	andl	$20, %edx
	andl	$8, %r9d
	orl	%edx, %r9d
	leal	120(%rdi,%r9), %ecx
.L2075:
	movl	$109, %edx
	jmp	.L2065
.L2125:
	leal	0(,%r9,4), %edx
	andl	$20, %edx
	andl	$8, %r9d
	orl	%r9d, %edx
	leal	3(%rdx), %ecx
	jmp	.L2059
.L2121:
	cmpl	%eax, oy.0(%rip)
	jne	.L2048
	jmp	.L2044
.L2119:
	cmpl	$5, %r8d
	movl	$77, %edx
	je	.L2075
	.p2align 4,,2
	jmp	.L2065
.L2123:
	movl	%r11d, %edi
	andl	$16384, %edi
	andl	$512, %r11d
	movl	%esi, ox.1(%rip)
	movl	%eax, oy.0(%rip)
	je	.L2127
	cmpl	$7, %edx
	jle	.L2128
	testl	%edi, %edi
	leal	152(%rdx), %ecx
	movl	$77, %edx
	jne	.L2065
	leal	0(,%r9,4), %edi
	andl	$20, %edi
	andl	$8, %r9d
	orl	%r9d, %edi
	addl	%edi, %ecx
	jmp	.L2065
.L2127:
	cmpl	$7, %edx
	jle	.L2064
	testl	%edi, %edi
	leal	152(%rdx), %ecx
	jne	.L2059
	leal	0(,%r9,4), %edx
	andl	$20, %edx
	andl	$8, %r9d
	orl	%edx, %r9d
	addl	%r9d, %ecx
	jmp	.L2059
.L2128:
	cmpl	$3, %edx
	jle	.L2070
	testl	%edi, %edi
	leal	92(%rdx), %ecx
	jne	.L2091
.L2089:
	movl	$512, %edx
	jmp	.L2069
.L2126:
	cmpl	$3, %edi
	jle	.L2068
	leal	60(%rdi), %ecx
	movl	$512, %edx
	jmp	.L2069
.L2070:
	testl	%edi, %edi
	leal	31(%rdx), %ecx
	je	.L2089
	jmp	.L2091
.L2124:
	testl	%edx, %edx
	movl	$35, %ecx
	jne	.L2059
	leal	0(,%r9,4), %edx
	andl	$20, %edx
	andl	$8, %r9d
	orl	%r9d, %edx
	leal	35(%rdx), %ecx
	jmp	.L2059
.L2064:
	cmpl	$3, %edx
	jle	.L2067
	testl	%edi, %edi
	leal	92(%rdx), %ecx
	jne	.L2059
.L2116:
	leal	0(,%r9,4), %edx
	andl	$20, %edx
	andl	$8, %r9d
	orl	%r9d, %edx
	addl	%edx, %ecx
	jmp	.L2059
.L2068:
	movl	%r10d, %ecx
	movl	$512, %edx
	jmp	.L2069
.L2067:
	testl	%edi, %edi
	leal	31(%rdx), %ecx
	jne	.L2059
	jmp	.L2116
.L2120:
	.p2align 4,,6
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	mousereport, .-mousereport
	.section	.text.bmotion,"ax",@progbits
	.p2align 4
	.type	bmotion, @function
bmotion:
	testl	$49176, 24+win(%rip)
	je	.L2130
	testb	$1, 80(%rdi)
	je	.L2134
.L2130:
	xorl	%esi, %esi
	jmp	mousesel
.L2134:
	jmp	mousereport
	.size	bmotion, .-bmotion
	.section	.text.brelease,"ax",@progbits
	.p2align 4
	.type	brelease, @function
brelease:
	pushq	%rbp
	pushq	%rbx
	movq	%rdi, %rbx
	leaq	-8(%rsp), %rsp
	movl	84(%rdi), %ebp
	leal	-1(%rbp), %ecx
	cmpl	$10, %ecx
	ja	.L2136
	movl	$-2, %eax
	roll	%cl, %eax
	andl	%eax, buttons(%rip)
.L2136:
	testl	$49176, 24+win(%rip)
	je	.L2137
	testb	$1, 80(%rbx)
	je	.L2149
.L2137:
	movl	80(%rbx), %edi
	movl	$1, %edx
	movl	%ebp, %esi
	call	mouseaction.isra.0
	testb	$1, %al
	jne	.L2135
	cmpl	$1, %ebp
	je	.L2150
.L2135:
	leaq	8(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	ret
.L2150:
	leaq	8(%rsp), %rsp
	movq	%rbx, %rdi
	popq	%rbx
	movl	$1, %esi
	popq	%rbp
	jmp	mousesel
.L2149:
	leaq	8(%rsp), %rsp
	movq	%rbx, %rdi
	popq	%rbx
	popq	%rbp
	jmp	mousereport
	.size	brelease, .-brelease
	.section	.text.bpress,"ax",@progbits
	.p2align 4
	.type	bpress, @function
bpress:
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-32(%rsp), %rsp
	movl	84(%rdi), %r12d
	movq	%fs:40, %rbx
	movq	%rbx, 24(%rsp)
	movq	%rdi, %rbx
	leal	-1(%r12), %ecx
	cmpl	$10, %ecx
	ja	.L2152
	movl	$1, %eax
	sall	%cl, %eax
	orl	%eax, buttons(%rip)
.L2152:
	testl	$49176, 24+win(%rip)
	je	.L2153
	testb	$1, 80(%rbx)
	je	.L2168
.L2153:
	movl	80(%rbx), %edi
	xorl	%edx, %edx
	movl	%r12d, %esi
	call	mouseaction.isra.0
	testl	%eax, %eax
	movl	%eax, %ebp
	jne	.L2151
	cmpl	$1, %r12d
	je	.L2169
.L2151:
	movq	24(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L2167
	leaq	32(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	ret
.L2169:
	movq	%rsp, %rsi
	movl	$1, %edi
	call	*clock_gettime@GOTPCREL(%rip)
	movq	(%rsp), %rax
	movq	8(%rsp), %rcx
	movq	%rax, %rdx
	subq	40+xsel(%rip), %rdx
	imulq	$1000, %rdx, %rdx
	movsd	.LC91(%rip), %xmm2
	movl	$2, %r8d
	cvtsi2sdq	%rdx, %xmm0
	movq	%rcx, %rdx
	subq	48+xsel(%rip), %rdx
	cvtsi2sdq	%rdx, %xmm1
	divsd	%xmm2, %xmm1
	addsd	%xmm1, %xmm0
	movsd	.LC121(%rip), %xmm1
	comisd	%xmm0, %xmm1
	jnb	.L2156
	subq	32+xsel(%rip), %rcx
	cvtsi2sdq	%rcx, %xmm1
	subq	24+xsel(%rip), %rax
	imulq	$1000, %rax, %rax
	divsd	%xmm2, %xmm1
	xorl	%r8d, %r8d
	cvtsi2sdq	%rax, %xmm0
	addsd	%xmm1, %xmm0
	movsd	.LC122(%rip), %xmm1
	comisd	%xmm0, %xmm1
	setnb	%r8b
.L2156:
	movdqu	24+xsel(%rip), %xmm0
	movl	68(%rbx), %eax
	movdqu	%xmm0, 40+xsel(%rip)
	movdqa	(%rsp), %xmm0
	subl	$2, %eax
	movdqu	%xmm0, 24+xsel(%rip)
	js	.L2161
	movl	4+win(%rip), %edx
	cmpl	%edx, %eax
	leal	-1(%rdx), %ecx
	cmovge	%ecx, %eax
.L2157:
	movl	%eax, %edx
	sarl	$31, %edx
	idivl	16+win(%rip)
	movl	%eax, %esi
	movl	64(%rbx), %eax
	subl	$2, %eax
	js	.L2158
	movl	win(%rip), %edx
	cmpl	%edx, %eax
	leal	-1(%rdx), %ebp
	cmovl	%eax, %ebp
.L2158:
	movl	%ebp, %edx
	movl	%ebp, %eax
	sarl	$31, %edx
	idivl	20+win(%rip)
	movl	%r8d, %edx
	movl	%eax, %edi
	call	selstart
	jmp	.L2151
.L2168:
	movq	24(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L2167
	leaq	32(%rsp), %rsp
	movq	%rbx, %rdi
	popq	%rbx
	popq	%rbp
	popq	%r12
	jmp	mousereport
.L2161:
	xorl	%eax, %eax
	jmp	.L2157
.L2167:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	bpress, .-bpress
	.section	.text.ttysend,"ax",@progbits
	.p2align 4
	.type	ttysend, @function
ttysend:
	pushq	%rbx
	movq	(%rdi), %rbx
	movq	%rbx, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rsi
	movq	%rbx, %rdi
	movl	$1, %edx
	popq	%rbx
	jmp	ttywrite
	.size	ttysend, .-ttysend
	.section	.text.kpress,"ax",@progbits
	.p2align 4
	.type	kpress, @function
kpress:
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	leaq	-96(%rsp), %rsp
	movq	%fs:40, %rax
	movq	%rax, 88(%rsp)
	xorl	%eax, %eax
	testb	$64, 24+win(%rip)
	movq	$0, 8(%rsp)
	jne	.L2172
	movq	%rdi, %rbx
	jmp	.L2174
.L2175:
	leaq	shortcuts(%rip), %rax
	movq	8(%rsp), %rdx
	leaq	640(%rax), %rcx
.L2179:
	cmpq	%rdx, 8(%rax)
	je	.L2225
.L2176:
	addq	$32, %rax
	cmpq	%rcx, %rax
	jne	.L2179
	cmpq	$-1, %rdx
	movl	80(%rbx), %r11d
	je	.L2180
	cmpq	$59, %rdx
	jne	.Lctrl_semi_skip
	movl	%r11d, %eax
	andl	$12, %eax
	cmpl	$4, %eax
	jne	.Lctrl_semi_skip
	leaq	.Lcsi_ctrl_semi(%rip), %rdi
	movl	$7, %esi
	movl	$1, %edx
	call	ttywrite
	jmp	.L2172
.Lctrl_semi_skip:
	cmpw	$-769, %dx
	jbe	.L2181
.L2180:
	movl	24+win(%rip), %eax
	movl	%r11d, %r12d
	movl	%eax, %r10d
	movl	%eax, %ebx
	andl	$256, %eax
	movl	%eax, %r8d
	leaq	key(%rip), %rax
	andl	$4, %r10d
	andl	$131072, %ebx
	andl	$-24593, %r12d
	leaq	6688(%rax), %rdi
	jmp	.L2190
.L2226:
	cmpl	%r12d, %ecx
	je	.L2183
.L2182:
	addq	$32, %rax
	cmpq	%rdi, %rax
	je	.L2181
.L2190:
	cmpq	(%rax), %rdx
	jne	.L2182
	movl	8(%rax), %ecx
	cmpl	$-1, %ecx
	jne	.L2226
.L2183:
	testl	%r10d, %r10d
	movzbl	24(%rax), %ecx
	je	.L2184
	movl	%ecx, %r9d
	shrb	$7, %r9b
.L2185:
	testb	%r9b, %r9b
	jne	.L2182
	testl	%ebx, %ebx
	je	.L2186
	cmpb	$2, %cl
	je	.L2182
.L2186:
	testl	%r8d, %r8d
	movzbl	25(%rax), %ecx
	je	.L2187
	shrb	$7, %cl
.L2188:
	testb	%cl, %cl
	jne	.L2182
	movq	16(%rax), %rbx
	testq	%rbx, %rbx
	je	.L2181
	movq	%rbx, %rdi
	call	*strlen@GOTPCREL(%rip)
	movq	%rax, %rsi
	movl	$1, %edx
	movq	%rbx, %rdi
	call	ttywrite
	.p2align 4
.L2172:
	movq	88(%rsp), %rax
	subq	%fs:40, %rax
	jne	.L2227
	leaq	96(%rsp), %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	ret
.L2225:
	movl	(%rax), %edi
	cmpl	$-1, %edi
	je	.L2177
	movl	80(%rbx), %r8d
	andl	$-24593, %r8d
	cmpl	%r8d, %edi
	jne	.L2176
.L2177:
	leaq	24(%rax), %rdi
	call	*16(%rax)
	jmp	.L2172
.L2174:
	leaq	16(%rsp), %rbp
	movq	%rbp, %rsi
	leaq	8(%rsp), %rcx
	xorl	%r8d, %r8d
	movl	$64, %edx
	movq	%rbx, %rdi
	call	*XLookupString@GOTPCREL(%rip)
	movslq	%eax, %rsi
	jmp	.L2175
.L2184:
	testb	%cl, %cl
	setg	%r9b
	jmp	.L2185
.L2181:
	testl	%esi, %esi
	je	.L2172
	cmpl	$1, %esi
	je	.L2228
.L2192:
	movl	$1, %edx
	movq	%rbp, %rdi
	call	ttywrite
	jmp	.L2172
.L2187:
	testb	%cl, %cl
	setg	%cl
	jmp	.L2188
.L2228:
	andl	$8, %r11d
	movl	$1, %esi
	je	.L2192
	testb	$4, 25+win(%rip)
	movsbl	16(%rsp), %eax
	je	.L2193
	cmpb	$127, %al
	je	.L2192
	orb	$-128, %al
	movq	%rbp, %rsi
	movl	%eax, %edi
	call	utf8encode
	movq	%rax, %rsi
	jmp	.L2192
.L2193:
	movb	%al, 17(%rsp)
	movb	$27, 16(%rsp)
	movl	$2, %esi
	jmp	.L2192
.L2227:
	call	*__stack_chk_fail@GOTPCREL(%rip)
	.size	kpress, .-kpress
	.section	.rodata.main.str1.1,"aMS",@progbits,1
.Lcsi_ctrl_semi:
	.ascii	"\033[59;5u"
.LC123:
	.string	"st"
	.section	.rodata.main.str1.8,"aMS",@progbits,1
	.align 8
.LC124:
	.string	"Terminess Nerd Font:size=9:antialias=true:autohint=true"
	.section	.rodata.main.str1.1
.LC125:
	.string	"%s 0.9.3\n"
.LC126:
	.string	"can't open display\n"
.LC127:
	.string	"could not init fontconfig.\n"
.LC129:
	.string	"gray90"
.LC130:
	.string	"black"
.LC131:
	.string	"_XEMBED"
.LC132:
	.string	"WM_DELETE_WINDOW"
.LC133:
	.string	"_NET_WM_NAME"
.LC134:
	.string	"_NET_WM_ICON_NAME"
.LC135:
	.string	"_NET_WM_PID"
.LC_WM_PROTOCOLS:
	.string	"WM_PROTOCOLS"
.LC136:
	.string	"UTF8_STRING"
.LC137:
	.string	"%lu"
.LC138:
	.string	"WINDOWID"
	.section	.text.startup.main,"ax",@progbits
	.p2align 4
	.globl	main
	.type	main, @function
main:
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	leal	-1(%rdi), %ebp
	pushq	%rbx
	leaq	8(%rsi), %rbx
	leaq	-312(%rsp), %rsp
	movq	%fs:40, %rax
	movq	%rax, 296(%rsp)
	xorl	%eax, %eax
	movq	(%rsi), %rax
	movl	$0, 244+xw(%rip)
	movq	%rax, argv0(%rip)
	movq	8(%rsi), %rax
	movq	$0, 248+xw(%rip)
	testq	%rax, %rax
	movl	$2, 28+win(%rip)
	je	.L2231
	leaq	.L2235(%rip), %r12
.L2230:
	cmpb	$45, (%rax)
	jne	.L2231
	movzbl	1(%rax), %edx
	testb	%dl, %dl
	je	.L2231
	cmpb	$45, %dl
	je	.L2327
.L2232:
	movq	(%rbx), %rcx
	movzbl	1(%rcx), %eax
	testb	%al, %al
	je	.L2250
	movl	$1, %edx
.L2261:
	subl	$84, %eax
	cmpb	$35, %al
	ja	.L2233
	movzbl	%al, %eax
	movslq	(%r12,%rax,4), %rax
	addq	%r12, %rax
	jmp	*%rax
	.section	.rodata.main,"a",@progbits
	.align 4
	.align 4
.L2235:
	.long	.L2237-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2246-.L2235
	.long	.L2233-.L2235
	.long	.L2245-.L2235
	.long	.L2233-.L2235
	.long	.L2244-.L2235
	.long	.L2243-.L2235
	.long	.L2242-.L2235
	.long	.L2233-.L2235
	.long	.L2241-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2240-.L2235
	.long	.L2233-.L2235
	.long	.L2239-.L2235
	.long	.L2238-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2233-.L2235
	.long	.L2237-.L2235
	.long	.L2233-.L2235
	.long	.L2236-.L2235
	.long	.L2234-.L2235
	.section	.text.startup.main
.L2233:
	call	usage
.L2237:
	leaq	1(%rcx,%rdx), %rax
	cmpb	$0, (%rax)
	jne	.L2259
	movq	8(%rbx), %rax
	testq	%rax, %rax
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2259:
	movq	%rax, opt_title(%rip)
.L2250:
	movq	%rbx, %rax
	movq	8(%rax), %rax
	subl	$1, %ebp
	addq	$8, %rbx
	testq	%rax, %rax
	jne	.L2230
.L2231:
	testl	%ebp, %ebp
	jle	.L2252
	movq	%rbx, opt_cmd(%rip)
.L2252:
	cmpq	$0, opt_title(%rip)
	je	.L2328
.L2266:
	movl	cols(%rip), %edi
	movl	rows(%rip), %esi
	testl	%edi, %edi
	movl	$1, %eax
	cmove	%eax, %edi
	testl	%esi, %esi
	movl	%edi, cols(%rip)
	cmove	%eax, %esi
	movl	%esi, rows(%rip)
	call	tnew
	movl	cols(%rip), %ebx
	movd	%ebx, %xmm2
	pinsrd	$1, rows(%rip), %xmm2
	movq	%xmm2, %rbp
	call	*getpid@GOTPCREL(%rip)
	xorl	%edi, %edi
	movl	%eax, 60(%rsp)
	call	*XOpenDisplay@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	%rax, %rdi
	movq	%rax, xw(%rip)
	je	.L2329
	movl	224(%rax), %eax         # dpy->default_screen (XDefaultScreen)
	movq	xw(%rip), %rdi
	movl	%eax, %esi
	movl	%eax, 240+xw(%rip)
	movslq	%esi, %rax
	shlq	$7, %rax
	addq	232(%rdi), %rax
	movq	64(%rax), %rax          # screen->root_visual (XDefaultVisual)
	movq	%rax, 120+xw(%rip)
	call	*FcInit@GOTPCREL(%rip)
	testl	%eax, %eax
	je	.L2330
	movq	opt_font(%rip), %rdi
	testq	%rdi, %rdi
	je	.L2331
.L2270:
	xorpd	%xmm0, %xmm0
	movq	%rdi, usedfont(%rip)
	call	xloadfonts
	movslq	240+xw(%rip), %rax
	movq	xw(%rip), %rdi
	shlq	$7, %rax
	addq	232(%rdi), %rax
	movq	80(%rax), %rax          # screen->cmap (XDefaultColormap)
	movq	%rax, 8+xw(%rip)
	call	xloadcols
	movq	16+win(%rip), %xmm0
	movq	%rbp, %xmm3
	pshufd	$225, %xmm0, %xmm0
	pmulld	%xmm3, %xmm0
	movq	.LC128(%rip), %xmm1
	movl	256+xw(%rip), %eax
	movq	xw(%rip), %rdi
	paddd	%xmm1, %xmm0
	testb	$16, %al
	movl	240+xw(%rip), %esi
	movq	%xmm0, 8+win(%rip)
	je	.L2271
	movslq	%esi, %rdx
	salq	$7, %rdx
	addq	232(%rdi), %rdx
	movl	24(%rdx), %edx
	movd	%xmm0, %ecx
	subl	%ecx, %edx
	movl	248+xw(%rip), %ecx
	addl	%ecx, %edx
	subl	$2, %edx
	movl	%edx, 248+xw(%rip)
.L2271:
	testb	$32, %al
	jne	.L2332
.L2272:
	movl	defaultbg(%rip), %eax
	salq	$4, %rax
	addq	dc(%rip), %rax
	movq	(%rax), %rax
	movl	$1, 160+xw(%rip)
	movq	%rax, 136+xw(%rip)
	movq	%rax, 152+xw(%rip)
	movq	8+xw(%rip), %rax
	movq	$2334735, 200+xw(%rip)
	movq	%rax, 224+xw(%rip)
	movq	xw(%rip), %rdi
	movslq	240+xw(%rip), %rax
	shlq	$7, %rax
	addq	232(%rdi), %rax
	movq	16(%rax), %rax          # screen->root (XRootWindow)
	movq	opt_embed(%rip), %rdi
	movq	%rax, %rbp
	testq	%rdi, %rdi
	je	.L2333
	xorl	%esi, %esi
	xorl	%edx, %edx
	call	*strtol@GOTPCREL(%rip)
	testq	%rax, %rax
	movq	120+xw(%rip), %r13
	movl	240+xw(%rip), %esi
	movq	xw(%rip), %rdi
	movq	%rax, %r12
	jne	.L2334
.L2273:
	movq	xw(%rip), %rdi
	movslq	240+xw(%rip), %rax
	shlq	$7, %rax
	addq	232(%rdi), %rax
	movl	56(%rax), %eax          # screen->root_depth (XDefaultDepth)
	# Pure Wire CreateWindow (Opcode 1)
	movl	%eax, %r11d             # %r11d = depth
	movq	xw(%rip), %rdi
	call	*72(%rdi)               # dpy->resource_alloc(dpy) (XAllocID macro)
	movq	%rax, 16+xw(%rip)       # save Window XID in xw.win
	subq	$64, %rsp               # 64 bytes stack buffer for 52-byte wire request
	shll	$8, %r11d
	orl	$0x000d0001, %r11d       # opcode = 1, length = 13 words (52 bytes)
	movl	%r11d, (%rsp)
	movl	16+xw(%rip), %eax
	movl	%eax, 4(%rsp)           # wid
	movl	%ebp, 8(%rsp)           # parent
	movzwl	248+xw(%rip), %eax      # x
	movzwl	252+xw(%rip), %edx      # y
	shll	$16, %edx
	orl	%edx, %eax
	movl	%eax, 12(%rsp)
	movzwl	8+win(%rip), %eax       # width
	movzwl	12+win(%rip), %edx      # height
	shll	$16, %edx
	orl	%edx, %eax
	movl	%eax, 16(%rsp)
	movl	$0x00010000, 20(%rsp)   # border_width = 0, class = InputOutput (1)
	movl	8(%r13), %eax           # visualid (from Visual struct)
	movl	%eax, 24(%rsp)
	movl	$0x0000281a, 28(%rsp)   # valuemask (0x281a)
	movl	136+xw(%rip), %eax      # background-pixel
	movl	%eax, 32(%rsp)
	movl	152+xw(%rip), %eax      # border-pixel
	movl	%eax, 36(%rsp)
	movl	$1, 40(%rsp)            # bit-gravity = NorthWest (1)
	movl	200+xw(%rip), %eax      # event-mask (2334735)
	movl	%eax, 44(%rsp)
	movl	8+xw(%rip), %eax        # colormap
	movl	%eax, 48(%rsp)

	# Write packet directly via flushed wire_send_buf
	movq	%rsp, %rdi              # buf
	movl	$52, %esi               # count = 52 bytes
	call	wire_send_buf
	addq	$64, %rsp
.L2274:
	leaq	96(%rsp), %rdx
	xorl	%eax, %eax
	movq	%rdx, %rdi
	movl	$32, %ecx
	rep stosl
	movq	16+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	movq	%rdx, %rcx
	movl	$65536, %edx
	call	*XCreateGC@GOTPCREL(%rip)
	movq	%rax, 240+dc(%rip)
	movq	xw(%rip), %rdi
	call	*XFlush@GOTPCREL(%rip)

	movq	xw(%rip), %rdi
	movslq	240+xw(%rip), %rax
	shlq	$7, %rax
	addq	232(%rdi), %rax
	movl	56(%rax), %r8d
	# Detect standard 24-bit XRGB8888 TrueColor visual for zero-call inline TrueColor
	movb	$0, fast_truecolor(%rip)
	cmpl	$24, %r8d
	jne	.Lno_fast_tc
	movq	120+xw(%rip), %rax
	cmpl	$4, 16(%rax)
	jne	.Lno_fast_tc
	cmpq	$0xff0000, 24(%rax)
	jne	.Lno_fast_tc
	cmpq	$0x00ff00, 32(%rax)
	jne	.Lno_fast_tc
	cmpq	$0x0000ff, 40(%rax)
	jne	.Lno_fast_tc
	movb	$1, fast_truecolor(%rip)
.Lno_fast_tc:
	movq	16+xw(%rip), %rsi
	movl	8+win(%rip), %edx
	movl	12+win(%rip), %ecx
	call	*XCreatePixmap@GOTPCREL(%rip)
	movq	%rax, 24+xw(%rip)
	movl	defaultbg(%rip), %eax
	movq	240+dc(%rip), %rsi
	salq	$4, %rax
	addq	dc(%rip), %rax
	movq	(%rax), %rdx
	movq	xw(%rip), %rdi
	call	*XSetForeground@GOTPCREL(%rip)

	# Pure Wire PolyFillRectangle (Opcode 70)
	subq	$24, %rsp
	movl	$0x00050046, (%rsp)     # opcode = 70 (X_PolyFillRectangle), len = 5 (20 bytes)
	movl	24+xw(%rip), %eax
	movl	%eax, 4(%rsp)           # drawable
	movq	240+dc(%rip), %rax
	movl	8(%rax), %eax           # gc->gid (GContext XID)
	movl	%eax, 8(%rsp)           # gc XID
	movl	$0, 12(%rsp)            # x = 0, y = 0
	movzwl	8+win(%rip), %eax       # width
	movzwl	12+win(%rip), %edx      # height
	shll	$16, %edx
	orl	%edx, %eax
	movl	%eax, 16(%rsp)
	movq	%rsp, %rdi
	movl	$20, %esi
	call	wire_send_buf
	addq	$24, %rsp
	movslq	%ebx, %rdi
	salq	$4, %rdi
	call	xmalloc
	movq	8+xw(%rip), %rcx
	movq	120+xw(%rip), %rdx
	movq	24+xw(%rip), %rsi
	movq	xw(%rip), %rdi
	movq	%rax, 32+xw(%rip)
	call	*XftDrawCreate@GOTPCREL(%rip)
	movq	%rax, 112+xw(%rip)
	# Decoupled XIM: bypass XOpenIM and XCreateIC to save ~400kB heap
	jmp	.L2275
.L2275:
	# Pure Wire X_CreateGlyphCursor + CWCursor via XLoadFont("cursor") + XUnloadFont
	# Completely avoids XCreateFontCursor/XCreateGlyphCursor -> dlopen(libXcursor.so.1) + libXfixes.so.3!
	.section	.rodata.str1.1,"aMS",@progbits,1
.LC_CURSOR_FONT:
	.string	"cursor"
	.previous
	movq	xw(%rip), %rdi
	leaq	.LC_CURSOR_FONT(%rip), %rsi
	call	*XLoadFont@GOTPCREL(%rip)
	movl	%eax, %r12d             # fid
	movq	xw(%rip), %rdi
	xorl	%esi, %esi
	call	*XSync@GOTPCREL(%rip)
	movq	xw(%rip), %rdi
	call	*72(%rdi)               # cid = XAllocID(dpy)
	movl	%eax, %ebx
	# 1. Pure Wire X_CreateGlyphCursor (opcode 94, len 8 = 32 bytes)
	subq	$40, %rsp
	movl	$0x0008005e, (%rsp)
	movl	%ebx, 4(%rsp)           # cid
	movl	%r12d, 8(%rsp)          # source_font = fid
	movl	%r12d, 12(%rsp)         # mask_font = fid
	movl	$0x00990098, 16(%rsp)   # source_char = 152 (XC_xterm), mask_char = 153
	movl	$0xffffffff, 20(%rsp)   # fg.red = 0xffff, fg.green = 0xffff
	movl	$0x0000ffff, 24(%rsp)   # fg.blue = 0xffff, bg.red = 0
	movl	$0x00000000, 28(%rsp)   # bg.green = 0, bg.blue = 0
	movq	%rsp, %rdi
	movl	$32, %esi
	call	wire_send_buf
	# 2. Pure Wire X_ChangeWindowAttributes (opcode 2, len 4 = 16 bytes, CWCursor = 0x4000)
	movl	$0x00040002, (%rsp)
	movl	16+xw(%rip), %eax
	movl	%eax, 4(%rsp)           # window
	movl	$16384, 8(%rsp)         # CWCursor (0x4000)
	movl	%ebx, 12(%rsp)          # cid
	movq	%rsp, %rdi
	movl	$16, %esi
	call	wire_send_buf
	addq	$40, %rsp
	movq	xw(%rip), %rdi
	movl	%r12d, %esi
	call	*XUnloadFont@GOTPCREL(%rip)
	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC131(%rip), %rsi
	call	*XInternAtom@GOTPCREL(%rip)
	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC132(%rip), %rsi
	movq	%rax, 40+xw(%rip)
	call	*XInternAtom@GOTPCREL(%rip)
	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC133(%rip), %rsi
	movq	%rax, 48+xw(%rip)
	call	*XInternAtom@GOTPCREL(%rip)
	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC134(%rip), %rsi
	movq	%rax, 56+xw(%rip)
	call	*XInternAtom@GOTPCREL(%rip)
	movq	%rax, 64+xw(%rip)
	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC_WM_PROTOCOLS(%rip), %rsi
	call	*XInternAtom@GOTPCREL(%rip)
	movl	%eax, %edi
	movl	$4, %esi                # XA_ATOM (4)
	movl	48+xw(%rip), %edx       # WM_DELETE_WINDOW
	call	wire_change_property_u32
	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC135(%rip), %rsi
	call	*XInternAtom@GOTPCREL(%rip)
	movq	%rax, 72+xw(%rip)
	movl	%eax, %edi
	movl	$6, %esi                # XA_CARDINAL (6)
	movl	60(%rsp), %edx          # pid
	call	wire_change_property_u32
	xorl	%edi, %edi
	movl	$131072, 24+win(%rip)
	call	xsettitle
	call	xhints
	movq	16+xw(%rip), %rdi
	call	wire_map_window
	movq	xw(%rip), %rdi
	xorl	%esi, %esi
	call	*XSync@GOTPCREL(%rip)
	leaq	24+xsel(%rip), %rsi
	movl	$1, %edi
	call	*clock_gettime@GOTPCREL(%rip)
	leaq	40+xsel(%rip), %rsi
	movl	$1, %edi
	call	*clock_gettime@GOTPCREL(%rip)
	movq	xw(%rip), %rdi
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	leaq	.LC136(%rip), %rsi
	movq	%rcx, 8+xsel(%rip)
	movq	%rcx, 16+xsel(%rip)
	call	*XInternAtom@GOTPCREL(%rip)
	testq	%rax, %rax
	jne	.L2278
	movl	$31, %eax
.L2278:
	movq	%rax, xsel(%rip)

	# Cache TARGETS and CLIPBOARD atoms once at startup
	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC11(%rip), %rsi
	call	*XInternAtom@GOTPCREL(%rip)
	movq	%rax, atom_targets(%rip)

	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC12(%rip), %rsi
	call	*XInternAtom@GOTPCREL(%rip)
	movq	%rax, atom_clipboard(%rip)

	movq	xw(%rip), %rdi
	xorl	%edx, %edx
	leaq	.LC113(%rip), %rsi
	call	*XInternAtom@GOTPCREL(%rip)
	movq	%rax, atom_incr(%rip)

	movq	16+xw(%rip), %rcx
	leaq	224(%rsp), %rbx
	leaq	.LC137(%rip), %rdx
	movl	$65, %esi
	movq	%rbx, %rdi
	xorl	%eax, %eax
	call	*snprintf@GOTPCREL(%rip)
	movl	$1, %edx
	movq	%rbx, %rsi
	leaq	.LC138(%rip), %rdi
	call	*setenv@GOTPCREL(%rip)
	xorl	%edx, %edx
	movl	%edx, sel(%rip)
	movl	%edx, 8+sel(%rip)
	movl	$-1, 28+sel(%rip)
	call	run
.L2246:
	xorl	%r8d, %r8d
	movl	%r8d, allowaltscreen(%rip)
.L2247:
	addq	$1, %rdx
	movzbl	(%rcx,%rdx), %eax
	testb	%al, %al
	jne	.L2261
	jmp	.L2250
.L2244:
	testl	%ebp, %ebp
	jle	.L2252
	subl	$1, %ebp
	addq	$8, %rbx
	.p2align 4,,2
	jmp	.L2231
.L2245:
	leaq	1(%rcx,%rdx), %rax
	cmpb	$0, (%rax)
	jne	.L2248
	movq	8(%rbx), %rax
	testq	%rax, %rax
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2248:
	movq	%rax, opt_class(%rip)
	jmp	.L2250
.L2234:
	leaq	1(%rcx,%rdx), %rax
	cmpb	$0, (%rax)
	jne	.L2260
	movq	8(%rbx), %rax
	testq	%rax, %rax
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2260:
	movq	%rax, opt_embed(%rip)
	jmp	.L2250
.L2236:
	movq	argv0(%rip), %rsi
	leaq	.LC125(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L2238:
	leaq	1(%rcx,%rdx), %rax
	cmpb	$0, (%rax)
	jne	.L2256
	movq	8(%rbx), %rax
	testq	%rax, %rax
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2256:
	movq	%rax, opt_io(%rip)
	jmp	.L2250
.L2239:
	leaq	1(%rcx,%rdx), %rax
	cmpb	$0, (%rax)
	jne	.L2258
	movq	8(%rbx), %rax
	testq	%rax, %rax
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2258:
	movq	%rax, opt_name(%rip)
	jmp	.L2250
.L2240:
	leaq	1(%rcx,%rdx), %rax
	cmpb	$0, (%rax)
	jne	.L2257
	movq	8(%rbx), %rax
	testq	%rax, %rax
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2257:
	movq	%rax, opt_line(%rip)
	jmp	.L2250
.L2241:
	movl	$1, 244+xw(%rip)
	jmp	.L2247
.L2242:
	leaq	1(%rcx,%rdx), %rdi
	cmpb	$0, (%rdi)
	jne	.L2255
	movq	8(%rbx), %rdi
	testq	%rdi, %rdi
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2255:
	leaq	252+xw(%rip), %rdx
	leaq	rows(%rip), %r8
	leaq	cols(%rip), %rcx
	leaq	-4(%rdx), %rsi
	call	*XParseGeometry@GOTPCREL(%rip)
	movl	%eax, 256+xw(%rip)
	jmp	.L2250
.L2243:
	leaq	1(%rcx,%rdx), %rax
	cmpb	$0, (%rax)
	jne	.L2253
	movq	8(%rbx), %rax
	testq	%rax, %rax
	je	.L2233
	subl	$1, %ebp
	addq	$8, %rbx
.L2253:
	movq	%rax, opt_font(%rip)
	jmp	.L2250
.L2327:
	cmpb	$0, 2(%rax)
	jne	.L2232
	addq	$8, %rbx
	subl	$1, %ebp
	jmp	.L2231
.L2332:
	movslq	%esi, %rdx
	salq	$7, %rdx
	addq	232(%rdi), %rdx
	movl	28(%rdx), %edx
	pextrd	$1, %xmm0, %eax
	subl	%eax, %edx
	movl	252+xw(%rip), %eax
	addl	%edx, %eax
	subl	$2, %eax
	movl	%eax, 252+xw(%rip)
	jmp	.L2272
.L2334:
	movq	xw(%rip), %rdi
	movslq	240+xw(%rip), %rax
	shlq	$7, %rax
	addq	232(%rdi), %rax
	movl	56(%rax), %eax          # screen->root_depth (XDefaultDepth)
	xorl	%edi, %edi
	leaq	128+xw(%rip), %rcx
	movq	%rcx, 40(%rsp)
	movl	%edi, (%rsp)
	movl	12+win(%rip), %r9d
	movq	xw(%rip), %rdi
	movl	8+win(%rip), %r8d
	movl	252+xw(%rip), %ecx
	movl	248+xw(%rip), %edx
	movq	%rbp, %rsi
	movq	$10266, 32(%rsp)
	movq	%r13, 24(%rsp)
	movl	$1, 16(%rsp)
	movl	%eax, 8(%rsp)
	call	*XCreateWindow@GOTPCREL(%rip)
	cmpq	%r12, %rbp
	movq	xw(%rip), %rdi
	movq	%rax, %rsi
	movq	%rax, 16+xw(%rip)
	je	.L2274
	# Pure Wire XReparentWindow (Opcode 7, 16 bytes)
	subq	$24, %rsp
	movl	$0x00040007, (%rsp)     # opcode = 7 (X_ReparentWindow), len = 4 (16 bytes)
	movl	%eax, 4(%rsp)           # window
	movl	%r12d, 8(%rsp)          # parent
	movzwl	248+xw(%rip), %eax
	movzwl	252+xw(%rip), %edx
	shll	$16, %edx
	orl	%edx, %eax
	movl	%eax, 12(%rsp)          # (y << 16) | x
	movq	%rsp, %rdi
	movl	$16, %esi
	call	wire_send_buf
	addq	$24, %rsp
	jmp	.L2274
.L2333:
	movl	240+xw(%rip), %esi
	movq	120+xw(%rip), %r13
	jmp	.L2273
.L2331:
	leaq	.LC124(%rip), %rdi
	jmp	.L2270
.L2328:
	cmpq	$0, opt_line(%rip)
	leaq	.LC123(%rip), %rax
	je	.L2336
.L2267:
	movq	%rax, opt_title(%rip)
	jmp	.L2266
.L2336:
	movq	opt_cmd(%rip), %rdx
	testq	%rdx, %rdx
	je	.L2267
	movq	(%rdx), %rax
	jmp	.L2267
.L2329:
	leaq	.LC126(%rip), %rdi
	xorl	%eax, %eax
	call	die
.L2330:
	leaq	.LC127(%rip), %rdi
	call	die
	.size	main, .-main
	.section	.rodata.CSWTCH.553,"a"
	.align 16
	.type	CSWTCH.553, @object
	.size	CSWTCH.553, 20
CSWTCH.553:
	.long	256
	.long	512
	.long	1024
	.long	2048
	.long	4096
	.section	.bss.oy.0,"aw",@nobits
	.align 4
	.type	oy.0, @object
	.size	oy.0, 4
oy.0:
	.zero	4
	.section	.bss.ox.1,"aw",@nobits
	.align 4
	.type	ox.1, @object
	.size	ox.1, 4
ox.1:
	.zero	4
	.section	.bss.loaded.2,"aw",@nobits
	.align 4
	.type	loaded.2, @object
	.size	loaded.2, 4
loaded.2:
	.zero	4
	.section	.rodata.str1.1,"aMS",@progbits,1
.LC139:
	.string	"\342\206\221"
.LC140:
	.string	"\342\206\223"
.LC141:
	.string	"\342\206\222"
.LC142:
	.string	"\342\206\220"
.LC143:
	.string	"\342\226\210"
.LC144:
	.string	"\342\226\232"
.LC145:
	.string	"\342\230\203"
.LC146:
	.string	" "
.LC147:
	.string	"\342\227\206"
.LC148:
	.string	"\342\226\222"
.LC149:
	.string	"\342\220\211"
.LC150:
	.string	"\342\220\214"
.LC151:
	.string	"\342\220\215"
.LC152:
	.string	"\342\220\212"
.LC153:
	.string	"\302\260"
.LC154:
	.string	"\302\261"
.LC155:
	.string	"\342\220\244"
.LC156:
	.string	"\342\220\213"
.LC157:
	.string	"\342\224\230"
.LC158:
	.string	"\342\224\220"
.LC159:
	.string	"\342\224\214"
.LC160:
	.string	"\342\224\224"
.LC161:
	.string	"\342\224\274"
.LC162:
	.string	"\342\216\272"
.LC163:
	.string	"\342\216\273"
.LC164:
	.string	"\342\224\200"
.LC165:
	.string	"\342\216\274"
.LC166:
	.string	"\342\216\275"
.LC167:
	.string	"\342\224\234"
.LC168:
	.string	"\342\224\244"
.LC169:
	.string	"\342\224\264"
.LC170:
	.string	"\342\224\254"
.LC171:
	.string	"\342\224\202"
.LC172:
	.string	"\342\211\244"
.LC173:
	.string	"\342\211\245"
.LC174:
	.string	"\317\200"
.LC175:
	.string	"\342\211\240"
.LC176:
	.string	"\302\243"
.LC177:
	.string	"\302\267"
	.section	.data.rel.ro.local.vt100_0.3,"aw"
	.align 32
	.type	vt100_0.3, @object
	.size	vt100_0.3, 496
vt100_0.3:
	.quad	.LC139
	.quad	.LC140
	.quad	.LC141
	.quad	.LC142
	.quad	.LC143
	.quad	.LC144
	.quad	.LC145
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	0
	.quad	.LC146
	.quad	.LC147
	.quad	.LC148
	.quad	.LC149
	.quad	.LC150
	.quad	.LC151
	.quad	.LC152
	.quad	.LC153
	.quad	.LC154
	.quad	.LC155
	.quad	.LC156
	.quad	.LC157
	.quad	.LC158
	.quad	.LC159
	.quad	.LC160
	.quad	.LC161
	.quad	.LC162
	.quad	.LC163
	.quad	.LC164
	.quad	.LC165
	.quad	.LC166
	.quad	.LC167
	.quad	.LC168
	.quad	.LC169
	.quad	.LC170
	.quad	.LC171
	.quad	.LC172
	.quad	.LC173
	.quad	.LC174
	.quad	.LC175
	.quad	.LC176
	.quad	.LC177
	.section	.rodata.vcs.4,"a"
	.align 8
	.type	vcs.4, @object
	.size	vcs.4, 8
vcs.4:
	.long	0
	.long	3
	.section	.data.cs.5,"aw"
	.type	cs.5, @object
	.size	cs.5, 3
cs.5:
	.string	"0B"
	.section	.bss.c.6,"aw",@nobits
	.align 32
	.type	c.6, @object
	.size	c.6, 56
c.6:
	.zero	56
	.section	.rodata.base64_digits.7,"a"
	.align 32
	.type	base64_digits.7, @object
	.size	base64_digits.7, 256
base64_digits.7:
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	">"
	.string	""
	.string	""
	.string	"?456789:;<="
	.string	""
	.string	""
	.string	"\377"
	.string	""
	.string	""
	.string	""
	.string	"\001\002\003\004\005\006\007\b\t\n\013\f\r\016\017\020\021\022\023\024\025\026\027\030\031"
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	"\032\033\034\035\036\037 !\"#$%&'()*+,-./0123"
	.zero	132
	.section	.bss.buf.8,"aw",@nobits
	.align 32
	.type	buf.8, @object
	.size	buf.8, 16384
buf.8:
	.zero	16384
	.section	.bss.buflen.9,"aw",@nobits
	.align 4
	.type	buflen.9, @object
	.size	buflen.9, 4
buflen.9:
	.zero	4
	.section	.bss.fontpattern_base,"aw",@nobits
	.align 8
	.type	fontpattern_base, @object
	.size	fontpattern_base, 8
fontpattern_base:
	.zero	8
	.section	.bss.buttons,"aw",@nobits
	.align 4
	.type	buttons, @object
	.size	buttons, 4
buttons:
	.zero	4
	.section	.bss.opt_title,"aw",@nobits
	.align 8
	.type	opt_title, @object
	.size	opt_title, 8
opt_title:
	.zero	8
	.section	.bss.opt_name,"aw",@nobits
	.align 8
	.type	opt_name, @object
	.size	opt_name, 8
opt_name:
	.zero	8
	.section	.bss.opt_line,"aw",@nobits
	.align 8
	.type	opt_line, @object
	.size	opt_line, 8
opt_line:
	.zero	8
	.section	.bss.opt_io,"aw",@nobits
	.align 8
	.type	opt_io, @object
	.size	opt_io, 8
opt_io:
	.zero	8
	.section	.bss.opt_font,"aw",@nobits
	.align 8
	.type	opt_font, @object
	.size	opt_font, 8
opt_font:
	.zero	8
	.section	.bss.opt_embed,"aw",@nobits
	.align 8
	.type	opt_embed, @object
	.size	opt_embed, 8
opt_embed:
	.zero	8
	.section	.bss.opt_cmd,"aw",@nobits
	.align 8
	.type	opt_cmd, @object
	.size	opt_cmd, 8
opt_cmd:
	.zero	8
	.section	.bss.opt_class,"aw",@nobits
	.align 8
	.type	opt_class, @object
	.size	opt_class, 8
opt_class:
	.zero	8
	.section	.bss.defaultfontsize,"aw",@nobits
	.align 8
	.type	defaultfontsize, @object
	.size	defaultfontsize, 8
defaultfontsize:
	.zero	8
	.section	.bss.usedfontsize,"aw",@nobits
	.align 8
	.type	usedfontsize, @object
	.size	usedfontsize, 8
usedfontsize:
	.zero	8
	.section	.bss.usedfont,"aw",@nobits
	.align 8
	.type	usedfont, @object
	.size	usedfont, 8
usedfont:
	.zero	8
	.section	.bss.frccap,"aw",@nobits
	.align 4
	.type	frccap, @object
	.size	frccap, 4
frccap:
	.zero	4
	.section	.bss.frclen,"aw",@nobits
	.align 4
	.type	frclen, @object
	.size	frclen, 4
frclen:
	.zero	4
	.section	.bss.frc,"aw",@nobits
	.align 8
	.type	frc, @object
	.size	frc, 8
frc:
	.zero	8
	.section	.bss.win,"aw",@nobits
	.align 32
	.type	win, @object
	.size	win, 32
win:
	.zero	32
	.section	.bss.xsel,"aw",@nobits
	.align 32
	.type	xsel, @object
	.size	xsel, 56
xsel:
	.zero	56
	.globl	atom_clipboard
	.globl	atom_targets
	.globl	atom_incr
	.align 8
atom_clipboard:
	.quad	0
atom_targets:
	.quad	0
atom_incr:
	.quad	0
	.globl	term_pool
term_pool:
	.quad	0
	.align 16
tc_fg_color:
	.zero	16
tc_bg_color:
	.zero	16
tc_fg_key:
	.long	0
tc_bg_key:
	.long	0
fast_truecolor:
	.byte	0
row_clip_active:
	.byte	0
force_full_blit:
	.byte	0
cursor_dirty:
	.byte	0
sync_just_ended:
	.byte	0
g_kitty_active:
	.byte	0
	.align 16
ascii_glyph_cache:
	.zero	1536
	.section	.bss.xw,"aw",@nobits
	.align 32
	.type	xw, @object
	.size	xw, 264
xw:
	.zero	264
	.section	.bss.dc,"aw",@nobits
	.align 32
	.type	dc, @object
	.size	dc, 248
dc:
	.zero	248
	.section	.rodata.handler,"a",@progbits
	.align 32
	.type	handler, @object
	.size	handler, 288
handler:
	.zero	16
	.quad	kpress
	.zero	8
	.quad	bpress
	.quad	brelease
	.quad	bmotion
	.zero	16
	.quad	focus
	.quad	focus
	.zero	8
	.quad	expose
	.zero	16
	.quad	visibility
	.zero	8
	.quad	destroynotify
	.quad	unmap
	.zero	24
	.quad	resize
	.zero	40
	.quad	propnotify
	.zero	8
	.quad	selrequest
	.quad	selnotify
	.zero	8
	.quad	cmessage
	.zero	16
	.section	.data.ascii_printable,"aw"
	.align 32
	.type	ascii_printable, @object
	.size	ascii_printable, 96
ascii_printable:
	.string	" !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
	.section	.rodata.str1.1
.LC178:
	.string	"\033[2J"
.LC179:
	.string	"\033[1;2H"
.LC180:
	.string	"\033[H"
.LC181:
	.string	"\033[1~"
.LC182:
	.string	"\033Ox"
.LC183:
	.string	"\033[A"
.LC184:
	.string	"\033OA"
.LC185:
	.string	"\033Or"
.LC186:
	.string	"\033[B"
.LC187:
	.string	"\033OB"
.LC188:
	.string	"\033Ot"
.LC189:
	.string	"\033[D"
.LC190:
	.string	"\033OD"
.LC191:
	.string	"\033Ov"
.LC192:
	.string	"\033[C"
.LC193:
	.string	"\033OC"
.LC194:
	.string	"\033[5;2~"
.LC195:
	.string	"\033[5~"
.LC196:
	.string	"\033[E"
.LC197:
	.string	"\033[J"
.LC198:
	.string	"\033[1;5F"
.LC199:
	.string	"\033[K"
.LC200:
	.string	"\033[1;2F"
.LC201:
	.string	"\033[4~"
.LC202:
	.string	"\033[6;2~"
.LC203:
	.string	"\033[6~"
.LC204:
	.string	"\033[2;2~"
.LC205:
	.string	"\033[4l"
.LC206:
	.string	"\033[L"
.LC207:
	.string	"\033[2;5~"
.LC208:
	.string	"\033[4h"
.LC209:
	.string	"\033[2~"
.LC210:
	.string	"\033[M"
.LC211:
	.string	"\033[3;5~"
.LC212:
	.string	"\033[2K"
.LC213:
	.string	"\033[3;2~"
.LC214:
	.string	"\033[P"
.LC215:
	.string	"\033[3~"
.LC216:
	.string	"\033Oj"
.LC217:
	.string	"\033Ok"
.LC218:
	.string	"\033OM"
.LC219:
	.string	"\r"
.LC220:
	.string	"\033Om"
.LC221:
	.string	"\033On"
.LC222:
	.string	"\033Oo"
.LC223:
	.string	"\033Op"
.LC224:
	.string	"\033Oq"
.LC225:
	.string	"\033Os"
.LC226:
	.string	"\033Ou"
.LC227:
	.string	"\033Ow"
.LC228:
	.string	"\033Oy"
.LC229:
	.string	"\033[1;2A"
.LC230:
	.string	"\033[1;3A"
.LC231:
	.string	"\033[1;4A"
.LC232:
	.string	"\033[1;5A"
.LC233:
	.string	"\033[1;6A"
.LC234:
	.string	"\033[1;7A"
.LC235:
	.string	"\033[1;8A"
.LC236:
	.string	"\033[1;2B"
.LC237:
	.string	"\033[1;3B"
.LC238:
	.string	"\033[1;4B"
.LC239:
	.string	"\033[1;5B"
.LC240:
	.string	"\033[1;6B"
.LC241:
	.string	"\033[1;7B"
.LC242:
	.string	"\033[1;8B"
.LC243:
	.string	"\033[1;2D"
.LC244:
	.string	"\033[1;3D"
.LC245:
	.string	"\033[1;4D"
.LC246:
	.string	"\033[1;5D"
.LC247:
	.string	"\033[1;6D"
.LC248:
	.string	"\033[1;7D"
.LC249:
	.string	"\033[1;8D"
.LC250:
	.string	"\033[1;2C"
.LC251:
	.string	"\033[1;3C"
.LC252:
	.string	"\033[1;4C"
.LC253:
	.string	"\033[1;5C"
.LC254:
	.string	"\033[1;6C"
.LC255:
	.string	"\033[1;7C"
.LC256:
	.string	"\033[1;8C"
.LC257:
	.string	"\033[Z"
.LC258:
	.string	"\033\r"
.LC259:
	.string	"\177"
.LC260:
	.string	"\033\177"
.LC261:
	.string	"\033[5;5~"
.LC262:
	.string	"\033[6;5~"
.LC263:
	.string	"\033OP"
.LC264:
	.string	"\033[1;2P"
.LC265:
	.string	"\033[1;5P"
.LC266:
	.string	"\033[1;6P"
.LC267:
	.string	"\033[1;3P"
.LC268:
	.string	"\033[1;4P"
.LC269:
	.string	"\033OQ"
.LC270:
	.string	"\033[1;2Q"
.LC271:
	.string	"\033[1;5Q"
.LC272:
	.string	"\033[1;6Q"
.LC273:
	.string	"\033[1;3Q"
.LC274:
	.string	"\033[1;4Q"
.LC275:
	.string	"\033OR"
.LC276:
	.string	"\033[1;2R"
.LC277:
	.string	"\033[1;5R"
.LC278:
	.string	"\033[1;6R"
.LC279:
	.string	"\033[1;3R"
.LC280:
	.string	"\033[1;4R"
.LC281:
	.string	"\033OS"
.LC282:
	.string	"\033[1;2S"
.LC283:
	.string	"\033[1;5S"
.LC284:
	.string	"\033[1;6S"
.LC285:
	.string	"\033[1;3S"
.LC286:
	.string	"\033[15~"
.LC287:
	.string	"\033[15;2~"
.LC288:
	.string	"\033[15;5~"
.LC289:
	.string	"\033[15;6~"
.LC290:
	.string	"\033[15;3~"
.LC291:
	.string	"\033[17~"
.LC292:
	.string	"\033[17;2~"
.LC293:
	.string	"\033[17;5~"
.LC294:
	.string	"\033[17;6~"
.LC295:
	.string	"\033[17;3~"
.LC296:
	.string	"\033[18~"
.LC297:
	.string	"\033[18;2~"
.LC298:
	.string	"\033[18;5~"
.LC299:
	.string	"\033[18;6~"
.LC300:
	.string	"\033[18;3~"
.LC301:
	.string	"\033[19~"
.LC302:
	.string	"\033[19;2~"
.LC303:
	.string	"\033[19;5~"
.LC304:
	.string	"\033[19;6~"
.LC305:
	.string	"\033[19;3~"
.LC306:
	.string	"\033[20~"
.LC307:
	.string	"\033[20;2~"
.LC308:
	.string	"\033[20;5~"
.LC309:
	.string	"\033[20;6~"
.LC310:
	.string	"\033[20;3~"
.LC311:
	.string	"\033[21~"
.LC312:
	.string	"\033[21;2~"
.LC313:
	.string	"\033[21;5~"
.LC314:
	.string	"\033[21;6~"
.LC315:
	.string	"\033[21;3~"
.LC316:
	.string	"\033[23~"
.LC317:
	.string	"\033[23;2~"
.LC318:
	.string	"\033[23;5~"
.LC319:
	.string	"\033[23;6~"
.LC320:
	.string	"\033[23;3~"
.LC321:
	.string	"\033[24~"
.LC322:
	.string	"\033[24;2~"
.LC323:
	.string	"\033[24;5~"
.LC324:
	.string	"\033[24;6~"
.LC325:
	.string	"\033[24;3~"
	.section	.rodata.key,"a",@progbits
	.align 32
	.type	key, @object
	.size	key, 6688
key:
	.quad	65429
	.long	1
	.zero	4
	.quad	.LC178
	.byte	0
	.byte	-1
	.zero	6
	.quad	65429
	.long	1
	.zero	4
	.quad	.LC179
	.byte	0
	.byte	1
	.zero	6
	.quad	65429
	.long	-1
	.zero	4
	.quad	.LC180
	.byte	0
	.byte	-1
	.zero	6
	.quad	65429
	.long	-1
	.zero	4
	.quad	.LC181
	.byte	0
	.byte	1
	.zero	6
	.quad	65431
	.long	-1
	.zero	4
	.quad	.LC182
	.byte	1
	.byte	0
	.zero	6
	.quad	65431
	.long	-1
	.zero	4
	.quad	.LC183
	.byte	0
	.byte	-1
	.zero	6
	.quad	65431
	.long	-1
	.zero	4
	.quad	.LC184
	.byte	0
	.byte	1
	.zero	6
	.quad	65433
	.long	-1
	.zero	4
	.quad	.LC185
	.byte	1
	.byte	0
	.zero	6
	.quad	65433
	.long	-1
	.zero	4
	.quad	.LC186
	.byte	0
	.byte	-1
	.zero	6
	.quad	65433
	.long	-1
	.zero	4
	.quad	.LC187
	.byte	0
	.byte	1
	.zero	6
	.quad	65430
	.long	-1
	.zero	4
	.quad	.LC188
	.byte	1
	.byte	0
	.zero	6
	.quad	65430
	.long	-1
	.zero	4
	.quad	.LC189
	.byte	0
	.byte	-1
	.zero	6
	.quad	65430
	.long	-1
	.zero	4
	.quad	.LC190
	.byte	0
	.byte	1
	.zero	6
	.quad	65432
	.long	-1
	.zero	4
	.quad	.LC191
	.byte	1
	.byte	0
	.zero	6
	.quad	65432
	.long	-1
	.zero	4
	.quad	.LC192
	.byte	0
	.byte	-1
	.zero	6
	.quad	65432
	.long	-1
	.zero	4
	.quad	.LC193
	.byte	0
	.byte	1
	.zero	6
	.quad	65434
	.long	1
	.zero	4
	.quad	.LC194
	.byte	0
	.byte	0
	.zero	6
	.quad	65434
	.long	-1
	.zero	4
	.quad	.LC195
	.byte	0
	.byte	0
	.zero	6
	.quad	65437
	.long	-1
	.zero	4
	.quad	.LC196
	.byte	0
	.byte	0
	.zero	6
	.quad	65436
	.long	4
	.zero	4
	.quad	.LC197
	.byte	-1
	.byte	0
	.zero	6
	.quad	65436
	.long	4
	.zero	4
	.quad	.LC198
	.byte	1
	.byte	0
	.zero	6
	.quad	65436
	.long	1
	.zero	4
	.quad	.LC199
	.byte	-1
	.byte	0
	.zero	6
	.quad	65436
	.long	1
	.zero	4
	.quad	.LC200
	.byte	1
	.byte	0
	.zero	6
	.quad	65436
	.long	-1
	.zero	4
	.quad	.LC201
	.byte	0
	.byte	0
	.zero	6
	.quad	65435
	.long	1
	.zero	4
	.quad	.LC202
	.byte	0
	.byte	0
	.zero	6
	.quad	65435
	.long	-1
	.zero	4
	.quad	.LC203
	.byte	0
	.byte	0
	.zero	6
	.quad	65438
	.long	1
	.zero	4
	.quad	.LC204
	.byte	1
	.byte	0
	.zero	6
	.quad	65438
	.long	1
	.zero	4
	.quad	.LC205
	.byte	-1
	.byte	0
	.zero	6
	.quad	65438
	.long	4
	.zero	4
	.quad	.LC206
	.byte	-1
	.byte	0
	.zero	6
	.quad	65438
	.long	4
	.zero	4
	.quad	.LC207
	.byte	1
	.byte	0
	.zero	6
	.quad	65438
	.long	-1
	.zero	4
	.quad	.LC208
	.byte	-1
	.byte	0
	.zero	6
	.quad	65438
	.long	-1
	.zero	4
	.quad	.LC209
	.byte	1
	.byte	0
	.zero	6
	.quad	65439
	.long	4
	.zero	4
	.quad	.LC210
	.byte	-1
	.byte	0
	.zero	6
	.quad	65439
	.long	4
	.zero	4
	.quad	.LC211
	.byte	1
	.byte	0
	.zero	6
	.quad	65439
	.long	1
	.zero	4
	.quad	.LC212
	.byte	-1
	.byte	0
	.zero	6
	.quad	65439
	.long	1
	.zero	4
	.quad	.LC213
	.byte	1
	.byte	0
	.zero	6
	.quad	65439
	.long	-1
	.zero	4
	.quad	.LC214
	.byte	-1
	.byte	0
	.zero	6
	.quad	65439
	.long	-1
	.zero	4
	.quad	.LC215
	.byte	1
	.byte	0
	.zero	6
	.quad	65450
	.long	-1
	.zero	4
	.quad	.LC216
	.byte	2
	.byte	0
	.zero	6
	.quad	65451
	.long	-1
	.zero	4
	.quad	.LC217
	.byte	2
	.byte	0
	.zero	6
	.quad	65421
	.long	-1
	.zero	4
	.quad	.LC218
	.byte	2
	.byte	0
	.zero	6
	.quad	65421
	.long	-1
	.zero	4
	.quad	.LC219
	.byte	-1
	.byte	0
	.zero	6
	.quad	65453
	.long	-1
	.zero	4
	.quad	.LC220
	.byte	2
	.byte	0
	.zero	6
	.quad	65454
	.long	-1
	.zero	4
	.quad	.LC221
	.byte	2
	.byte	0
	.zero	6
	.quad	65455
	.long	-1
	.zero	4
	.quad	.LC222
	.byte	2
	.byte	0
	.zero	6
	.quad	65456
	.long	-1
	.zero	4
	.quad	.LC223
	.byte	2
	.byte	0
	.zero	6
	.quad	65457
	.long	-1
	.zero	4
	.quad	.LC224
	.byte	2
	.byte	0
	.zero	6
	.quad	65458
	.long	-1
	.zero	4
	.quad	.LC185
	.byte	2
	.byte	0
	.zero	6
	.quad	65459
	.long	-1
	.zero	4
	.quad	.LC225
	.byte	2
	.byte	0
	.zero	6
	.quad	65460
	.long	-1
	.zero	4
	.quad	.LC188
	.byte	2
	.byte	0
	.zero	6
	.quad	65461
	.long	-1
	.zero	4
	.quad	.LC226
	.byte	2
	.byte	0
	.zero	6
	.quad	65462
	.long	-1
	.zero	4
	.quad	.LC191
	.byte	2
	.byte	0
	.zero	6
	.quad	65463
	.long	-1
	.zero	4
	.quad	.LC227
	.byte	2
	.byte	0
	.zero	6
	.quad	65464
	.long	-1
	.zero	4
	.quad	.LC182
	.byte	2
	.byte	0
	.zero	6
	.quad	65465
	.long	-1
	.zero	4
	.quad	.LC228
	.byte	2
	.byte	0
	.zero	6
	.quad	65362
	.long	1
	.zero	4
	.quad	.LC229
	.byte	0
	.byte	0
	.zero	6
	.quad	65362
	.long	8
	.zero	4
	.quad	.LC230
	.byte	0
	.byte	0
	.zero	6
	.quad	65362
	.long	9
	.zero	4
	.quad	.LC231
	.byte	0
	.byte	0
	.zero	6
	.quad	65362
	.long	4
	.zero	4
	.quad	.LC232
	.byte	0
	.byte	0
	.zero	6
	.quad	65362
	.long	5
	.zero	4
	.quad	.LC233
	.byte	0
	.byte	0
	.zero	6
	.quad	65362
	.long	12
	.zero	4
	.quad	.LC234
	.byte	0
	.byte	0
	.zero	6
	.quad	65362
	.long	13
	.zero	4
	.quad	.LC235
	.byte	0
	.byte	0
	.zero	6
	.quad	65362
	.long	-1
	.zero	4
	.quad	.LC183
	.byte	0
	.byte	-1
	.zero	6
	.quad	65362
	.long	-1
	.zero	4
	.quad	.LC184
	.byte	0
	.byte	1
	.zero	6
	.quad	65364
	.long	1
	.zero	4
	.quad	.LC236
	.byte	0
	.byte	0
	.zero	6
	.quad	65364
	.long	8
	.zero	4
	.quad	.LC237
	.byte	0
	.byte	0
	.zero	6
	.quad	65364
	.long	9
	.zero	4
	.quad	.LC238
	.byte	0
	.byte	0
	.zero	6
	.quad	65364
	.long	4
	.zero	4
	.quad	.LC239
	.byte	0
	.byte	0
	.zero	6
	.quad	65364
	.long	5
	.zero	4
	.quad	.LC240
	.byte	0
	.byte	0
	.zero	6
	.quad	65364
	.long	12
	.zero	4
	.quad	.LC241
	.byte	0
	.byte	0
	.zero	6
	.quad	65364
	.long	13
	.zero	4
	.quad	.LC242
	.byte	0
	.byte	0
	.zero	6
	.quad	65364
	.long	-1
	.zero	4
	.quad	.LC186
	.byte	0
	.byte	-1
	.zero	6
	.quad	65364
	.long	-1
	.zero	4
	.quad	.LC187
	.byte	0
	.byte	1
	.zero	6
	.quad	65361
	.long	1
	.zero	4
	.quad	.LC243
	.byte	0
	.byte	0
	.zero	6
	.quad	65361
	.long	8
	.zero	4
	.quad	.LC244
	.byte	0
	.byte	0
	.zero	6
	.quad	65361
	.long	9
	.zero	4
	.quad	.LC245
	.byte	0
	.byte	0
	.zero	6
	.quad	65361
	.long	4
	.zero	4
	.quad	.LC246
	.byte	0
	.byte	0
	.zero	6
	.quad	65361
	.long	5
	.zero	4
	.quad	.LC247
	.byte	0
	.byte	0
	.zero	6
	.quad	65361
	.long	12
	.zero	4
	.quad	.LC248
	.byte	0
	.byte	0
	.zero	6
	.quad	65361
	.long	13
	.zero	4
	.quad	.LC249
	.byte	0
	.byte	0
	.zero	6
	.quad	65361
	.long	-1
	.zero	4
	.quad	.LC189
	.byte	0
	.byte	-1
	.zero	6
	.quad	65361
	.long	-1
	.zero	4
	.quad	.LC190
	.byte	0
	.byte	1
	.zero	6
	.quad	65363
	.long	1
	.zero	4
	.quad	.LC250
	.byte	0
	.byte	0
	.zero	6
	.quad	65363
	.long	8
	.zero	4
	.quad	.LC251
	.byte	0
	.byte	0
	.zero	6
	.quad	65363
	.long	9
	.zero	4
	.quad	.LC252
	.byte	0
	.byte	0
	.zero	6
	.quad	65363
	.long	4
	.zero	4
	.quad	.LC253
	.byte	0
	.byte	0
	.zero	6
	.quad	65363
	.long	5
	.zero	4
	.quad	.LC254
	.byte	0
	.byte	0
	.zero	6
	.quad	65363
	.long	12
	.zero	4
	.quad	.LC255
	.byte	0
	.byte	0
	.zero	6
	.quad	65363
	.long	13
	.zero	4
	.quad	.LC256
	.byte	0
	.byte	0
	.zero	6
	.quad	65363
	.long	-1
	.zero	4
	.quad	.LC192
	.byte	0
	.byte	-1
	.zero	6
	.quad	65363
	.long	-1
	.zero	4
	.quad	.LC193
	.byte	0
	.byte	1
	.zero	6
	.quad	65056
	.long	1
	.zero	4
	.quad	.LC257
	.byte	0
	.byte	0
	.zero	6
	.quad	65293
	.long	8
	.zero	4
	.quad	.LC258
	.byte	0
	.byte	0
	.zero	6
	.quad	65293
	.long	-1
	.zero	4
	.quad	.LC219
	.byte	0
	.byte	0
	.zero	6
	.quad	65379
	.long	1
	.zero	4
	.quad	.LC205
	.byte	-1
	.byte	0
	.zero	6
	.quad	65379
	.long	1
	.zero	4
	.quad	.LC204
	.byte	1
	.byte	0
	.zero	6
	.quad	65379
	.long	4
	.zero	4
	.quad	.LC206
	.byte	-1
	.byte	0
	.zero	6
	.quad	65379
	.long	4
	.zero	4
	.quad	.LC207
	.byte	1
	.byte	0
	.zero	6
	.quad	65379
	.long	-1
	.zero	4
	.quad	.LC208
	.byte	-1
	.byte	0
	.zero	6
	.quad	65379
	.long	-1
	.zero	4
	.quad	.LC209
	.byte	1
	.byte	0
	.zero	6
	.quad	65535
	.long	4
	.zero	4
	.quad	.LC210
	.byte	-1
	.byte	0
	.zero	6
	.quad	65535
	.long	4
	.zero	4
	.quad	.LC211
	.byte	1
	.byte	0
	.zero	6
	.quad	65535
	.long	1
	.zero	4
	.quad	.LC212
	.byte	-1
	.byte	0
	.zero	6
	.quad	65535
	.long	1
	.zero	4
	.quad	.LC213
	.byte	1
	.byte	0
	.zero	6
	.quad	65535
	.long	-1
	.zero	4
	.quad	.LC214
	.byte	-1
	.byte	0
	.zero	6
	.quad	65535
	.long	-1
	.zero	4
	.quad	.LC215
	.byte	1
	.byte	0
	.zero	6
	.quad	65288
	.long	0
	.zero	4
	.quad	.LC259
	.byte	0
	.byte	0
	.zero	6
	.quad	65288
	.long	8
	.zero	4
	.quad	.LC260
	.byte	0
	.byte	0
	.zero	6
	.quad	65360
	.long	1
	.zero	4
	.quad	.LC178
	.byte	0
	.byte	-1
	.zero	6
	.quad	65360
	.long	1
	.zero	4
	.quad	.LC179
	.byte	0
	.byte	1
	.zero	6
	.quad	65360
	.long	-1
	.zero	4
	.quad	.LC180
	.byte	0
	.byte	-1
	.zero	6
	.quad	65360
	.long	-1
	.zero	4
	.quad	.LC181
	.byte	0
	.byte	1
	.zero	6
	.quad	65367
	.long	4
	.zero	4
	.quad	.LC197
	.byte	-1
	.byte	0
	.zero	6
	.quad	65367
	.long	4
	.zero	4
	.quad	.LC198
	.byte	1
	.byte	0
	.zero	6
	.quad	65367
	.long	1
	.zero	4
	.quad	.LC199
	.byte	-1
	.byte	0
	.zero	6
	.quad	65367
	.long	1
	.zero	4
	.quad	.LC200
	.byte	1
	.byte	0
	.zero	6
	.quad	65367
	.long	-1
	.zero	4
	.quad	.LC201
	.byte	0
	.byte	0
	.zero	6
	.quad	65365
	.long	4
	.zero	4
	.quad	.LC261
	.byte	0
	.byte	0
	.zero	6
	.quad	65365
	.long	1
	.zero	4
	.quad	.LC194
	.byte	0
	.byte	0
	.zero	6
	.quad	65365
	.long	-1
	.zero	4
	.quad	.LC195
	.byte	0
	.byte	0
	.zero	6
	.quad	65366
	.long	4
	.zero	4
	.quad	.LC262
	.byte	0
	.byte	0
	.zero	6
	.quad	65366
	.long	1
	.zero	4
	.quad	.LC202
	.byte	0
	.byte	0
	.zero	6
	.quad	65366
	.long	-1
	.zero	4
	.quad	.LC203
	.byte	0
	.byte	0
	.zero	6
	.quad	65470
	.long	0
	.zero	4
	.quad	.LC263
	.byte	0
	.byte	0
	.zero	6
	.quad	65470
	.long	1
	.zero	4
	.quad	.LC264
	.byte	0
	.byte	0
	.zero	6
	.quad	65470
	.long	4
	.zero	4
	.quad	.LC265
	.byte	0
	.byte	0
	.zero	6
	.quad	65470
	.long	64
	.zero	4
	.quad	.LC266
	.byte	0
	.byte	0
	.zero	6
	.quad	65470
	.long	8
	.zero	4
	.quad	.LC267
	.byte	0
	.byte	0
	.zero	6
	.quad	65470
	.long	32
	.zero	4
	.quad	.LC268
	.byte	0
	.byte	0
	.zero	6
	.quad	65471
	.long	0
	.zero	4
	.quad	.LC269
	.byte	0
	.byte	0
	.zero	6
	.quad	65471
	.long	1
	.zero	4
	.quad	.LC270
	.byte	0
	.byte	0
	.zero	6
	.quad	65471
	.long	4
	.zero	4
	.quad	.LC271
	.byte	0
	.byte	0
	.zero	6
	.quad	65471
	.long	64
	.zero	4
	.quad	.LC272
	.byte	0
	.byte	0
	.zero	6
	.quad	65471
	.long	8
	.zero	4
	.quad	.LC273
	.byte	0
	.byte	0
	.zero	6
	.quad	65471
	.long	32
	.zero	4
	.quad	.LC274
	.byte	0
	.byte	0
	.zero	6
	.quad	65472
	.long	0
	.zero	4
	.quad	.LC275
	.byte	0
	.byte	0
	.zero	6
	.quad	65472
	.long	1
	.zero	4
	.quad	.LC276
	.byte	0
	.byte	0
	.zero	6
	.quad	65472
	.long	4
	.zero	4
	.quad	.LC277
	.byte	0
	.byte	0
	.zero	6
	.quad	65472
	.long	64
	.zero	4
	.quad	.LC278
	.byte	0
	.byte	0
	.zero	6
	.quad	65472
	.long	8
	.zero	4
	.quad	.LC279
	.byte	0
	.byte	0
	.zero	6
	.quad	65472
	.long	32
	.zero	4
	.quad	.LC280
	.byte	0
	.byte	0
	.zero	6
	.quad	65473
	.long	0
	.zero	4
	.quad	.LC281
	.byte	0
	.byte	0
	.zero	6
	.quad	65473
	.long	1
	.zero	4
	.quad	.LC282
	.byte	0
	.byte	0
	.zero	6
	.quad	65473
	.long	4
	.zero	4
	.quad	.LC283
	.byte	0
	.byte	0
	.zero	6
	.quad	65473
	.long	64
	.zero	4
	.quad	.LC284
	.byte	0
	.byte	0
	.zero	6
	.quad	65473
	.long	8
	.zero	4
	.quad	.LC285
	.byte	0
	.byte	0
	.zero	6
	.quad	65474
	.long	0
	.zero	4
	.quad	.LC286
	.byte	0
	.byte	0
	.zero	6
	.quad	65474
	.long	1
	.zero	4
	.quad	.LC287
	.byte	0
	.byte	0
	.zero	6
	.quad	65474
	.long	4
	.zero	4
	.quad	.LC288
	.byte	0
	.byte	0
	.zero	6
	.quad	65474
	.long	64
	.zero	4
	.quad	.LC289
	.byte	0
	.byte	0
	.zero	6
	.quad	65474
	.long	8
	.zero	4
	.quad	.LC290
	.byte	0
	.byte	0
	.zero	6
	.quad	65475
	.long	0
	.zero	4
	.quad	.LC291
	.byte	0
	.byte	0
	.zero	6
	.quad	65475
	.long	1
	.zero	4
	.quad	.LC292
	.byte	0
	.byte	0
	.zero	6
	.quad	65475
	.long	4
	.zero	4
	.quad	.LC293
	.byte	0
	.byte	0
	.zero	6
	.quad	65475
	.long	64
	.zero	4
	.quad	.LC294
	.byte	0
	.byte	0
	.zero	6
	.quad	65475
	.long	8
	.zero	4
	.quad	.LC295
	.byte	0
	.byte	0
	.zero	6
	.quad	65476
	.long	0
	.zero	4
	.quad	.LC296
	.byte	0
	.byte	0
	.zero	6
	.quad	65476
	.long	1
	.zero	4
	.quad	.LC297
	.byte	0
	.byte	0
	.zero	6
	.quad	65476
	.long	4
	.zero	4
	.quad	.LC298
	.byte	0
	.byte	0
	.zero	6
	.quad	65476
	.long	64
	.zero	4
	.quad	.LC299
	.byte	0
	.byte	0
	.zero	6
	.quad	65476
	.long	8
	.zero	4
	.quad	.LC300
	.byte	0
	.byte	0
	.zero	6
	.quad	65477
	.long	0
	.zero	4
	.quad	.LC301
	.byte	0
	.byte	0
	.zero	6
	.quad	65477
	.long	1
	.zero	4
	.quad	.LC302
	.byte	0
	.byte	0
	.zero	6
	.quad	65477
	.long	4
	.zero	4
	.quad	.LC303
	.byte	0
	.byte	0
	.zero	6
	.quad	65477
	.long	64
	.zero	4
	.quad	.LC304
	.byte	0
	.byte	0
	.zero	6
	.quad	65477
	.long	8
	.zero	4
	.quad	.LC305
	.byte	0
	.byte	0
	.zero	6
	.quad	65478
	.long	0
	.zero	4
	.quad	.LC306
	.byte	0
	.byte	0
	.zero	6
	.quad	65478
	.long	1
	.zero	4
	.quad	.LC307
	.byte	0
	.byte	0
	.zero	6
	.quad	65478
	.long	4
	.zero	4
	.quad	.LC308
	.byte	0
	.byte	0
	.zero	6
	.quad	65478
	.long	64
	.zero	4
	.quad	.LC309
	.byte	0
	.byte	0
	.zero	6
	.quad	65478
	.long	8
	.zero	4
	.quad	.LC310
	.byte	0
	.byte	0
	.zero	6
	.quad	65479
	.long	0
	.zero	4
	.quad	.LC311
	.byte	0
	.byte	0
	.zero	6
	.quad	65479
	.long	1
	.zero	4
	.quad	.LC312
	.byte	0
	.byte	0
	.zero	6
	.quad	65479
	.long	4
	.zero	4
	.quad	.LC313
	.byte	0
	.byte	0
	.zero	6
	.quad	65479
	.long	64
	.zero	4
	.quad	.LC314
	.byte	0
	.byte	0
	.zero	6
	.quad	65479
	.long	8
	.zero	4
	.quad	.LC315
	.byte	0
	.byte	0
	.zero	6
	.quad	65480
	.long	0
	.zero	4
	.quad	.LC316
	.byte	0
	.byte	0
	.zero	6
	.quad	65480
	.long	1
	.zero	4
	.quad	.LC317
	.byte	0
	.byte	0
	.zero	6
	.quad	65480
	.long	4
	.zero	4
	.quad	.LC318
	.byte	0
	.byte	0
	.zero	6
	.quad	65480
	.long	64
	.zero	4
	.quad	.LC319
	.byte	0
	.byte	0
	.zero	6
	.quad	65480
	.long	8
	.zero	4
	.quad	.LC320
	.byte	0
	.byte	0
	.zero	6
	.quad	65481
	.long	0
	.zero	4
	.quad	.LC321
	.byte	0
	.byte	0
	.zero	6
	.quad	65481
	.long	1
	.zero	4
	.quad	.LC322
	.byte	0
	.byte	0
	.zero	6
	.quad	65481
	.long	4
	.zero	4
	.quad	.LC323
	.byte	0
	.byte	0
	.zero	6
	.quad	65481
	.long	64
	.zero	4
	.quad	.LC324
	.byte	0
	.byte	0
	.zero	6
	.quad	65481
	.long	8
	.zero	4
	.quad	.LC325
	.byte	0
	.byte	0
	.zero	6
	.quad	65482
	.long	0
	.zero	4
	.quad	.LC264
	.byte	0
	.byte	0
	.zero	6
	.quad	65483
	.long	0
	.zero	4
	.quad	.LC270
	.byte	0
	.byte	0
	.zero	6
	.quad	65484
	.long	0
	.zero	4
	.quad	.LC276
	.byte	0
	.byte	0
	.zero	6
	.quad	65485
	.long	0
	.zero	4
	.quad	.LC282
	.byte	0
	.byte	0
	.zero	6
	.quad	65486
	.long	0
	.zero	4
	.quad	.LC287
	.byte	0
	.byte	0
	.zero	6
	.quad	65487
	.long	0
	.zero	4
	.quad	.LC292
	.byte	0
	.byte	0
	.zero	6
	.quad	65488
	.long	0
	.zero	4
	.quad	.LC297
	.byte	0
	.byte	0
	.zero	6
	.quad	65489
	.long	0
	.zero	4
	.quad	.LC302
	.byte	0
	.byte	0
	.zero	6
	.quad	65490
	.long	0
	.zero	4
	.quad	.LC307
	.byte	0
	.byte	0
	.zero	6
	.quad	65491
	.long	0
	.zero	4
	.quad	.LC312
	.byte	0
	.byte	0
	.zero	6
	.quad	65492
	.long	0
	.zero	4
	.quad	.LC317
	.byte	0
	.byte	0
	.zero	6
	.quad	65493
	.long	0
	.zero	4
	.quad	.LC322
	.byte	0
	.byte	0
	.zero	6
	.quad	65494
	.long	0
	.zero	4
	.quad	.LC265
	.byte	0
	.byte	0
	.zero	6
	.quad	65495
	.long	0
	.zero	4
	.quad	.LC271
	.byte	0
	.byte	0
	.zero	6
	.quad	65496
	.long	0
	.zero	4
	.quad	.LC277
	.byte	0
	.byte	0
	.zero	6
	.quad	65497
	.long	0
	.zero	4
	.quad	.LC283
	.byte	0
	.byte	0
	.zero	6
	.quad	65498
	.long	0
	.zero	4
	.quad	.LC288
	.byte	0
	.byte	0
	.zero	6
	.quad	65499
	.long	0
	.zero	4
	.quad	.LC293
	.byte	0
	.byte	0
	.zero	6
	.quad	65500
	.long	0
	.zero	4
	.quad	.LC298
	.byte	0
	.byte	0
	.zero	6
	.quad	65501
	.long	0
	.zero	4
	.quad	.LC303
	.byte	0
	.byte	0
	.zero	6
	.quad	65502
	.long	0
	.zero	4
	.quad	.LC308
	.byte	0
	.byte	0
	.zero	6
	.quad	65503
	.long	0
	.zero	4
	.quad	.LC313
	.byte	0
	.byte	0
	.zero	6
	.quad	65504
	.long	0
	.zero	4
	.quad	.LC318
	.byte	0
	.byte	0
	.zero	6
	.section	.rodata.shortcuts,"a",@progbits
	.align 32
	.type	shortcuts, @object
	.size	shortcuts, 640
shortcuts:
	.long	-1
	.zero	4
	.quad	65387
	.quad	sendbreak
	.long	0
	.zero	4
	.long	4
	.zero	4
	.quad	65377
	.quad	toggleprinter
	.long	0
	.zero	4
	.long	1
	.zero	4
	.quad	65377
	.quad	printscreen
	.long	0
	.zero	4
	.long	-1
	.zero	4
	.quad	65377
	.quad	printsel
	.long	0
	.zero	4
	.long	5
	.zero	4
	.quad	65365
	.quad	zoom
	.long	1065353216
	.zero	4
	.long	5
	.zero	4
	.quad	65366
	.quad	zoom
	.long	-1082130432
	.zero	4
	.long	5
	.zero	4
	.quad	65360
	.quad	zoomreset
	.long	0
	.zero	4
	.long	5
	.zero	4
	.quad	67
	.quad	clipcopy
	.long	0
	.zero	4
	# Ctrl v (XK_v = 118) -> clippaste
	.long	4
	.zero	4
	.quad	118
	.quad	clippaste
	.long	0
	.zero	4
	.long	5
	.zero	4
	.quad	89
	.quad	selpaste
	.long	0
	.zero	4
	.long	1
	.zero	4
	.quad	65379
	.quad	selpaste
	.long	0
	.zero	4
	.long	5
	.zero	4
	.quad	65407
	.quad	numlock
	.long	0
	.zero	4
	# Ctrl 0 (XK_0 = 48) -> zoomreset
	.long	4
	.zero	4
	.quad	48
	.quad	zoomreset
	.long	0
	.zero	4
	# Ctrl Keypad 0 (XK_KP_0 = 65456) -> zoomreset
	.long	4
	.zero	4
	.quad	65456
	.quad	zoomreset
	.long	0
	.zero	4
	# Ctrl i (XK_i = 105) -> zoom +1 (Zoom In)
	.long	4
	.zero	4
	.quad	105
	.quad	zoom
	.long	1065353216
	.zero	4
	# Ctrl Shift i (XK_i = 105) -> zoom +1 (Zoom In)
	.long	5
	.zero	4
	.quad	105
	.quad	zoom
	.long	1065353216
	.zero	4
	# Ctrl Shift I (XK_I = 73) -> zoom +1 (Zoom In)
	.long	5
	.zero	4
	.quad	73
	.quad	zoom
	.long	1065353216
	.zero	4
	# Ctrl o (XK_o = 111) -> zoom -1 (Zoom Out)
	.long	4
	.zero	4
	.quad	111
	.quad	zoom
	.long	-1082130432
	.zero	4
	# Ctrl Shift o (XK_o = 111) -> zoom -1 (Zoom Out)
	.long	5
	.zero	4
	.quad	111
	.quad	zoom
	.long	-1082130432
	.zero	4
	# Ctrl Shift O (XK_O = 79) -> zoom -1 (Zoom Out)
	.long	5
	.zero	4
	.quad	79
	.quad	zoom
	.long	-1082130432
	.zero	4
	.section	.rodata.str1.1
.LC326:
	.string	"\031"
.LC327:
	.string	"\005"
	.section	.rodata.mshortcuts,"a",@progbits
	.align 32
	.type	mshortcuts, @object
	.size	mshortcuts, 160
mshortcuts:
	.long	-1
	.long	2
	.quad	selpaste
	.long	0
	.zero	4
	.long	1
	.zero	4
	.long	1
	.long	4
	.quad	ttysend
	.quad	.LC194
	.zero	8
	.long	-1
	.long	4
	.quad	ttysend
	.quad	.LC326
	.zero	8
	.long	1
	.long	5
	.quad	ttysend
	.quad	.LC202
	.zero	8
	.long	-1
	.long	5
	.quad	ttysend
	.quad	.LC327
	.zero	8
	.section	.data.rows,"aw"
	.align 4
	.type	rows, @object
	.size	rows, 4
rows:
	.long	24
	.section	.data.cols,"aw"
	.align 4
	.type	cols, @object
	.size	cols, 4
cols:
	.long	80
	.globl	defaultcs
	.section	.data.defaultcs,"aw"
	.align 4
	.type	defaultcs, @object
	.size	defaultcs, 4
defaultcs:
	.long	256
	.globl	defaultbg
	.section	.data.defaultbg,"aw"
	.align 4
	.type	defaultbg, @object
	.size	defaultbg, 4
defaultbg:
	.long	259
	.globl	defaultfg
	.section	.data.defaultfg,"aw"
	.align 4
	.type	defaultfg, @object
	.size	defaultfg, 4
defaultfg:
	.long	258
	.section	.rodata.str1.1
.LC328:
	.string	"red3"
.LC329:
	.string	"green3"
.LC330:
	.string	"yellow3"
.LC331:
	.string	"blue2"
.LC332:
	.string	"magenta3"
.LC333:
	.string	"cyan3"
.LC334:
	.string	"gray50"
.LC335:
	.string	"red"
.LC336:
	.string	"green"
.LC337:
	.string	"yellow"
.LC338:
	.string	"#5c5cff"
.LC339:
	.string	"magenta"
.LC340:
	.string	"cyan"
.LC341:
	.string	"white"
.LC342:
	.string	"#cccccc"
.LC343:
	.string	"#555555"
	.section	.rodata.colorname,"a",@progbits
	.align 32
	.type	colorname, @object
	.size	colorname, 2080
colorname:
	.quad	.LC130
	.quad	.LC328
	.quad	.LC329
	.quad	.LC330
	.quad	.LC331
	.quad	.LC332
	.quad	.LC333
	.quad	.LC129
	.quad	.LC334
	.quad	.LC335
	.quad	.LC336
	.quad	.LC337
	.quad	.LC338
	.quad	.LC339
	.quad	.LC340
	.quad	.LC341
	.zero	1912
	.quad	0
	.quad	.LC342
	.quad	.LC343
	.quad	.LC129
	.quad	.LC130
	.globl	tabspaces
	.section	.data.tabspaces,"aw"
	.align 4
	.type	tabspaces, @object
	.size	tabspaces, 4
tabspaces:
	.long	8
	.globl	termname
	.section	.rodata.str1.1
.LC344:
	.string	"st-256color"
	.section	.data.rel.local.termname,"aw"
	.align 8
	.type	termname, @object
	.size	termname, 8
termname:
	.quad	.LC344
	.globl	allowwindowops
	.section	.bss.allowwindowops,"aw",@nobits
	.align 4
	.type	allowwindowops, @object
	.size	allowwindowops, 4
allowwindowops:
	.zero	4
	.globl	allowaltscreen
	.section	.data.allowaltscreen,"aw"
	.align 4
	.type	allowaltscreen, @object
	.size	allowaltscreen, 4
allowaltscreen:
	.long	0
	.globl	worddelimiters
	.section	.rodata.str4.4,"aMS",@progbits,4
	.align 4
.LC345:
	.string	" "
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.section	.data.rel.local.worddelimiters,"aw"
	.align 8
	.type	worddelimiters, @object
	.size	worddelimiters, 8
worddelimiters:
	.quad	.LC345
	.globl	vtiden
	.section	.rodata.str1.1
.LC346:
	.string	"\033[?6c"
	.section	.data.rel.local.vtiden,"aw"
	.align 8
	.type	vtiden, @object
	.size	vtiden, 8
vtiden:
	.quad	.LC346
	.globl	stty_args
	.section	.rodata.str1.8,"aMS",@progbits,1
	.align 8
.LC347:
	.string	"stty raw pass8 nl -echo -iexten -cstopb 38400"
	.section	.data.rel.local.stty_args,"aw"
	.align 8
	.type	stty_args, @object
	.size	stty_args, 8
stty_args:
	.quad	.LC347
	.globl	scroll
	.section	.bss.scroll,"aw",@nobits
	.align 8
	.type	scroll, @object
	.size	scroll, 8
scroll:
	.zero	8
	.globl	utmp
	.section	.bss.utmp,"aw",@nobits
	.align 8
	.type	utmp, @object
	.size	utmp, 8
utmp:
	.zero	8
	.globl	argv0
	.section	.bss.argv0,"aw",@nobits
	.align 8
	.type	argv0, @object
	.size	argv0, 8
argv0:
	.zero	8
	.section	.rodata.utfmax,"a"
	.align 16
	.type	utfmax, @object
	.size	utfmax, 20
utfmax:
	.long	1114111
	.long	127
	.long	2047
	.long	65535
	.long	1114111
	.section	.rodata.utfmin,"a"
	.align 16
	.type	utfmin, @object
	.size	utfmin, 20
utfmin:
	.long	0
	.long	0
	.long	128
	.long	2048
	.long	65536
	.section	.rodata.utfmask,"a"
	.align 16
	.type	utfmask, @object
	.size	utfmask, 5
utfmask:
	.ascii	"\300\200\340\360\370"
	.section	.rodata.utfbyte,"a"
	.align 16
	.type	utfbyte, @object
	.size	utfbyte, 5
utfbyte:
	.string	"\200"
	.ascii	"\300\340\360"
	.section	.bss.pid,"aw",@nobits
	.align 4
	.type	pid, @object
	.size	pid, 4
pid:
	.zero	4
	.section	.bss.cmdfd,"aw",@nobits
	.align 4
	.type	cmdfd, @object
	.size	cmdfd, 4
cmdfd:
	.zero	4
	.section	.data.iofd,"aw"
	.align 4
	.type	iofd, @object
	.size	iofd, 4
iofd:
	.long	1
	.section	.bss.strescseq,"aw",@nobits
	.align 32
	.type	strescseq, @object
	.size	strescseq, 168
strescseq:
	.zero	168
	.section	.bss.csiescseq,"aw",@nobits
	.align 32
	.type	csiescseq, @object
	.size	csiescseq, 600
csiescseq:
	.zero	600
	.section	.bss.sel,"aw",@nobits
	.align 32
	.type	sel, @object
	.size	sel, 48
sel:
	.zero	48
	.section	.bss.term,"aw",@nobits
	.align 32
	.type	term, @object
	.size	term, 112
term:
	.zero	112
	.section	.rodata.cst4,"aM",@progbits,4
	.align 4
.LC9:
	.long	1065353216
	.align 4
.LC10:
	.long	1077936128
	.section	.rodata.cst8,"aM",@progbits,8
	.align 8
.LC44:
	.long	0
	.long	-1074790400
	.align 8
.LC45:
	.long	0
	.long	1076363264
	.align 8
.LC47:
	.long	0
	.long	1072693248
	.align 8
.LC69:
	.long	1
	.long	1
	.section	.rodata.cst16,"aM",@progbits,16
	.align 16
.LC81:
	.long	65535
	.long	0
	.long	0
	.long	0
	.align 16
.LC82:
	.long	1
	.long	0
	.long	0
	.long	0
	.section	.rodata.cst8
	.align 8
.LC87:
	.long	0
	.long	1073741824
	.align 8
.LC88:
	.long	0
	.long	1082720256
	.align 8
.LC90:
	.long	0
	.long	1083129856
	.align 8
.LC91:
	.long	0
	.long	1093567616
	.align 8
.LC92:
	.long	0
	.long	1077968896
	.align 8
.LC93:
	.long	0
	.long	-1064763392
	.align 8
.LC121:
	.long	0
	.long	1082310656
	.align 8
.LC122:
	.long	0
	.long	1081262080
	.align 8
.LC128:
	.long	4
	.long	4
	.section	.note.GNU-stack,"",@progbits




# ==============================================================================
# BOXDRAW: Pixel-Perfect Line and Box-Drawing Engine for fiftasm
# Intercepts Unicode 0x2500 - 0x257F and draws continuous lines
# ==============================================================================
	.section	.rodata.boxdraw,"a",@progbits
	.align 16
boxdraw_table:
	.byte	0x0c, 0x8c, 0x03, 0x83, 0x0c, 0x8c, 0x03, 0x83, 0x0c, 0x8c, 0x03, 0x83, 0x0a, 0x8a, 0x8a, 0x8a
	.byte	0x06, 0x86, 0x86, 0x86, 0x09, 0x89, 0x89, 0x89, 0x05, 0x85, 0x85, 0x85, 0x0b, 0x8b, 0x8b, 0x8b
	.byte	0x8b, 0x8b, 0x8b, 0x8b, 0x07, 0x87, 0x87, 0x87, 0x87, 0x87, 0x87, 0x87, 0x0e, 0x8e, 0x8e, 0x8e
	.byte	0x8e, 0x8e, 0x8e, 0x8e, 0x0d, 0x8d, 0x8d, 0x8d, 0x8d, 0x8d, 0x8d, 0x8d, 0x0f, 0x8f, 0x8f, 0x8f
	.byte	0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8f, 0x8c, 0x8c, 0x83, 0x83
	.byte	0x8c, 0x83, 0x8a, 0x8a, 0x8a, 0x86, 0x86, 0x86, 0x89, 0x89, 0x89, 0x85, 0x85, 0x85, 0x8b, 0x8b
	.byte	0x8b, 0x87, 0x87, 0x87, 0x8e, 0x8e, 0x8e, 0x8d, 0x8d, 0x8d, 0x8f, 0x8f, 0x8f, 0x0a, 0x06, 0x05
	.byte	0x09, 0x00, 0x00, 0x00, 0x04, 0x01, 0x08, 0x02, 0x84, 0x81, 0x88, 0x82, 0x8c, 0x83, 0x8c, 0x83

	.text
	.p2align 4
	.globl	drawbox
	.type	drawbox, @function
drawbox:
	# Arguments:
	# %edi = rune
	# %esi = winx
	# %edx = winy
	# %ecx = cw
	# %r8d = ch
	# %r9  = fg (XftColor*)
	subl	$0x2500, %edi
	cmpl	$127, %edi
	ja	.Lnot_box
	leaq	boxdraw_table(%rip), %rax
	movzbl	(%rax,%rdi), %eax
	testb	%al, %al
	je	.Lnot_box

	# Setup stack & callee-saved registers
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	pushq	%rbx
	subq	$40, %rsp

	movl	%esi, %r12d          # r12d = winx
	movl	%edx, %r13d          # r13d = winy
	movl	%ecx, %r14d          # r14d = cw
	movl	%r8d, %r15d          # r15d = ch
	movq	%r9,  %rbx           # rbx  = fg
	movl	%eax, %ebp           # ebp  = mask

	# cx = winx + cw / 2
	movl	%r14d, %eax
	shrl	$1, %eax
	addl	%r12d, %eax
	movl	%eax, 20(%rsp)       # 20(%rsp) = cx

	# cy = winy + ch / 2
	movl	%r15d, %eax
	shrl	$1, %eax
	addl	%r13d, %eax
	movl	%eax, 24(%rsp)       # 24(%rsp) = cy

	# Thickness: 1px by default, 2px for heavy if cw >= 10
	movl	$1, %eax
	testb	$0x80, %bpl
	je	.Lth_ready
	cmpl	$10, %r14d
	jl	.Lth_ready
	movl	$2, %eax
.Lth_ready:
	movl	%eax, 28(%rsp)       # 28(%rsp) = th
	shrl	$1, %eax
	movl	%eax, 32(%rsp)       # 32(%rsp) = th_half

	# Check fast-path pure horizontal (0x0C)
	movl	%ebp, %eax
	andl	$0x0f, %eax
	cmpl	$0x0c, %eax
	je	.Ldraw_full_h

	# Check fast-path pure vertical (0x03)
	cmpl	$0x03, %eax
	je	.Ldraw_full_v

	# Generic multi-directional drawing (Corners, Tees, Crosses)
	# 1. UP (bit 0)
	testb	$1, %bpl
	je	.Larm_down
	movl	%r13d, %ecx          # y = winy
	movl	24(%rsp), %r9d       # cy
	addl	28(%rsp), %r9d       # cy + th
	subl	32(%rsp), %r9d       # cy + th - th_half
	subl	%r13d, %r9d          # height = (cy + th - th_half) - winy
	movl	28(%rsp), %r8d       # width = th
	movl	20(%rsp), %edx       # cx
	subl	32(%rsp), %edx       # x = cx - th_half
	movq	%rbx, %rsi           # fg
	movq	112+xw(%rip), %rdi   # xw.draw
	call	*XftDrawRect@GOTPCREL(%rip)

.Larm_down:
	# 2. DOWN (bit 1)
	testb	$2, %bpl
	je	.Larm_left
	movl	24(%rsp), %ecx       # cy
	subl	32(%rsp), %ecx       # y = cy - th_half
	movl	%r13d, %r9d          # winy
	addl	%r15d, %r9d          # winy + ch
	subl	%ecx, %r9d           # height = (winy + ch) - (cy - th_half)
	movl	28(%rsp), %r8d       # width = th
	movl	20(%rsp), %edx       # cx
	subl	32(%rsp), %edx       # x = cx - th_half
	movq	%rbx, %rsi           # fg
	movq	112+xw(%rip), %rdi   # xw.draw
	call	*XftDrawRect@GOTPCREL(%rip)

.Larm_left:
	# 3. LEFT (bit 2)
	testb	$4, %bpl
	je	.Larm_right
	movl	24(%rsp), %ecx       # cy
	subl	32(%rsp), %ecx       # y = cy - th_half
	movl	28(%rsp), %r9d       # height = th
	movl	20(%rsp), %r8d       # cx
	addl	28(%rsp), %r8d       # cx + th
	subl	32(%rsp), %r8d       # cx + th - th_half
	subl	%r12d, %r8d          # width = (cx + th - th_half) - winx
	movl	%r12d, %edx          # x = winx
	movq	%rbx, %rsi           # fg
	movq	112+xw(%rip), %rdi   # xw.draw
	call	*XftDrawRect@GOTPCREL(%rip)

.Larm_right:
	# 4. RIGHT (bit 3)
	testb	$8, %bpl
	je	.Lbox_ret_true
	movl	24(%rsp), %ecx       # cy
	subl	32(%rsp), %ecx       # y = cy - th_half
	movl	28(%rsp), %r9d       # height = th
	movl	%r12d, %r8d          # winx
	addl	%r14d, %r8d          # winx + cw
	movl	20(%rsp), %edx       # cx
	subl	32(%rsp), %edx       # x = cx - th_half
	subl	%edx, %r8d           # width = (winx + cw) - (cx - th_half)
	movq	%rbx, %rsi           # fg
	movq	112+xw(%rip), %rdi   # xw.draw
	call	*XftDrawRect@GOTPCREL(%rip)
	jmp	.Lbox_ret_true

.Ldraw_full_h:
	movl	24(%rsp), %ecx       # cy
	subl	32(%rsp), %ecx       # cy - th_half
	movl	28(%rsp), %r9d       # height = th
	movl	%r14d, %r8d          # width = cw
	movl	%r12d, %edx          # x = winx
	movq	%rbx, %rsi           # color = fg
	movq	112+xw(%rip), %rdi   # draw = xw.draw
	call	*XftDrawRect@GOTPCREL(%rip)
	jmp	.Lbox_ret_true

.Ldraw_full_v:
	movl	%r13d, %ecx          # y = winy
	movl	%r15d, %r9d          # height = ch
	movl	28(%rsp), %r8d       # width = th
	movl	20(%rsp), %edx       # cx
	subl	32(%rsp), %edx       # x = cx - th_half
	movq	%rbx, %rsi           # color = fg
	movq	112+xw(%rip), %rdi   # draw = xw.draw
	call	*XftDrawRect@GOTPCREL(%rip)

.Lbox_ret_true:
	movl	$1, %eax
	addq	$40, %rsp
	popq	%rbx
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	ret

.Lnot_box:
	xorl	%eax, %eax
	ret
	.size	drawbox, .-drawbox
	.text
	.section	.text.b64_decode,"ax",@progbits
	.p2align 4
	.type	b64_decode, @function
b64_decode:
	testq	%rsi, %rsi
	je	.LK_7
	pushq	%rbp
	leaq	(%rdi,%rsi), %r9
	movq	%rdx, %rbp
	xorl	%r10d, %r10d
	pushq	%rbx
	movl	$-8, %r8d
	xorl	%edx, %edx
	movl	$1, %ebx
	movabsq	$2251799817879561, %r11
	jmp	.LK_6
	.p2align 4,,10
	.p2align 3
.LK_21:
	movl	%edx, %eax
	subl	$2, %r8d
	shrl	%cl, %eax
	movb	%al, 0(%rbp,%r10)
	addq	$1, %r10
.LK_4:
	addq	$1, %rdi
	cmpq	%rdi, %r9
	je	.LK_20
.LK_6:
	movzbl	(%rdi), %eax
	leal	-10(%rax), %ecx
	cmpb	$55, %cl
	ja	.LK_3
	movq	%rbx, %rsi
	salq	%cl, %rsi
	testq	%r11, %rsi
	jne	.LK_4
	xorl	%esi, %esi
	cmpb	$55, %cl
	jne	.LK_3
.LK_5:
	sall	$6, %edx
	movl	%r8d, %ecx
	addl	%esi, %edx
	addl	$6, %ecx
	jns	.LK_21
	addq	$1, %rdi
	movl	%ecx, %r8d
	cmpq	%rdi, %r9
	jne	.LK_6
.LK_20:
	movq	%r10, %rax
	popq	%rbx
	popq	%rbp
	ret
	.p2align 4,,10
	.p2align 3
.LK_3:
	movsbl	tbl.0(%rax), %esi
	testb	%sil, %sil
	je	.LK_4
	jns	.LK_5
	jmp	.LK_4
	.p2align 4,,10
	.p2align 3
.LK_7:
	xorl	%eax, %eax
	ret
	.size	b64_decode, .-b64_decode
	.section	.text.wire_write_all,"ax",@progbits
	.p2align 4
	.type	wire_write_all, @function
wire_write_all:
	testq	%rdx, %rdx
	je	.LK_36
	pushq	%r13
	pushq	%r12
	movl	%edi, %r12d
	pushq	%rbp
	movq	%rsi, %rbp
	pushq	%rbx
	movq	%rdx, %rbx
	subq	$24, %rsp
	movl	.LK_C0(%rip), %r13d
	.p2align 4
	.p2align 3
.LK_28:
	movq	%rbx, %rdx
	movq	%rbp, %rsi
	movl	%r12d, %edi
	call	write
	testq	%rax, %rax
	jle	.LK_24
	addq	%rax, %rbp
	subq	%rax, %rbx
	jne	.LK_28
.LK_22:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.p2align 4,,10
	.p2align 3
.LK_24:
	je	.LK_22
	call	__errno_location
	movl	(%rax), %eax
	cmpl	$4, %eax
	je	.LK_28
	cmpl	$11, %eax
	jne	.LK_22
	leaq	8(%rsp), %rdi
	movl	$1000, %edx
	movl	$1, %esi
	movl	%r12d, 8(%rsp)
	movl	%r13d, 12(%rsp)
	call	poll
	jmp	.LK_28
.LK_36:
	ret
	.size	wire_write_all, .-wire_write_all
	.section	.text.decode_png_common,"ax",@progbits
	.p2align 4
	.type	decode_png_common, @function
decode_png_common:
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$32, %rsp
	movq	%rsi, 16(%rsp)
	movl	$longjmp, %esi
	movq	%rdx, (%rsp)
	movl	$200, %edx
	movq	%rdi, 24(%rsp)
	movq	%rcx, 8(%rsp)
	call	png_set_longjmp_fn
	movq	%rax, %rdi
	call	_setjmp
	testl	%eax, %eax
	je	.LK_41
	xorl	%edi, %edi
	xorl	%ebx, %ebx
	call	free
	xorl	%edi, %edi
	call	free
	leaq	16(%rsp), %rsi
	leaq	24(%rsp), %rdi
	xorl	%edx, %edx
	call	png_destroy_read_struct
	addq	$32, %rsp
	movq	%rbx, %rax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.p2align 4,,10
	.p2align 3
.LK_41:
	movq	16(%rsp), %rsi
	movq	24(%rsp), %rdi
	call	png_read_info
	movq	16(%rsp), %rsi
	movq	24(%rsp), %rdi
	call	png_get_image_width
	movq	16(%rsp), %rsi
	movq	24(%rsp), %rdi
	movl	%eax, %r12d
	call	png_get_image_height
	movq	16(%rsp), %rsi
	movq	24(%rsp), %rdi
	movl	%eax, %ebp
	call	png_get_color_type
	movq	24(%rsp), %rdi
	movq	16(%rsp), %rsi
	movzbl	%al, %r13d
	call	png_get_bit_depth
	leal	-1(%r12), %edx
	movq	24(%rsp), %rdi
	cmpl	$4095, %edx
	leal	-1(%rbp), %edx
	movzbl	%al, %eax
	seta	%bl
	cmpl	$4095, %edx
	seta	%dl
	orb	%dl, %bl
	jne	.LK_62
	cmpl	$16, %eax
	je	.LK_67
	cmpl	$3, %r13d
	je	.LK_47
	testl	%r13d, %r13d
	sete	%dl
	cmpl	$7, %eax
	setle	%bl
	andb	%dl, %bl
	je	.LK_60
	call	png_set_expand_gray_1_2_4_to_8
.LK_46:
	movq	24(%rsp), %rdi
	movq	16(%rsp), %rsi
	movl	$16, %edx
	call	png_get_valid
	movq	24(%rsp), %rdi
	testl	%eax, %eax
	jne	.LK_48
.LK_51:
	movq	24(%rsp), %rdi
	cmpl	$2, %r13d
	je	.LK_49
	testb	%bl, %bl
	jne	.LK_49
	cmpl	$3, %r13d
	je	.LK_52
.LK_56:
	cmpl	$4, %r13d
	je	.LK_53
	testb	%bl, %bl
	jne	.LK_53
.LK_54:
	movq	16(%rsp), %rsi
	movq	24(%rsp), %rdi
	movl	%ebp, %r13d
	movl	%r12d, %r14d
	salq	$2, %r14
	call	png_read_update_info
	movq	%r13, %rdi
	imulq	%r14, %rdi
	call	malloc
	leaq	0(,%r13,8), %rdi
	movq	%rax, %rbx
	call	malloc
	movq	24(%rsp), %rdi
	movq	%rax, %r13
	testq	%rbx, %rbx
	je	.LK_62
	testq	%rax, %rax
	je	.LK_62
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	.p2align 5
	.p2align 4
	.p2align 3
.LK_57:
	leaq	(%rbx,%rcx), %rsi
	addq	%r14, %rcx
	movq	%rsi, 0(%r13,%rdx,8)
	addq	$1, %rdx
	cmpl	%ebp, %edx
	jb	.LK_57
	movq	%r13, %rsi
	call	png_read_image
	movq	%r13, %rdi
	call	free
	leaq	16(%rsp), %rsi
	leaq	24(%rsp), %rdi
	xorl	%edx, %edx
	call	png_destroy_read_struct
	movq	(%rsp), %rax
	movl	%r12d, (%rax)
	movq	8(%rsp), %rax
	movl	%ebp, (%rax)
	addq	$32, %rsp
	movq	%rbx, %rax
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.p2align 4,,10
	.p2align 3
.LK_53:
	movq	24(%rsp), %rdi
	call	png_set_gray_to_rgb
	jmp	.LK_54
	.p2align 4,,10
	.p2align 3
.LK_48:
	call	png_set_tRNS_to_alpha
	jmp	.LK_51
	.p2align 4,,10
	.p2align 3
.LK_49:
	movl	$1, %edx
	movl	$255, %esi
	call	png_set_filler
	jmp	.LK_56
	.p2align 4,,10
	.p2align 3
.LK_52:
	movl	$1, %edx
	movl	$255, %esi
	call	png_set_filler
	jmp	.LK_54
	.p2align 4,,10
	.p2align 3
.LK_47:
	movq	24(%rsp), %rdi
	call	png_set_palette_to_rgb
	jmp	.LK_46
	.p2align 4,,10
	.p2align 3
.LK_67:
	call	png_set_strip_16
	cmpl	$3, %r13d
	je	.LK_47
	testl	%r13d, %r13d
	sete	%bl
	jmp	.LK_46
	.p2align 4,,10
	.p2align 3
.LK_60:
	movl	%edx, %ebx
	jmp	.LK_46
.LK_62:
	movl	$longjmp, %esi
	movl	$200, %edx
	call	png_set_longjmp_fn
	movl	$1, %esi
	movq	%rax, %rdi
	call	longjmp
	.size	decode_png_common, .-decode_png_common
	.section	.rodata.png_read_cb.str1.1,"aMS",@progbits,1
.LK_C1:
	.string	"EOF"
	.section	.text.png_read_cb,"ax",@progbits
	.p2align 4
	.type	png_read_cb, @function
png_read_cb:
	pushq	%r13
	movq	%rdi, %r13
	pushq	%r12
	movq	%rsi, %r12
	pushq	%rbp
	movq	%rdx, %rbp
	pushq	%rbx
	subq	$8, %rsp
	call	png_get_io_ptr
	movq	16(%rax), %rsi
	movq	%rax, %rbx
	leaq	(%rsi,%rbp), %rax
	cmpq	%rax, 8(%rbx)
	jb	.LK_71
	addq	(%rbx), %rsi
	movq	%rbp, %rdx
	movq	%r12, %rdi
	call	memcpy
	addq	%rbp, 16(%rbx)
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
.LK_71:
	movl	$.LK_C1, %esi
	movq	%r13, %rdi
	call	png_error
	.size	png_read_cb, .-png_read_cb
	.section	.rodata.send_kitty_reply.str1.1,"aMS",@progbits,1
.LK_C2:
	.string	"\033_Gi=%u,p=%u;%s\033\\"
.LK_C3:
	.string	"\033_Gi=%u;%s\033\\"
.LK_C4:
	.string	"\033_G;%s\033\\"
	.section	.text.send_kitty_reply,"ax",@progbits
	.p2align 4
	.type	send_kitty_reply, @function
send_kitty_reply:
	cmpl	$2, %edx
	je	.LK_93
	cmpl	$1, %edx
	je	.LK_95
.LK_74:
	pushq	%rbx
	addq	$-128, %rsp
	testl	%edi, %edi
	je	.LK_78
	testl	%esi, %esi
	je	.LK_76
	movq	%rcx, %r9
	movl	%esi, %r8d
	movl	%edi, %ecx
	movl	$.LK_C2, %edx
	movl	$128, %esi
	movq	%rsp, %rdi
	xorl	%eax, %eax
	movq	%rsp, %rbx
	call	snprintf
.LK_77:
	testl	%eax, %eax
	jle	.LK_72
	movslq	%eax, %rsi
	xorl	%edx, %edx
	movq	%rbx, %rdi
	call	ttywrite
.LK_72:
	subq	$-128, %rsp
	popq	%rbx
	ret
	.p2align 4,,10
	.p2align 3
.LK_78:
	movl	$.LK_C4, %edx
	movl	$128, %esi
	movq	%rsp, %rdi
	xorl	%eax, %eax
	movq	%rsp, %rbx
	call	snprintf
	jmp	.LK_77
	.p2align 4,,10
	.p2align 3
.LK_95:
	cmpb	$79, (%rcx)
	jne	.LK_74
	cmpb	$75, 1(%rcx)
	jne	.LK_74
	cmpb	$0, 2(%rcx)
	jne	.LK_74
.LK_93:
	ret
	.p2align 4,,10
	.p2align 3
.LK_76:
	testl	%edi, %edi
	je	.LK_78
	movq	%rcx, %r8
	movl	$.LK_C3, %edx
	movl	%edi, %ecx
	movl	$128, %esi
	movq	%rsp, %rdi
	xorl	%eax, %eax
	movq	%rsp, %rbx
	call	snprintf
	jmp	.LK_77
	.size	send_kitty_reply, .-send_kitty_reply
	.section	.text.kitty_clear,"ax",@progbits
	.p2align 4
	.globl	kitty_clear
	.type	kitty_clear, @function
kitty_clear:
	cmpb	$0, g_kitty_active(%rip)
	je	.LK_clear_noop
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movl	$g_placements, %ebx
	subq	$8, %rsp
	movq	xw(%rip), %r13
	testq	%r13, %r13
	setne	%r12b
	xorl	%ebp, %ebp
	jmp	.LK_99
	.p2align 5
	.p2align 4,,10
	.p2align 3
.LK_97:
	addq	$64, %rbx
	cmpq	$g_placements+8192, %rbx
	je	.LK_109
.LK_99:
	movl	(%rbx), %eax
	testl	%eax, %eax
	je	.LK_97
	movq	16(%rbx), %rsi
	testq	%rsi, %rsi
	je	.LK_98
	testb	%r12b, %r12b
	jne	.LK_110
.LK_98:
	movl	$0, (%rbx)
	addq	$64, %rbx
	movl	$1, %ebp
	movq	$0, -48(%rbx)
	cmpq	$g_placements+8192, %rbx
	jne	.LK_99
.LK_109:
	movb	$0, g_kitty_active(%rip)
	xorl	%edi, %edi
	call	malloc_trim
	testl	%ebp, %ebp
	jne	.LK_111
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
.LK_clear_noop:
	ret
	.p2align 4,,10
	.p2align 3
.LK_110:
	movq	%r13, %rdi
	call	XFreePixmap
	jmp	.LK_98
.LK_111:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	jmp	mark_all_dirty
	.size	kitty_clear, .-kitty_clear
	.section	.text.kitty_scroll,"ax",@progbits
	.p2align 4
	.globl	kitty_scroll
	.type	kitty_scroll, @function
kitty_scroll:
	cmpb	$0, g_kitty_active(%rip)
	je	.LK_133
	testl	%edx, %edx
	jle	.LK_133
	pushq	%r15
	pushq	%r14
	pushq	%r13
	movl	%edx, %r13d
	pushq	%r12
	movl	%edi, %r12d
	pushq	%rbp
	movl	%esi, %ebp
	pushq	%rbx
	movl	$g_placements, %ebx
	subq	$8, %rsp
	movb	$0, (%rsp)              # any_remaining = 0
	movq	xw(%rip), %r15
	testq	%r15, %r15
	setne	%r14b
	jmp	.LK_118
	.p2align 5
	.p2align 4,,10
	.p2align 3
.LK_115_keep:
	movb	$1, (%rsp)
.LK_115:
	addq	$64, %rbx
	cmpq	$g_placements+8192, %rbx
	je	.LK_136
.LK_118:
	movl	(%rbx), %eax
	testl	%eax, %eax
	je	.LK_115
	movl	28(%rbx), %eax
	cmpl	%ebp, %eax
	jg	.LK_115_keep
	cmpl	%r12d, %eax
	jl	.LK_115_keep
	subl	%r13d, %eax
	movl	%eax, 28(%rbx)
	addl	52(%rbx), %eax
	cmpl	%r12d, %eax
	jg	.LK_115_keep
	movq	16(%rbx), %rsi
	testq	%rsi, %rsi
	je	.LK_117
	testb	%r14b, %r14b
	je	.LK_117
	movq	%r15, %rdi
	call	XFreePixmap
.LK_117:
	movl	$0, (%rbx)
	addq	$64, %rbx
	movq	$0, -48(%rbx)
	cmpq	$g_placements+8192, %rbx
	jne	.LK_118
.LK_136:
	cmpb	$0, (%rsp)
	jne	.LK_136_ret
	movb	$0, g_kitty_active(%rip)
.LK_136_ret:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.LK_133:
	ret
	.size	kitty_scroll, .-kitty_scroll
	.section	.text.kitty_draw,"ax",@progbits
	.p2align 4
	.globl	kitty_draw
	.type	kitty_draw, @function
kitty_draw:
	cmpb	$0, g_kitty_active(%rip)
	je	.LK_159
	movq	dc+240(%rip), %rax
	testq	%rax, %rax
	je	.LK_159
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	subq	$56, %rsp
	movq	xw(%rip), %r13
	movq	xw+24(%rip), %rdi
	movl	8(%rax), %esi
	testq	%r13, %r13
	movq	%rdi, (%rsp)
	sete	%al
	testq	%rdi, %rdi
	movl	%esi, 12(%rsp)
	sete	%dl
	orb	%dl, %al
	jne	.LK_137
	testl	%esi, %esi
	je	.LK_137
	movl	$g_placements, %ebx
	movq	%rbx, %rax
	jmp	.LK_141
	.p2align 5
	.p2align 4,,10
	.p2align 3
.LK_139:
	addq	$64, %rax
	cmpq	$g_placements+8192, %rax
	je	.LK_137_clear_flag
.LK_141:
	movl	(%rax), %edx
	testl	%edx, %edx
	je	.LK_139
	cmpq	$0, 16(%rax)
	je	.LK_139
	movl	win+16(%rip), %eax
	movq	%r13, %rdi
	movl	win+20(%rip), %r14d
	movl	win+8(%rip), %r12d
	movl	win+12(%rip), %ebp
	movl	%eax, 8(%rsp)
	call	XFlush
	.p2align 4
	.p2align 3
.LK_147:
	movl	(%rbx), %eax
	testl	%eax, %eax
	je	.LK_142
	movq	16(%rbx), %r10
	testq	%r10, %r10
	je	.LK_142
	movl	24(%rbx), %edx
	movl	32(%rbx), %eax
	xorl	%edi, %edi
	movl	8(%rsp), %ecx
	imull	28(%rbx), %ecx
	imull	%r14d, %edx
	leal	2(%rdx,%rax), %edx
	movl	36(%rbx), %eax
	leal	2(%rcx,%rax), %esi
	movl	40(%rbx), %eax
	movl	44(%rbx), %ecx
	cmpl	$1, %edx
	jg	.LK_143
	movl	$2, %edi
	subl	%edx, %edi
	movl	$2, %edx
	subl	%edi, %eax
.LK_143:
	xorl	%r8d, %r8d
	cmpl	$1, %esi
	jg	.LK_144
	movl	$2, %r8d
	subl	%esi, %r8d
	movl	$2, %esi
	subl	%r8d, %ecx
.LK_144:
	leal	(%rdx,%rax), %r11d
	leal	-1(%r12), %r15d
	leal	-2(%r12), %r9d
	subl	%edx, %r9d
	cmpl	%r11d, %r15d
	leal	(%rsi,%rcx), %r11d
	cmovle	%r9d, %eax
	leal	-1(%rbp), %r15d
	leal	-2(%rbp), %r9d
	subl	%esi, %r9d
	cmpl	%r11d, %r15d
	cmovle	%r9d, %ecx
	testl	%eax, %eax
	jle	.LK_142
	testl	%ecx, %ecx
	jle	.LK_142
	sall	$16, %r8d
	movzwl	%di, %edi
	sall	$16, %esi
	movzwl	%dx, %edx
	orl	%r8d, %edi
	orl	%esi, %edx
	movl	%r10d, 20(%rsp)
	movl	12(%rsp), %r11d
	movl	%edi, 32(%rsp)
	movl	(%rsp), %r10d
	sall	$16, %ecx
	movzwl	%ax, %eax
	movl	16(%r13), %edi
	movl	%edx, 36(%rsp)
	orl	%ecx, %eax
	leaq	16(%rsp), %rsi
	movl	$28, %edx
	movl	$458814, 16(%rsp)
	movl	%r10d, 24(%rsp)
	movl	%r11d, 28(%rsp)
	movl	%eax, 40(%rsp)
	call	wire_write_all
	addq	$1, 152(%r13)
.LK_142:
	addq	$64, %rbx
	cmpq	$g_placements+8192, %rbx
	jne	.LK_147
	jmp	.LK_137
.LK_137_clear_flag:
	movb	$0, g_kitty_active(%rip)
.LK_137:
	addq	$56, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.LK_159:
	ret
	.size	kitty_draw, .-kitty_draw
	.section	.text.place_image,"ax",@progbits
	.p2align 4
	.type	place_image, @function
place_image:
	pushq	%r15
	movl	%ecx, %eax
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	pushq	%rbx
	movl	%edx, %ebx
	subq	$232, %rsp
	movq	dc+240(%rip), %rdx
	movl	%esi, 124(%rsp)
	movl	288(%rsp), %esi
	movq	%rdi, 112(%rsp)
	movl	304(%rsp), %ecx
	movl	%esi, 128(%rsp)
	movl	296(%rsp), %esi
	movl	%esi, 132(%rsp)
	movl	312(%rsp), %esi
	movl	%esi, 120(%rsp)
	movl	320(%rsp), %esi
	movl	%esi, 136(%rsp)
	movl	328(%rsp), %esi
	movl	%esi, 140(%rsp)
	testq	%rdx, %rdx
	je	.LK_162
	movq	xw(%rip), %rsi
	movq	xw+16(%rip), %r10
	movq	%rsi, 144(%rsp)
	testq	%rsi, %rsi
	je	.LK_162
	testq	%r10, %r10
	je	.LK_162
	movl	8(%rdx), %esi
	movl	%esi, 84(%rsp)
	testl	%esi, %esi
	je	.LK_162
	movq	16(%rdi), %r12
	movq	%rdi, %r11
	testq	%r12, %r12
	je	.LK_162
	movl	win+20(%rip), %esi
	movl	$8, %edx
	movl	4(%r11), %r14d
	movl	%r8d, %ebp
	movl	win+16(%rip), %edi
	movl	%r9d, %r8d
	testl	%esi, %esi
	cmovle	%edx, %esi
	testl	%edi, %edi
	movl	$16, %edx
	cmovle	%edx, %edi
	xorl	%edx, %edx
	testl	%ebx, %ebx
	cmovs	%edx, %ebx
	testl	%eax, %eax
	cmovns	%eax, %edx
	movl	8(%r11), %eax
	movl	%edx, %r15d
	xorl	%edx, %edx
	cmpl	%ebx, %r14d
	cmovle	%edx, %ebx
	cmpl	%r15d, %eax
	cmovg	%r15d, %edx
	movl	%edx, 72(%rsp)
	testl	%ebp, %ebp
	jle	.LK_170
	leal	(%rbx,%rbp), %edx
	cmpl	%edx, %r14d
	jl	.LK_170
.LK_171:
	testl	%r8d, %r8d
	jle	.LK_172
	movl	72(%rsp), %edx
	addl	%r8d, %edx
	cmpl	%edx, %eax
	jl	.LK_172
.LK_173:
	testl	%ebp, %ebp
	jle	.LK_162
	testl	%r8d, %r8d
	jle	.LK_162
	testl	%ecx, %ecx
	jle	.LK_176
	movl	120(%rsp), %edx
	testl	%edx, %edx
	jle	.LK_174
	imull	%ecx, %esi
	movl	$2048, %eax
	cmpl	%eax, %esi
	cmovle	%esi, %eax
	imull	%edx, %edi
	movl	%eax, 80(%rsp)
	movl	$2048, %eax
	cmpl	%eax, %edi
	cmovle	%edi, %eax
	movl	%eax, 76(%rsp)
.LK_175:
	movslq	76(%rsp), %rax
	movslq	80(%rsp), %r13
	movd	%ecx, %xmm1
	movl	%r8d, 20(%rsp)
	movd	76(%rsp), %xmm7
	movd	120(%rsp), %xmm6
	movq	%r10, 8(%rsp)
	movq	%rax, %rdi
	movd	%r13d, %xmm0
	movq	%rax, 104(%rsp)
	imulq	%r13, %rdi
	punpckldq	%xmm7, %xmm0
	punpckldq	%xmm6, %xmm1
	movdqa	%xmm0, %xmm5
	punpcklqdq	%xmm1, %xmm5
	salq	$2, %rdi
	movaps	%xmm5, 160(%rsp)
	call	malloc
	movq	%rax, 152(%rsp)
	testq	%rax, %rax
	je	.LK_162
	movq	dc(%rip), %rdx
	movq	8(%rsp), %r10
	movl	20(%rsp), %r8d
	testq	%rdx, %rdx
	je	.LK_203
	movslq	defaultbg(%rip), %rax
	salq	$4, %rax
	movl	(%rdx,%rax), %ecx
	movl	%ecx, %edx
	movl	%ecx, %eax
	movb	%cl, 32(%rsp)
	shrl	$16, %edx
	shrl	$8, %eax
	movb	%dl, 8(%rsp)
	movb	%al, 20(%rsp)
.LK_179:
	movslq	%r14d, %rdi
	movzbl	%cl, %esi
	movzbl	%al, %r14d
	movzbl	%dl, %eax
	movq	%rdi, 96(%rsp)
	movslq	%r8d, %rdi
	xorl	%r9d, %r9d
	movslq	%ebp, %r15
	movq	152(%rsp), %r8
	movl	%esi, 24(%rsp)
	movl	$2155905153, %ebp
	movl	%eax, 36(%rsp)
	movq	%r8, 176(%rsp)
	movq	%rdi, 88(%rsp)
	leaq	0(,%r13,4), %rdi
	movq	%rdi, 40(%rsp)
	leaq	(%r8,%rdi), %r11
	xorl	%edi, %edi
	movq	%r10, 184(%rsp)
	movq	%r9, %r10
	movq	%r8, %r9
	.p2align 4
	.p2align 3
.LK_184:
	movq	%r10, %rax
	movl	72(%rsp), %esi
	movl	%edi, 48(%rsp)
	movq	%r9, %rcx
	cqto
	movq	%r10, 56(%rsp)
	idivq	104(%rsp)
	movq	%r9, 64(%rsp)
	leal	(%rsi,%rax), %r8d
	movq	96(%rsp), %rax
	xorl	%esi, %esi
	movslq	%r8d, %r8
	imulq	%rax, %r8
	jmp	.LK_183
	.p2align 4,,10
	.p2align 3
.LK_180:
	testb	%al, %al
	jne	.LK_182
	movzbl	32(%rsp), %eax
	movb	%al, (%rcx)
	movzbl	20(%rsp), %eax
	movb	%al, 1(%rcx)
	movzbl	8(%rsp), %eax
.LK_181:
	movb	%al, 2(%rcx)
	addq	$4, %rcx
	addq	%r15, %rsi
	movb	$-1, -1(%rcx)
	cmpq	%r11, %rcx
	je	.LK_241
.LK_183:
	movq	%rsi, %rax
	cqto
	idivq	%r13
	addl	%ebx, %eax
	cltq
	addq	%r8, %rax
	leaq	(%r12,%rax,4), %rdx
	movzbl	3(%rdx), %eax
	cmpb	$-1, %al
	jne	.LK_180
	movzbl	2(%rdx), %eax
	movb	%al, (%rcx)
	movzbl	1(%rdx), %eax
	movb	%al, 1(%rcx)
	movzbl	(%rdx), %eax
	jmp	.LK_181
	.p2align 4,,10
	.p2align 3
.LK_162:
	addq	$232, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.LK_172:
	movl	72(%rsp), %edx
	subl	%edx, %eax
	movl	%eax, %r8d
	jmp	.LK_173
	.p2align 4,,10
	.p2align 3
.LK_170:
	movl	%r14d, %ebp
	subl	%ebx, %ebp
	jmp	.LK_171
	.p2align 4,,10
	.p2align 3
.LK_182:
	movzbl	2(%rdx), %r9d
	movl	24(%rsp), %r10d
	movl	$255, %edi
	subl	%eax, %edi
	imull	%edi, %r10d
	imull	%eax, %r9d
	addl	%r10d, %r9d
	movl	%r14d, %r10d
	movl	%r9d, %r9d
	imull	%edi, %r10d
	imulq	%rbp, %r9
	shrq	$39, %r9
	movb	%r9b, (%rcx)
	movzbl	1(%rdx), %r9d
	imull	%eax, %r9d
	addl	%r10d, %r9d
	movl	%r9d, %r9d
	imulq	%rbp, %r9
	shrq	$39, %r9
	movb	%r9b, 1(%rcx)
	movzbl	(%rdx), %edx
	imull	%eax, %edx
	movl	36(%rsp), %eax
	imull	%eax, %edi
	leal	(%rdx,%rdi), %eax
	imulq	%rbp, %rax
	shrq	$39, %rax
	jmp	.LK_181
	.p2align 4,,10
	.p2align 3
.LK_241:
	movq	88(%rsp), %rax
	movq	56(%rsp), %r10
	movl	48(%rsp), %edi
	movq	64(%rsp), %r9
	addq	%rax, %r10
	movq	40(%rsp), %rax
	addl	$1, %edi
	leaq	(%rcx,%rax), %r11
	addq	%rax, %r9
	cmpl	%edi, 76(%rsp)
	jne	.LK_184
	movl	%edi, 24(%rsp)
	movq	112(%rsp), %rcx
	movl	$g_placements, %eax
	xorl	%ebx, %ebx
	movq	184(%rsp), %r10
	movl	124(%rsp), %esi
	movl	$-1, %r14d
	jmp	.LK_192
	.p2align 4,,10
	.p2align 3
.LK_185:
	cmpl	$-1, %r14d
	jne	.LK_191
	movl	%ebx, %r14d
.LK_186:
	addl	$1, %ebx
	addq	$64, %rax
	cmpl	$128, %ebx
	je	.LK_189
.LK_192:
	movl	(%rax), %r8d
	testl	%r8d, %r8d
	je	.LK_185
.LK_190:
	movl	(%rcx), %edx
	cmpl	%edx, 4(%rax)
	jne	.LK_186
	cmpl	%esi, 8(%rax)
	jne	.LK_186
	orl	%esi, %edx
	je	.LK_186
	movslq	%ebx, %rbp
	movq	%rbp, %rax
	salq	$6, %rax
	movq	g_placements+16(%rax), %rsi
	testq	%rsi, %rsi
	jne	.LK_242
.LK_187:
	movq	%rbp, %rax
	movl	$1, 36(%rsp)
	movl	%ebx, %r14d
	salq	$6, %rax
	movl	$0, g_placements(%rax)
	movq	$0, g_placements+16(%rax)
.LK_188:
	movl	24(%rsp), %r15d
	movl	80(%rsp), %edx
	movq	%r10, %rsi
	salq	$6, %r13
	movq	144(%rsp), %rbx
	movslq	xw+240(%rip), %rax
	movl	%r15d, %ecx
	salq	$7, %rax
	addq	232(%rbx), %rax
	movq	%rbx, %rdi
	movl	56(%rax), %ebp
	movl	%ebp, %r8d
	sall	$8, %ebp
	call	XCreatePixmap
	movq	%rbx, %rdi
	movzwl	%bp, %ebp
	movq	%rax, %r12
	movq	%rax, 48(%rsp)
	call	XFlush
	movq	%rbx, %rax
	movl	16(%rbx), %ebx
	movl	%ebp, 32(%rsp)
	movl	%r12d, 20(%rsp)
	xorl	%r12d, %r12d
	movl	24(%rsp), %ebp
	movl	%r14d, 56(%rsp)
	movq	176(%rsp), %r14
	movl	%ebx, 8(%rsp)
	movq	%rax, %rbx
	movq	%r13, 24(%rsp)
	movl	%r12d, %r13d
	.p2align 4
	.p2align 3
.LK_195:
	addl	$16, %r13d
	movl	$1048576, %edx
	movl	$16, %ecx
	cmpl	%r13d, %ebp
	jge	.LK_194
	movl	%r15d, %edx
	movslq	%r15d, %rcx
	sall	$16, %edx
.LK_194:
	movq	40(%rsp), %r12
	movl	80(%rsp), %edi
	leaq	192(%rsp), %rsi
	subl	$16, %r15d
	movd	20(%rsp), %xmm4
	movd	84(%rsp), %xmm1
	imulq	%rcx, %r12
	orl	%edi, %edx
	movl	8(%rsp), %edi
	movd	%edx, %xmm3
	movl	$24, %edx
	punpckldq	%xmm3, %xmm1
	movq	%r12, %rax
	shrq	$2, %rax
	addq	$6, %rax
	sall	$16, %eax
	orl	$584, %eax
	movd	%eax, %xmm0
	movl	%r13d, %eax
	sall	$16, %eax
	punpckldq	%xmm4, %xmm0
	subl	$1048576, %eax
	punpcklqdq	%xmm1, %xmm0
	movl	%eax, 208(%rsp)
	movl	32(%rsp), %eax
	movaps	%xmm0, 192(%rsp)
	movl	%eax, 212(%rsp)
	call	wire_write_all
	movl	8(%rsp), %edi
	movq	%r14, %rsi
	movq	%r12, %rdx
	call	wire_write_all
	movq	24(%rsp), %rax
	addq	$1, 152(%rbx)
	addq	%rax, %r14
	cmpl	%r13d, %ebp
	jg	.LK_195
	movq	152(%rsp), %rdi
	movslq	56(%rsp), %r14
	call	free
	movq	112(%rsp), %rdi
	salq	$6, %r14
	movd	124(%rsp), %xmm6
	movd	132(%rsp), %xmm7
	movl	140(%rsp), %edx
	movl	$1, g_placements(%r14)
	movb	$1, g_kitty_active(%rip)
	movd	(%rdi), %xmm0
	movq	48(%rsp), %rdi
	punpckldq	%xmm6, %xmm0
	movq	%rdi, g_placements+16(%r14)
	movdqa	160(%rsp), %xmm6
	movq	%xmm0, g_placements+4(%r14)
	movl	136(%rsp), %edi
	movd	term+52(%rip), %xmm1
	movd	term+48(%rip), %xmm2
	movd	128(%rsp), %xmm0
	movups	%xmm6, g_placements+40(%r14)
	movl	%edi, g_placements+56(%r14)
	punpckldq	%xmm7, %xmm0
	punpckldq	%xmm1, %xmm2
	punpcklqdq	%xmm0, %xmm2
	movups	%xmm2, g_placements+24(%r14)
	testl	%edx, %edx
	jne	.LK_196
	movl	120(%rsp), %eax
	movd	%xmm1, %ebx
	addl	%eax, %ebx
	movl	term(%rip), %eax
	cmpl	%eax, %ebx
	jge	.LK_243
.LK_197:
	movl	%ebx, term+52(%rip)
	movl	$0, term+48(%rip)
.LK_196:
	movl	36(%rsp), %eax
	testl	%eax, %eax
	je	.LK_198
	addq	$232, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	mark_all_dirty
	.p2align 4,,10
	.p2align 3
.LK_191:
	addl	$1, %ebx
	addq	$64, %rax
	cmpl	$128, %ebx
	je	.LK_189
	movl	(%rax), %edi
	testl	%edi, %edi
	jne	.LK_190
	jmp	.LK_191
.LK_189:
	movl	$0, 36(%rsp)
	cmpl	$-1, %r14d
	jne	.LK_188
	movl	g_placements(%rip), %ecx
	testl	%ecx, %ecx
	je	.LK_193
	movq	g_placements+16(%rip), %rsi
	testq	%rsi, %rsi
	je	.LK_193
	movq	144(%rsp), %rdi
	movq	%r10, 8(%rsp)
	call	XFreePixmap
	movq	8(%rsp), %r10
.LK_193:
	movl	$0, g_placements(%rip)
	xorl	%r14d, %r14d
	movq	$0, g_placements+16(%rip)
	movl	$1, 36(%rsp)
	jmp	.LK_188
.LK_198:
	movb	$1, force_full_blit(%rip)
	addq	$232, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.LK_203:
	movb	$0, 32(%rsp)
	xorl	%eax, %eax
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	movb	$0, 20(%rsp)
	movb	$0, 8(%rsp)
	jmp	.LK_179
.LK_174:
	testl	%ecx, %ecx
	jle	.LK_176
	imull	%ecx, %esi
	movl	$2048, %eax
	movslq	%ebp, %r15
	movl	120(%rsp), %r9d
	cmpl	%eax, %esi
	movslq	%esi, %rdx
	cmovle	%esi, %eax
	movl	%eax, 80(%rsp)
	movslq	%r8d, %rax
	imulq	%rdx, %rax
	cqto
	idivq	%r15
	movl	$1, %edx
	testl	%eax, %eax
	cmovg	%eax, %edx
	movl	$2048, %eax
	cmpl	%eax, %edx
	cmovle	%edx, %eax
	movl	%eax, 76(%rsp)
	testl	%r9d, %r9d
	jg	.LK_175
.LK_177:
	movl	76(%rsp), %eax
	leal	-1(%rdi,%rax), %eax
	cltd
	idivl	%edi
	movl	%eax, 120(%rsp)
	jmp	.LK_175
.LK_176:
	movl	120(%rsp), %eax
	testl	%eax, %eax
	jle	.LK_178
	imull	%eax, %edi
	movslq	%ebp, %r15
	movslq	%r8d, %rcx
	movslq	%edi, %rax
	imulq	%r15, %rax
	cqto
	idivq	%rcx
	movl	$1, %edx
	testl	%eax, %eax
	cmovg	%eax, %edx
	movl	$2048, %eax
	cmpl	%eax, %edx
	cmovle	%edx, %eax
	movl	%eax, %ecx
	movl	%eax, 80(%rsp)
	movl	$2048, %eax
	cmpl	%eax, %edi
	cmovle	%edi, %eax
	movl	%eax, 76(%rsp)
	leal	-1(%rcx,%rsi), %eax
	cltd
	idivl	%esi
	movl	%eax, %ecx
	jmp	.LK_175
.LK_242:
	movq	144(%rsp), %rdi
	movq	%r10, 8(%rsp)
	call	XFreePixmap
	movq	8(%rsp), %r10
	jmp	.LK_187
.LK_243:
	subl	%eax, %ebx
	xorl	%edi, %edi
	leal	1(%rbx), %edx
	leal	-1(%rax), %ebx
	movl	%ebx, %esi
	call	kitty_scroll
	jmp	.LK_197
.LK_178:
	movl	$2048, %eax
	cmpl	%eax, %ebp
	cmovle	%ebp, %eax
	movl	%eax, %ecx
	movl	%eax, 80(%rsp)
	movl	$2048, %eax
	cmpl	%eax, %r8d
	cmovle	%r8d, %eax
	movl	%eax, 76(%rsp)
	leal	-1(%rcx,%rsi), %eax
	cltd
	idivl	%esi
	movl	%eax, %ecx
	jmp	.LK_177
	.size	place_image, .-place_image
	.section	.rodata.kitty_handle.str1.1,"aMS",@progbits,1
.LK_C5:
	.string	"OK"
.LK_C6:
	.string	"ENOENT:not found"
.LK_C7:
	.string	"rb"
.LK_C8:
	.string	"1.6.59"
.LK_C9:
	.string	"EINVAL:empty"
.LK_C10:
	.string	"EINVAL:decode"
	.section	.text.kitty_handle,"ax",@progbits
	.p2align 4
	.globl	kitty_handle
	.type	kitty_handle, @function
kitty_handle:
	testq	%rsi, %rsi
	je	.LK_452
	cmpb	$71, (%rdi)
	jne	.LK_452
	pushq	%r15
	leaq	-1(%rsi), %rdx
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbp
	leaq	1(%rdi), %rbp
	pushq	%rbx
	leaq	(%rdi,%rsi), %rbx
	movl	$59, %esi
	movq	%rbp, %rdi
	subq	$4360, %rsp
	call	memchr
	movq	%rax, %r12
	testq	%rax, %rax
	je	.LK_373
	leaq	1(%rax), %rax
	subq	%rax, %rbx
	movq	%rax, 88(%rsp)
	movq	%rbx, (%rsp)
.LK_246:
	movl	g_chunk(%rip), %r15d
	testl	%r15d, %r15d
	jne	.LK_498
	movl	$0, 16(%rsp)
	xorl	%ecx, %ecx
	xorl	%r14d, %r14d
	xorl	%r10d, %r10d
	movl	$0, 24(%rsp)
	xorl	%r11d, %r11d
	xorl	%r13d, %r13d
	movl	$84, %r9d
	movl	$0, 32(%rsp)
	movl	$0, 36(%rsp)
	movl	$0, 40(%rsp)
	movl	$0, 44(%rsp)
	movl	$0, 48(%rsp)
	movl	$0, 52(%rsp)
	movl	$0, 72(%rsp)
	movl	$0, 76(%rsp)
	movl	$32, 80(%rsp)
	movb	$100, 87(%rsp)
.LK_247:
	movb	$97, 8(%rsp)
	xorl	%r8d, %r8d
	jmp	.LK_249
	.p2align 4,,10
	.p2align 3
.LK_277:
	leaq	1(%rbp), %rbx
	cmpq	%r12, %rbx
	jnb	.LK_375
	movzbl	1(%rbp), %eax
	cmpb	$61, %al
	je	.LK_499
.LK_250:
	cmpb	$44, %al
	sete	%al
	movzbl	%al, %eax
	addq	%rax, %rbx
.LK_375:
	movq	%rbx, %rbp
.LK_249:
	cmpq	%r12, %rbp
	jb	.LK_277
	cmpb	$113, %r9b
	je	.LK_500
	cmpb	$100, %r9b
	je	.LK_501
	cmpb	$112, %r9b
	je	.LK_502
	testl	%r15d, %r15d
	jne	.LK_310
	movzbl	87(%rsp), %eax
	movb	%r9b, g_chunk+4(%rip)
	movl	%r10d, g_chunk+20(%rip)
	movb	%al, g_chunk+5(%rip)
	movl	80(%rsp), %eax
	movl	%r14d, g_chunk+24(%rip)
	movl	%eax, g_chunk+8(%rip)
	movl	76(%rsp), %eax
	movl	%ecx, g_chunk+52(%rip)
	movl	%eax, g_chunk+12(%rip)
	movl	72(%rsp), %eax
	movl	%r13d, g_chunk+64(%rip)
	movl	%eax, g_chunk+16(%rip)
	movl	52(%rsp), %eax
	movl	%r11d, g_chunk+68(%rip)
	movl	%eax, g_chunk+28(%rip)
	movl	48(%rsp), %eax
	movq	$0, g_chunk+80(%rip)
	movl	%eax, g_chunk+32(%rip)
	movl	44(%rsp), %eax
	movl	%eax, g_chunk+36(%rip)
	movl	40(%rsp), %eax
	movl	%eax, g_chunk+40(%rip)
	movl	36(%rsp), %eax
	movl	%eax, g_chunk+44(%rip)
	movl	32(%rsp), %eax
	movl	%eax, g_chunk+48(%rip)
	movl	24(%rsp), %eax
	movl	%eax, g_chunk+56(%rip)
	movl	16(%rsp), %eax
	movl	%eax, g_chunk+60(%rip)
.LK_310:
	movq	(%rsp), %rax
	testq	%rax, %rax
	je	.LK_311
	movq	g_chunk+80(%rip), %r12
	movq	g_chunk+88(%rip), %rdx
	movq	g_chunk+72(%rip), %rbp
	leaq	(%r12,%rax), %r13
	leaq	1(%r13), %rax
	cmpq	%rax, %rdx
	jnb	.LK_312
	leaq	(%rdx,%rdx), %rbx
	testq	%rdx, %rdx
	movl	$8192, %edx
	cmove	%rdx, %rbx
	cmpq	%rax, %rbx
	jnb	.LK_314
	.p2align 3
	.p2align 4
	.p2align 3
.LK_315:
	addq	%rbx, %rbx
	cmpq	%rax, %rbx
	jb	.LK_315
.LK_314:
	movq	%rbp, %rdi
	movq	%rbx, %rsi
	movl	%r8d, 8(%rsp)
	call	realloc
	movl	8(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, %rbp
	je	.LK_503
	movq	%rax, g_chunk+72(%rip)
	movq	%rbx, g_chunk+88(%rip)
.LK_312:
	movq	(%rsp), %rdx
	movq	88(%rsp), %rsi
	leaq	0(%rbp,%r12), %rdi
	movl	%r8d, 8(%rsp)
	call	memcpy
	movb	$0, 0(%rbp,%r13)
	movl	8(%rsp), %r8d
	movq	%r13, g_chunk+80(%rip)
.LK_311:
	testl	%r8d, %r8d
	jne	.LK_504
	movq	g_chunk+12(%rip), %rax
	movl	g_chunk+12(%rip), %ebx
	movl	$0, g_chunk(%rip)
	movl	g_chunk+16(%rip), %ebp
	movq	g_chunk+80(%rip), %r15
	movq	%rax, (%rsp)
	movzbl	g_chunk+5(%rip), %eax
	movslq	4(%rsp), %r12
	movl	%ebx, 96(%rsp)
	movl	%r12d, 100(%rsp)
	cmpb	$102, %al
	je	.LK_381
	cmpb	$116, %al
	je	.LK_381
	leaq	4(%r15), %rdi
	movl	%r8d, 8(%rsp)
	call	malloc
	movl	8(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, %r14
	je	.LK_342
	movq	g_chunk+72(%rip), %rdi
	movq	%rax, %rdx
	movq	%r15, %rsi
	movl	%r8d, 8(%rsp)
	call	b64_decode
	movl	8(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, %r9
	je	.LK_346
.LK_347:
	movl	g_chunk+8(%rip), %eax
	cmpl	$100, %eax
	je	.LK_505
	testl	%ebp, %ebp
	movq	g_chunk+88(%rip), %r13
	setg	%cl
	testl	%ebx, %ebx
	setg	%dl
	cmpl	$32, %eax
	je	.LK_506
	testb	%cl, %dl
	je	.LK_357
	cmpl	$24, %eax
	je	.LK_507
.LK_357:
	movq	%r14, %rdi
	call	free
	cmpq	$4096, %r13
	ja	.LK_470
.LK_326:
	xorl	%ebp, %ebp
.LK_354:
	movq	%rbp, %rdi
	call	free
	xorl	%edi, %edi
	call	malloc_trim
	movl	g_chunk+60(%rip), %edx
	movl	g_chunk+68(%rip), %esi
	movl	$.LK_C10, %ecx
	movl	g_chunk+64(%rip), %edi
	jmp	.LK_472
	.p2align 4,,10
	.p2align 3
.LK_452:
	ret
	.p2align 4,,10
	.p2align 3
.LK_498:
	movzbl	g_chunk+5(%rip), %eax
	movzbl	g_chunk+4(%rip), %r9d
	movl	g_chunk+20(%rip), %r10d
	movl	g_chunk+24(%rip), %r14d
	movb	%al, 87(%rsp)
	movl	g_chunk+8(%rip), %eax
	movl	g_chunk+52(%rip), %ecx
	movl	g_chunk+64(%rip), %r13d
	movl	%eax, 80(%rsp)
	movl	g_chunk+12(%rip), %eax
	movl	g_chunk+68(%rip), %r11d
	movl	%eax, 76(%rsp)
	movl	g_chunk+16(%rip), %eax
	movl	%eax, 72(%rsp)
	movl	g_chunk+28(%rip), %eax
	movl	%eax, 52(%rsp)
	movl	g_chunk+32(%rip), %eax
	movl	%eax, 48(%rsp)
	movl	g_chunk+36(%rip), %eax
	movl	%eax, 44(%rsp)
	movl	g_chunk+40(%rip), %eax
	movl	%eax, 40(%rsp)
	movl	g_chunk+44(%rip), %eax
	movl	%eax, 36(%rsp)
	movl	g_chunk+48(%rip), %eax
	movl	%eax, 32(%rsp)
	movl	g_chunk+56(%rip), %eax
	movl	%eax, 24(%rsp)
	movl	g_chunk+60(%rip), %eax
	movl	%eax, 16(%rsp)
	jmp	.LK_247
	.p2align 4,,10
	.p2align 3
.LK_499:
	leaq	2(%rbp), %rdi
	movq	%rdi, %rbx
	cmpq	%r12, %rdi
	jb	.LK_251
	jmp	.LK_252
	.p2align 4
	.p2align 4,,10
	.p2align 3
.LK_253:
	addq	$1, %rbx
	cmpq	%rbx, %r12
	je	.LK_252
.LK_251:
	cmpb	$44, (%rbx)
	jne	.LK_253
.LK_252:
	movzbl	0(%rbp), %eax
	movl	$10, %edx
	xorl	%esi, %esi
	movb	%r9b, 86(%rsp)
	movl	%r10d, 68(%rsp)
	movl	%ecx, 64(%rsp)
	movl	%r11d, 60(%rsp)
	movl	%r8d, 56(%rsp)
	movb	%al, 85(%rsp)
	call	strtol
	movzbl	85(%rsp), %ecx
	movl	56(%rsp), %r8d
	movl	60(%rsp), %r11d
	movl	68(%rsp), %r10d
	leal	-67(%rcx), %edx
	movzbl	86(%rsp), %r9d
	movl	64(%rsp), %ecx
	cmpb	$55, %dl
	ja	.LK_254
	movzbl	%dl, %edx
	jmp	*.LK_256(,%rdx,8)
	.section	.rodata.kitty_handle,"a",@progbits
	.align 8
	.align 4
.LK_256:
	.quad	.LK_275
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_274
	.quad	.LK_273
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_272
	.quad	.LK_254
	.quad	.LK_271
	.quad	.LK_270
	.quad	.LK_254
	.quad	.LK_269
	.quad	.LK_254
	.quad	.LK_268
	.quad	.LK_267
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_266
	.quad	.LK_254
	.quad	.LK_254
	.quad	.LK_265
	.quad	.LK_264
	.quad	.LK_263
	.quad	.LK_262
	.quad	.LK_261
	.quad	.LK_254
	.quad	.LK_260
	.quad	.LK_259
	.quad	.LK_258
	.quad	.LK_257
	.quad	.LK_255
	.section	.text.kitty_handle
.LK_267:
	movl	%eax, %r13d
	.p2align 4
	.p2align 3
.LK_254:
	cmpq	%r12, %rbx
	jnb	.LK_375
	movzbl	(%rbx), %eax
	jmp	.LK_250
	.p2align 4,,10
	.p2align 3
.LK_373:
	movq	%rbx, 88(%rsp)
	movq	%rbx, %r12
	movq	$0, (%rsp)
	jmp	.LK_246
	.p2align 4,,10
	.p2align 3
.LK_501:
	movzbl	8(%rsp), %eax
	movl	%eax, %r12d
	andl	$-33, %r12d
	cmpb	$65, %r12b
	je	.LK_508
	cmpb	$73, 8(%rsp)
	movq	xw(%rip), %rdx
	je	.LK_284
.LK_288:
	testq	%rdx, %rdx
	movq	%rdx, 24(%rsp)
	movl	$g_placements, %ebx
	movl	$g_placements+8192, %ebp
	setne	%r15b
	xorl	%esi, %esi
	movl	%r15d, %edx
	movl	%r13d, %r15d
	movl	%r11d, %r13d
.LK_285:
	movl	(%rbx), %eax
	testl	%eax, %eax
	je	.LK_289
	cmpb	$73, %r12b
	jne	.LK_291
	.p2align 4
	.p2align 3
.LK_290:
	cmpl	4(%rbx), %r15d
	je	.LK_292
.LK_475:
	addq	$64, %rbx
	cmpq	%rbx, %rbp
	je	.LK_293
	movl	(%rbx), %eax
	testl	%eax, %eax
	jne	.LK_290
	.p2align 4
	.p2align 3
.LK_289:
	addq	$64, %rbx
	cmpq	%rbx, %rbp
	jne	.LK_285
.LK_293:
	testl	%esi, %esi
	je	.LK_244
	addq	$4360, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	mark_all_dirty
	.p2align 4,,10
	.p2align 3
.LK_504:
	movl	$1, g_chunk(%rip)
.LK_244:
	addq	$4360, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.p2align 4,,10
	.p2align 3
.LK_381:
	cmpl	$100, g_chunk+8(%rip)
	movq	g_chunk+72(%rip), %rdi
	je	.LK_509
	leaq	256(%rsp), %r13
	movq	%r15, %rsi
	movl	%r8d, 8(%rsp)
	movq	%r13, %rdx
	call	b64_decode
	movl	$4095, %edx
	movl	$.LK_C7, %esi
	movq	%r13, %rdi
	cmpq	%rdx, %rax
	cmova	%rdx, %rax
	movb	$0, 256(%rsp,%rax)
	call	fopen
	movl	8(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, %r15
	je	.LK_489
	movq	%rax, %rdi
	movl	%r8d, 8(%rsp)
	call	fileno
	leaq	112(%rsp), %rsi
	movl	%eax, %edi
	call	fstat
	testl	%eax, %eax
	jne	.LK_487
	movq	160(%rsp), %rdx
	movl	8(%rsp), %r8d
	leaq	-1(%rdx), %rax
	cmpq	$33554430, %rax
	jbe	.LK_340
.LK_487:
	movq	%r15, %rdi
	call	fclose
.LK_489:
	cmpb	$116, g_chunk+5(%rip)
	je	.LK_510
.LK_342:
	xorl	%r14d, %r14d
.LK_346:
	movq	%r14, %rdi
	call	free
	cmpq	$4096, g_chunk+88(%rip)
	ja	.LK_511
.LK_349:
	movl	g_chunk+60(%rip), %edx
	movl	g_chunk+68(%rip), %esi
	movl	$.LK_C9, %ecx
	movl	g_chunk+64(%rip), %edi
	.p2align 4
	.p2align 3
.LK_472:
	addq	$4360, %rsp
.LK_473:
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	send_kitty_reply
.LK_508:
	cmpb	$65, %al
	je	.LK_281
.LK_283:
	addq	$4360, %rsp
	popq	%rbx
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	jmp	kitty_clear
.LK_491:
	movq	%r14, %rdi
	call	free
.LK_494:
	cmpq	$4096, g_chunk+88(%rip)
	jbe	.LK_326
.LK_470:
	movq	g_chunk+72(%rip), %rdi
	call	free
	movq	$0, g_chunk+72(%rip)
	movq	$0, g_chunk+88(%rip)
	jmp	.LK_326
.LK_509:
	leaq	256(%rsp), %r13
	movq	%r15, %rsi
	movl	%r8d, (%rsp)
	movq	%r13, %rdx
	call	b64_decode
	movl	$4095, %edx
	movl	$.LK_C7, %esi
	movq	%r13, %rdi
	cmpq	%rdx, %rax
	cmova	%rdx, %rax
	movb	$0, 256(%rsp,%rax)
	call	fopen
	movl	(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, %rbx
	je	.LK_512
	leaq	112(%rsp), %rbp
	movq	%rax, %rcx
	movl	$8, %edx
	movl	$1, %esi
	movq	%rbp, %rdi
	movl	%r8d, (%rsp)
	call	fread
	movl	(%rsp), %r8d
	cmpq	$8, %rax
	jne	.LK_485
	xorl	%esi, %esi
	movl	$8, %edx
	movq	%rbp, %rdi
	movl	%r8d, (%rsp)
	call	png_sig_cmp
	movl	(%rsp), %r8d
	testl	%eax, %eax
	jne	.LK_485
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	xorl	%esi, %esi
	movl	$.LK_C8, %edi
	movl	%r8d, (%rsp)
	call	png_create_read_struct
	movl	(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, 104(%rsp)
	movq	%rax, %rdi
	je	.LK_485
	movl	%r8d, (%rsp)
	call	png_create_info_struct
	movl	(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, %rbp
	je	.LK_513
	movq	104(%rsp), %rdi
	movq	%rbx, %rsi
	movl	%r8d, (%rsp)
	call	png_init_io
	movq	104(%rsp), %rdi
	movl	$8, %esi
	call	png_set_sig_bytes
	movq	104(%rsp), %rdi
	movq	%rbp, %rsi
	leaq	100(%rsp), %rcx
	leaq	96(%rsp), %rdx
	call	decode_png_common
	movq	%rbx, %rdi
	movq	%rax, %rbp
	call	fclose
	cmpb	$116, g_chunk+5(%rip)
	movl	(%rsp), %r8d
	je	.LK_514
.LK_335:
	cmpq	$4096, g_chunk+88(%rip)
	ja	.LK_515
.LK_364:
	testq	%rbp, %rbp
	je	.LK_326
.LK_362:
	movl	96(%rsp), %ebx
	testl	%ebx, %ebx
	jle	.LK_354
.LK_361:
	movd	100(%rsp), %xmm1
	movd	%ebx, %xmm0
	punpckldq	%xmm1, %xmm0
	movd	%xmm1, %r12d
	movq	%xmm0, (%rsp)
.LK_363:
	testl	%r12d, %r12d
	jle	.LK_354
	movl	g_chunk+64(%rip), %ebx
	testl	%ebx, %ebx
	jne	.LK_366
	movl	g_next_id(%rip), %ebx
	leal	1(%rbx), %eax
	movl	%ebx, g_chunk+64(%rip)
	movl	%eax, g_next_id(%rip)
.LK_366:
	cmpb	$84, g_chunk+4(%rip)
	je	.LK_516
	testl	%ebx, %ebx
	movl	$g_images, %eax
	movl	$-1, %edx
	setne	%cl
	.p2align 4
	.p2align 3
.LK_372:
	cmpl	%ebx, (%rax)
	jne	.LK_382
	testb	%cl, %cl
	jne	.LK_380
.LK_382:
	cmpl	$-1, %edx
	jne	.LK_371
	cmpq	$0, 16(%rax)
	cmove	%r8d, %edx
.LK_371:
	addl	$1, %r8d
	addq	$24, %rax
	cmpl	$16, %r8d
	jne	.LK_372
.LK_369:
	xorl	%eax, %eax
	testl	%edx, %edx
	cmovns	%edx, %eax
	cltq
	leaq	(%rax,%rax,2), %r12
	salq	$3, %r12
	leaq	g_images(%r12), %r13
	movq	16(%r13), %rdi
	call	free
	movq	(%rsp), %rax
	movl	%ebx, g_images(%r12)
	movq	%rax, g_images+4(%r12)
	movq	%rbp, 16(%r13)
.LK_368:
	movl	g_chunk+60(%rip), %edx
	movl	g_chunk+68(%rip), %esi
	movl	$.LK_C5, %ecx
	movl	%ebx, %edi
	jmp	.LK_472
.LK_255:
	movl	%eax, %ecx
	jmp	.LK_254
.LK_257:
	movl	%eax, %r14d
	jmp	.LK_254
.LK_258:
	movl	%eax, %r10d
	jmp	.LK_254
.LK_275:
	movl	%eax, 24(%rsp)
	jmp	.LK_254
.LK_268:
	movl	%eax, 48(%rsp)
	jmp	.LK_254
.LK_269:
	movl	%eax, 80(%rsp)
	jmp	.LK_254
.LK_270:
	movzbl	2(%rbp), %eax
	movb	%al, 8(%rsp)
	jmp	.LK_254
.LK_271:
	movl	%eax, 36(%rsp)
	jmp	.LK_254
.LK_272:
	movzbl	2(%rbp), %r9d
	jmp	.LK_254
.LK_273:
	movl	%eax, 40(%rsp)
	jmp	.LK_254
.LK_274:
	movl	%eax, 44(%rsp)
	jmp	.LK_254
.LK_259:
	movl	%eax, 52(%rsp)
	jmp	.LK_254
.LK_260:
	movl	%eax, 72(%rsp)
	jmp	.LK_254
.LK_261:
	movzbl	2(%rbp), %eax
	movb	%al, 87(%rsp)
	jmp	.LK_254
.LK_262:
	movl	%eax, 76(%rsp)
	jmp	.LK_254
.LK_263:
	movl	%eax, 32(%rsp)
	jmp	.LK_254
.LK_264:
	movl	%eax, 16(%rsp)
	jmp	.LK_254
.LK_265:
	movl	%eax, %r11d
	jmp	.LK_254
.LK_266:
	movl	%eax, %r8d
	jmp	.LK_254
.LK_521:
	addq	$64, %rbx
	cmpq	%rbx, %rbp
	je	.LK_293
	cmpl	$0, (%rbx)
	je	.LK_289
.LK_291:
	cmpb	$67, %r12b
	jne	.LK_296
	movl	term+48(%rip), %edi
	movl	24(%rbx), %eax
	cmpl	%edi, %eax
	jg	.LK_479
.LK_297:
	addl	48(%rbx), %eax
	cmpl	%edi, %eax
	jle	.LK_477
	movl	term+52(%rip), %edi
	movl	28(%rbx), %eax
	cmpl	%eax, %edi
	jl	.LK_479
	addl	52(%rbx), %eax
	cmpl	%eax, %edi
	jl	.LK_295
.LK_477:
	addq	$64, %rbx
	cmpq	$g_placements+8192, %rbx
	je	.LK_293
.LK_458:
	movl	(%rbx), %r11d
	testl	%r11d, %r11d
	je	.LK_289
	movl	term+48(%rip), %edi
	movl	24(%rbx), %eax
	cmpl	%edi, %eax
	jle	.LK_297
.LK_479:
	addq	$64, %rbx
	cmpq	%rbx, %rbp
	jne	.LK_458
	jmp	.LK_293
	.p2align 4,,10
	.p2align 3
.LK_296:
	cmpb	$88, %r12b
	je	.LK_445
	jmp	.LK_301
	.p2align 4,,10
	.p2align 3
.LK_481:
	addq	$64, %rbx
	cmpq	%rbx, %rbp
	je	.LK_293
	movl	(%rbx), %r9d
	testl	%r9d, %r9d
	je	.LK_289
.LK_445:
	movl	24(%rbx), %eax
	cmpl	%r10d, %eax
	jg	.LK_481
	addl	48(%rbx), %eax
	cmpl	%r10d, %eax
	jle	.LK_481
.LK_295:
	movq	16(%rbx), %rsi
	testq	%rsi, %rsi
	je	.LK_306
	testb	%dl, %dl
	je	.LK_306
	movq	24(%rsp), %rdi
	movb	%dl, 16(%rsp)
	movl	%r10d, 8(%rsp)
	movl	%ecx, (%rsp)
	call	XFreePixmap
	movzbl	16(%rsp), %edx
	movl	8(%rsp), %r10d
	movl	(%rsp), %ecx
.LK_306:
	movl	$0, (%rbx)
	movl	$1, %esi
	movq	$0, 16(%rbx)
	jmp	.LK_289
	.p2align 4,,10
	.p2align 3
.LK_292:
	testl	%r13d, %r13d
	je	.LK_295
	cmpl	%r13d, 8(%rbx)
	jne	.LK_475
	jmp	.LK_295
.LK_301:
	cmpb	$89, %r12b
	jne	.LK_303
.LK_446:
	movl	28(%rbx), %eax
	cmpl	%r14d, %eax
	jg	.LK_483
	addl	52(%rbx), %eax
	cmpl	%r14d, %eax
	jg	.LK_295
.LK_483:
	addq	$64, %rbx
	cmpq	$g_placements+8192, %rbx
	je	.LK_293
	movl	(%rbx), %r8d
	testl	%r8d, %r8d
	jne	.LK_446
	jmp	.LK_289
.LK_502:
	movl	$g_images, %eax
	xorl	%edx, %edx
	.p2align 4
	.p2align 3
.LK_309:
	cmpq	$0, 16(%rax)
	je	.LK_308
	cmpl	%r13d, (%rax)
	je	.LK_517
.LK_308:
	addl	$1, %edx
	addq	$24, %rax
	cmpl	$16, %edx
	jne	.LK_309
	movl	16(%rsp), %edx
	movl	$.LK_C6, %ecx
	movl	%r11d, %esi
	movl	%r13d, %edi
	jmp	.LK_472
.LK_500:
	movl	16(%rsp), %edx
	movl	$.LK_C5, %ecx
	movl	%r11d, %esi
	movl	%r13d, %edi
	jmp	.LK_472
.LK_517:
	movslq	%edx, %rdx
	movl	%r11d, %esi
	leaq	(%rdx,%rdx,2), %rax
	movl	%r10d, %edx
	leaq	g_images(,%rax,8), %rdi
	movl	24(%rsp), %eax
	pushq	%rax
	pushq	%rcx
	movl	48(%rsp), %eax
	movl	%r14d, %ecx
	pushq	%rax
	movl	60(%rsp), %eax
	pushq	%rax
	movl	72(%rsp), %eax
	pushq	%rax
	movl	84(%rsp), %eax
	pushq	%rax
	movl	96(%rsp), %r9d
	movl	100(%rsp), %r8d
	movl	%r11d, 48(%rsp)
	call	place_image
	movl	64(%rsp), %edx
	movl	48(%rsp), %esi
	movl	%r13d, %edi
	movl	$.LK_C5, %ecx
	addq	$4408, %rsp
	jmp	.LK_473
.LK_506:
	testb	%dl, %dl
	je	.LK_357
	testb	%cl, %cl
	je	.LK_357
	movslq	%ebx, %rax
	movslq	%r12d, %rdx
	imulq	%rdx, %rax
	salq	$2, %rax
	cmpq	%rax, %r9
	jb	.LK_357
	movq	%r14, %rbp
	cmpq	$4096, %r13
	jbe	.LK_363
	movl	%r8d, (%rsp)
.LK_471:
	movq	g_chunk+72(%rip), %rdi
	call	free
	movl	(%rsp), %r8d
	movq	$0, g_chunk+72(%rip)
	movq	$0, g_chunk+88(%rip)
	jmp	.LK_362
.LK_281:
	movl	$g_images+16, %ebx
	movl	$g_images+400, %ebp
	.p2align 4
	.p2align 3
.LK_282:
	movq	(%rbx), %rdi
	addq	$24, %rbx
	call	free
	movq	$0, -24(%rbx)
	movl	$0, -40(%rbx)
	cmpq	%rbx, %rbp
	jne	.LK_282
	jmp	.LK_283
.LK_284:
	movl	%r13d, %ebp
	movq	%rdx, (%rsp)
	movl	%r12d, %r13d
	movl	$g_images, %ebx
	movl	%ecx, 8(%rsp)
	movl	%r11d, %r15d
	movl	%r10d, %r12d
	jmp	.LK_287
	.p2align 5
	.p2align 4,,10
	.p2align 3
.LK_286:
	addq	$24, %rbx
	cmpq	$g_images+384, %rbx
	je	.LK_518
.LK_287:
	movq	16(%rbx), %rdi
	testq	%rdi, %rdi
	je	.LK_286
	cmpl	%ebp, (%rbx)
	jne	.LK_286
	call	free
	movq	$0, 16(%rbx)
	movl	$0, (%rbx)
	jmp	.LK_286
.LK_518:
	movl	%r12d, %r10d
	movq	(%rsp), %rdx
	movl	%r13d, %r12d
	movl	8(%rsp), %ecx
	movl	%r15d, %r11d
	movl	%ebp, %r13d
	jmp	.LK_288
.LK_505:
	cmpq	$7, %r9
	jbe	.LK_491
	xorl	%esi, %esi
	movl	$8, %edx
	movq	%r14, %rdi
	movq	%r9, 8(%rsp)
	movl	%r8d, (%rsp)
	call	png_sig_cmp
	movl	(%rsp), %r8d
	movq	8(%rsp), %r9
	testl	%eax, %eax
	jne	.LK_491
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	xorl	%esi, %esi
	movl	$.LK_C8, %edi
	movq	%r9, 8(%rsp)
	movl	%r8d, (%rsp)
	call	png_create_read_struct
	movl	(%rsp), %r8d
	movq	8(%rsp), %r9
	testq	%rax, %rax
	movq	%rax, 112(%rsp)
	movq	%rax, %rdi
	je	.LK_491
	movq	%r9, 8(%rsp)
	movl	%r8d, (%rsp)
	call	png_create_info_struct
	movl	(%rsp), %r8d
	movq	8(%rsp), %r9
	testq	%rax, %rax
	movq	%rax, %rbx
	je	.LK_519
	movq	112(%rsp), %rdi
	movl	$8, %esi
	movl	%r8d, (%rsp)
	movq	%r9, 264(%rsp)
	movq	%r14, 256(%rsp)
	movq	$8, 272(%rsp)
	call	png_set_sig_bytes
	movq	112(%rsp), %rdi
	movl	$png_read_cb, %edx
	leaq	256(%rsp), %rsi
	call	png_set_read_fn
	movq	112(%rsp), %rdi
	leaq	100(%rsp), %rcx
	movq	%rbx, %rsi
	leaq	96(%rsp), %rdx
	call	decode_png_common
	movq	%r14, %rdi
	movq	%rax, %rbp
	call	free
	movl	(%rsp), %r8d
	jmp	.LK_335
.LK_516:
	movq	(%rsp), %rax
	movl	%ebx, 256(%rsp)
	leaq	256(%rsp), %rdi
	movq	%rbp, 272(%rsp)
	movl	g_chunk+32(%rip), %r9d
	movq	%rax, 260(%rsp)
	movl	g_chunk+56(%rip), %eax
	movl	g_chunk+28(%rip), %r8d
	movl	g_chunk+24(%rip), %ecx
	movl	g_chunk+20(%rip), %edx
	movl	g_chunk+68(%rip), %esi
	pushq	%rax
	movl	g_chunk+52(%rip), %eax
	pushq	%rax
	movl	g_chunk+48(%rip), %eax
	pushq	%rax
	movl	g_chunk+44(%rip), %eax
	pushq	%rax
	movl	g_chunk+40(%rip), %eax
	pushq	%rax
	movl	g_chunk+36(%rip), %eax
	pushq	%rax
	call	place_image
	addq	$48, %rsp
	movq	%rbp, %rdi
	call	free
	xorl	%edi, %edi
	call	malloc_trim
	movl	g_chunk+64(%rip), %ebx
	jmp	.LK_368
.LK_507:
	movslq	%ebx, %rax
	imulq	%r12, %rax
	leaq	(%rax,%rax,2), %rdx
	cmpq	%rdx, %r9
	jb	.LK_357
	leaq	0(,%rax,4), %r12
	movl	%r8d, (%rsp)
	movq	%r12, %rdi
	call	malloc
	movq	%rax, %rbp
	testq	%rax, %rax
	je	.LK_357
	movl	(%rsp), %r8d
	movq	%r14, %rdx
	leaq	(%r12,%rax), %rcx
.LK_360:
	movzwl	(%rdx), %esi
	movb	$-1, 3(%rax)
	addq	$4, %rax
	addq	$3, %rdx
	movw	%si, -4(%rax)
	movzbl	-1(%rdx), %esi
	movb	%sil, -2(%rax)
	cmpq	%rax, %rcx
	jne	.LK_360
	movq	%r14, %rdi
	movl	%r8d, (%rsp)
	call	free
	cmpq	$4096, %r13
	movl	(%rsp), %r8d
	jbe	.LK_361
	jmp	.LK_471
.LK_511:
	movq	g_chunk+72(%rip), %rdi
	call	free
	movq	$0, g_chunk+72(%rip)
	movq	$0, g_chunk+88(%rip)
	jmp	.LK_349
.LK_380:
	movl	%r8d, %edx
	jmp	.LK_369
.LK_513:
	leaq	104(%rsp), %rdi
	xorl	%edx, %edx
	xorl	%esi, %esi
	call	png_destroy_read_struct
.LK_485:
	movq	%rbx, %rdi
	call	fclose
	cmpb	$116, g_chunk+5(%rip)
	jne	.LK_494
.LK_328:
	movq	%r13, %rdi
	call	unlink
	cmpq	$4096, g_chunk+88(%rip)
	jbe	.LK_326
	jmp	.LK_470
	.p2align 4,,10
	.p2align 3
.LK_510:
	movq	%r13, %rdi
	call	unlink
	jmp	.LK_342
.LK_340:
	movq	%rdx, %rdi
	movl	%r8d, 16(%rsp)
	movq	%rdx, 8(%rsp)
	call	malloc
	movq	8(%rsp), %rdx
	movl	16(%rsp), %r8d
	testq	%rax, %rax
	movq	%rax, %r14
	je	.LK_487
	movq	%r15, %rcx
	movl	$1, %esi
	movq	%rax, %rdi
	movl	%r8d, 16(%rsp)
	call	fread
	movq	%r15, %rdi
	movq	%rax, 8(%rsp)
	call	fclose
	movq	8(%rsp), %r9
	movl	16(%rsp), %r8d
	cmpb	$116, g_chunk+5(%rip)
	je	.LK_520
.LK_345:
	testq	%r9, %r9
	jne	.LK_347
	jmp	.LK_346
.LK_520:
	movq	%r13, %rdi
	movq	%r9, 16(%rsp)
	movl	%r8d, 8(%rsp)
	call	unlink
	movq	16(%rsp), %r9
	movl	8(%rsp), %r8d
	jmp	.LK_345
.LK_515:
	movq	g_chunk+72(%rip), %rdi
	movl	%r8d, (%rsp)
	call	free
	movl	(%rsp), %r8d
	movq	$0, g_chunk+72(%rip)
	movq	$0, g_chunk+88(%rip)
	jmp	.LK_364
.LK_514:
	movq	%r13, %rdi
	call	unlink
	movl	(%rsp), %r8d
	jmp	.LK_335
.LK_512:
	cmpb	$116, g_chunk+5(%rip)
	jne	.LK_494
	jmp	.LK_328
.LK_519:
	xorl	%edx, %edx
	xorl	%esi, %esi
	leaq	112(%rsp), %rdi
	call	png_destroy_read_struct
	movq	%r14, %rdi
	call	free
	cmpq	$4096, g_chunk+88(%rip)
	jbe	.LK_326
	jmp	.LK_470
.LK_303:
	cmpb	$90, %r12b
	jne	.LK_521
	.p2align 4
	.p2align 3
.LK_305:
	cmpl	%ecx, 56(%rbx)
	je	.LK_295
	addq	$64, %rbx
	cmpq	%rbx, %rbp
	je	.LK_293
	movl	(%rbx), %edi
	testl	%edi, %edi
	jne	.LK_305
	jmp	.LK_289
.LK_503:
	xorl	%eax, %eax
	movl	%eax, g_chunk(%rip)
	jmp	.LK_244
	.size	kitty_handle, .-kitty_handle
	.section	.rodata.tbl.0,"a"
	.align 32
	.type	tbl.0, @object
	.size	tbl.0, 256
tbl.0:
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	">"
	.string	""
	.string	""
	.string	"?456789:;<="
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	"\001\002\003\004\005\006\007\b\t\n\013\f\r\016\017\020\021\022\023\024\025\026\027\030\031"
	.string	""
	.string	""
	.string	""
	.string	""
	.string	""
	.string	"\032\033\034\035\036\037 !\"#$%&'()*+,-./0123"
	.zero	132
	.section	.bss.g_chunk,"aw",@nobits
	.align 32
	.type	g_chunk, @object
	.size	g_chunk, 96
g_chunk:
	.zero	96
	.section	.data.g_next_id,"aw"
	.align 4
	.type	g_next_id, @object
	.size	g_next_id, 4
g_next_id:
	.long	1
	.section	.bss.g_placements,"aw",@nobits
	.align 32
	.type	g_placements, @object
	.size	g_placements, 8192
g_placements:
	.zero	8192
	.section	.bss.g_images,"aw",@nobits
	.align 32
	.type	g_images, @object
	.size	g_images, 384
g_images:
	.zero	384
	.section	.rodata.cst4,"aM",@progbits,4
	.align 4
.LK_C0:
	.value	4
	.value	0
