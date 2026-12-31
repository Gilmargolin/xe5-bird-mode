// Bird mode without a card, X-E5 1.12. Runs once at every start, right after the firmware has loaded its recording
// app (0x2d80000..0x437a000): puts our words in place (bird mode: two). Changes nothing unless all of them are stock.
// From entry.S (hook_module, apply) of FUREZ by teiermobi, GPL-2.0:
// https://github.com/teiermobi/openfugaku-tools/tree/xe5-112-interface-install/research/xe5-112-interface
// Replaces "ret" at 0x15b6a74; x0 = the firmware's result, kept.
.ifndef WORDS
.equ WORDS, 2
.endif
.text
.align 2
hook_module:
    adr x9,words
    mov w10,#WORDS
    mov x11,x9
    mov w12,w10
5:  ldp w13,w14,[x11],#8
    ldr w15,[x13]
    cmp w14,w15
    b.ne 7f
    add x11,x11,#4
    subs w12,w12,#1
    b.ne 5b
6:  ldr w13,[x9],#8
    ldr w14,[x9],#4
    str w14,[x13]
    dc  cvau,x13
    subs w10,w10,#1
    b.ne 6b
    dsb ish
    ic  ialluis
    dsb ish
    isb
7:  ret
.align 4
words:                      // address, stock word, new word: filled in by build.py
    .space 12*WORDS
