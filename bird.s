// X-E5 1.12 "bird mode": drive follows the custom setting.
//
// A custom setting counts as a bird setting when it was saved with SHUTTER TYPE = ES
// and PRE-SHOT = ON. Entering one switches drive to CH; leaving one while drive is
// still CH switches drive to single. Every other custom setting behaves as stock.
// Nothing new is stored: the decision reads the custom setting's own fields.
//
// Two hooks, both in the UI task:
//   select_hook  0x3011040 apply_setting(id, ui_value), only for CUSTOM_SET_CALL (226):
//                Q menu / menu / SELECT CUSTOM SETTING.
//   recall_hook  0x2f781a4, after the Fn action RECALL CUSTOM 1 SETTING toggled its
//                temporary-C1 flag (both directions meet there).
.macro CALL a
    movz w16, #(\a & 0xffff)
    movk w16, #(\a >> 16), lsl #16
    blr  x16
.endm
.macro GETS id                          // w0 = stored value of a setting, current slot
    mov  w0, #\id
    mov  w1, #0
    CALL 0x11f37a0
.endm
.macro SETS id, v                       // stock setter, live settings
    mov  w0, #\id
    mov  w1, #\v
    mov  w2, #0
    CALL 0x11f3778
.endm
.text
.align 2
select_hook:                            // must stay first: offset 0
    cmp  w0, #226
    b.eq 1f
apply:                                  // stock apply_setting
    stp  x29, x30, [sp, #-0x90]!        // displaced first instruction
    movz w16, #0x1044
    movk w16, #0x301, lsl #16
    br   x16
1:  stp  x29, x30, [sp, #-0x30]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    str  x21, [sp, #0x20]
    mov  w19, w0
    mov  w20, w1
    bl   bird_now
    mov  w21, w0
    mov  w0, w19
    mov  w1, w20
    bl   apply                          // stock selection, complete
    mov  w19, w0
    mov  w0, w21
    bl   follow
    mov  w0, w19
    ldr  x21, [sp, #0x20]
    ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x30
    ret

    .p2align 8
recall_hook:                            // offset 0x100; replaces "bl 0x142d624"
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    movz w0, #0x5a84                    // 0x2a85a84: temporary C1 active
    movk w0, #0x2a8, lsl #16
    ldr  w0, [x0]
    cmp  w0, #1
    mov  w0, #0                         // leaving: the setting just left is C1
    b.ne 1f
    GETS 226                            // entering: it is the selected one, 7 = none
    cmp  w0, #6
    b.ls 1f
    mov  w0, #0
    b    2f
1:  bl   bird_slot
2:  bl   follow
    ldp  x29, x30, [sp], #0x10
    movz w16, #0xd624                   // the displaced call, result to the caller
    movk w16, #0x142, lsl #16
    br   x16

follow:                                 // w0 = 1 if the setting just left was a bird setting
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    mov  w19, w0
    GETS 0xb4c                          // DRV_MENU: 0 single, 1 CH, 4 CL, 13 movie
    mov  w20, w0
    bl   bird_now
    cbz  w0, 3f
    cmp  w20, #1                        // already CH
    b.eq 4f
    cmp  w20, #13                       // never leave movie mode
    b.eq 4f
    // what the DRIVE menu does for CH, minus the step that cancels a temporary recall
    SETS 0xb4c, 1
    mov  w0, #1
    CALL 0x1427d94
    mov  w0, #0xb30                     // CONTINUOUS = 1
    mov  w1, #1
    CALL 0x14337c0
    GETS 0xb40                          // remembered CH speed
    mov  w1, w0
    mov  w0, #0xb40
    mov  w2, #1                         // stored -> UI value
    mov  w3, #0
    CALL 0x11f5c18
    mov  w1, w0
    mov  w0, #0xb40
    bl   apply_plain
    b    4f
3:  cbz  w19, 4f
    cmp  w20, #1                        // only undo CH
    b.ne 4f
    // what the DRIVE menu does for STILL IMAGE
    SETS 0xb4c, 0
    mov  w0, #0xd39                     // CONTINUOUS_CROP off
    mov  w1, #2
    mov  w2, #0                         // UI -> stored value
    mov  w3, #1
    CALL 0x11f5c18
    mov  w1, w0
    mov  w0, #0xd39
    mov  w2, #0
    CALL 0x11f3778
    mov  w0, #0xb36
    mov  w1, #0
    bl   apply_plain
4:  ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

apply_plain:                            // apply_setting(w0, w1) with its extra parameter = 0
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    movz w19, #0xafac                   // 0x2a2afac, read by apply_setting at 0x30110b0
    movk w19, #0x2a2, lsl #16
    ldr  w20, [x19]
    str  wzr, [x19]
    bl   apply
    str  w20, [x19]
    ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

bird_now:                               // 1 if the custom setting in effect is a bird setting
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    CALL 0x1440a5c                      // slot in effect, 7 = none
    ldp  x29, x30, [sp], #0x10
    cmp  w0, #6
    b.ls bird_slot
    mov  w0, #0
    ret
bird_slot:                              // w0 = slot 0..6
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    str  x19, [sp, #0x10]
    mov  w19, w0
    mov  w3, w0
    mov  w0, #0x9ae                     // PRE_SHOOT
    mov  w1, #0
    mov  w2, #0
    mov  w4, #0
    CALL 0x13b0580                      // GET(id, bank, defaults, slot, alt)
    cmp  w0, #1
    b.ne 5f
    mov  w3, w19
    mov  w0, #0xaa2                     // SHUTTER_TYPE, 1 = ES
    mov  w1, #0
    mov  w2, #0
    mov  w4, #0
    CALL 0x13b0580
    cmp  w0, #1
5:  cset w0, eq
    ldr  x19, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret
