// X-E5 1.12 dials, next to bird mode (bird.s, unchanged). Everything runs in the UI task except get_hook.
// All of it is chosen in the camera's own menu; with nothing chosen the dials are as on stock.
//
//   COMMAND DIAL SETTING    two more functions for the four places of the front dial and for the rear dial:
//     AUTO-ISO              the dial goes through AUTO1, AUTO2, AUTO3, round and round. From a fixed ISO: the last AUTO.
//     CUSTOM CHANGE         a turn opens the camera's own SELECT CUSTOM SETTING list, more turns move in it.
//                           Only a press of the dial (or OK) sets what is marked. BACK or half press: nothing changes.
//   EXPOSURE DIAL           (new row of BUTTON/DIAL SETTING) EXPOSURE COMPENSATION as on stock, or
//     ISO                   19 fixed values, -3 = 125 .. +3 = 12800 ("isos"), C = the last AUTO. Exposure compensation is then
//                           on a command dial as with the dial at C.
//   Quick Menu              front dial changes the value, rear dial moves: four table entries (build.py).
//
// The ISO is what was set last, by either dial, a menu or a custom setting. The exposure dial takes the camera's own way: its
// event, its question whether a change is allowed now and its request, answered and made for the ISO instead of the
// compensation. The question is the one for a command dial that is set to ISO, so both dials work at the same times. A turn that
// comes when it is not allowed (half press), in the menu or in playback is sent again by the camera itself afterwards.
//
// Stored: AUTO-ISO as the camera's ISO, CUSTOM CHANGE as its FILM SIMULATION, both with a flag in setting 41, which
// this camera does not use (second display of other models; FUREZ keeps its choices there, marked 0xa0). So without this
// program every setting is one that the camera knows. SET-UP RESET and INITIALIZE clear them (reset_hook).
.macro CALL a
    movz w16, #(\a & 0xffff)
    movk w16, #(\a >> 16), lsl #16
    blr  x16
.endm
.macro ADDR r, a
    movz \r, #(\a & 0xffff)
    movk \r, #(\a >> 16), lsl #16
.endm
.equ POS_C, 19
.equ FLAGS, 41                          // 0x40 = ours; bit 0..3 front dial 1..4, 4 rear dial, 5 exposure dial = ISO
.equ UI_ISO, 3                          // functions of a command dial in the menu
.equ UI_FILM, 4
.equ UI_AUTO, 7                         // ours
.equ UI_CUSTOM, 8
.equ NO_NAME, 0x20
.equ TEXT0, 0xe6df80+(0x13a0-0x1379)*66 // free places of the camera's text table, 32 characters each: 0x13a0..
.equ TEXTS, 5
.equ TEXT_LAST, TEXT0+(TEXTS-1)*66
.equ AUTO1, 0x25                        // UI values of ISO: 0x25..0x27 = AUTO1..3, 0x0d = 125, 0x0e = 160 .. 0x21 = 12800
.equ LIST, 131                          // 1.3.0 kept a list in settings 131..134, second display as setting 41: a reset clears them too
.text
.align 2
apply_hook:                             // replaces the first instruction of apply_setting(id, ui) 0x3011040
    stp  x29, x30, [sp, #-0x30]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    str  x21, [sp, #0x20]
    mov  w19, w0
    mov  w20, w1
    movz w9, #0x9ca                     // ISO
    cmp  w0, w9
    b.ne 1f
    ADDR w10, 0x2a2afac                 // asked for by a command dial (0x56)?
    ldr  w10, [x10]
    cmp  w10, #0x56
    b.ne 1f
    bl   front_iso
    mov  w20, w0
1:  mov  w0, w19
    mov  w1, w20
    bl   menu_set
    tbnz w0, #31, 5f                    // the exposure dial's own setting: done
    mov  w20, w0
    cmp  w19, #226                      // a custom setting, moved to in the camera's list of them:
    b.ne 3f
    bl   custom_list
    cbz  w0, 3f
    adr  x9, chosen                     // remember it, the click sets it
    str  w20, [x9]
    b    5f
3:  mov  w0, w19
    mov  w1, w20
    mov  w21, w20
    bl   stock_apply
    mov  w20, w0
    movz w9, #0x9ca                     // an ISO or a custom setting
    cmp  w19, w9
    b.eq 2f
    cmp  w19, #226
    b.ne 4f
    mov  w21, #0
2:  mov  w0, w21
    bl   iso_was_set
4:  mov  w0, w20
    b    6f
5:  mov  w0, #0
6:  ldp  x19, x20, [sp, #0x10]
    ldr  x21, [sp, #0x20]
    ldp  x29, x30, [sp], #0x30
    ret
stock_apply:                            // bird mode's select_hook, which continues in the firmware
    ADDR w16, 0xf2d000
    br   x16

movie:                                  // w0 = 1 in movie mode
    ADDR w9, 0x2a828d4
    ldr  w0, [x9]
    cmp  w0, #0
    cset w0, ne
    ret

front_iso:                              // w20 = the value the firmware wants next -> w0 = the value to set
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    bl   dial_special
    cmp  w0, #UI_AUTO
    b.ne 7f                             // plain ISO: as on stock
    bl   movie
    cbnz w0, 9f
    sub  w9, w20, #AUTO1
    cmp  w9, #2
    b.ls 7f                             // AUTO1..3: fine
    bl   iso_now
    cmp  w0, #AUTO1
    b.eq 5f                             // past AUTO1
    cmp  w0, #(AUTO1+2)
    b.eq 6f                             // past AUTO3
    bl   last_auto                      // from a fixed ISO
    b    8f
5:  mov  w0, #(AUTO1+2)
    b    8f
6:  mov  w0, #AUTO1
    b    8f
9:  bl   iso_now                        // movie mode has one AUTO
    sub  w9, w0, #AUTO1
    cmp  w9, #2
    b.ls 8f
    bl   last_auto
    b    8f
7:  mov  w0, w20
8:  ldp  x29, x30, [sp], #0x10
    ret

// The two functions that the camera does not have.
flags:                                  // w0 = our flags, 0 = none
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    movz w0, #FLAGS
    mov  w1, #0
    CALL 0x11f37a0
    and  w9, w0, #0xc0
    cmp  w9, #0x40
    and  w0, w0, #0x3f
    csel w0, w0, wzr, eq
    ldp  x29, x30, [sp], #0x10
    ret

set_flag:                               // w0 = bit, w1 = 0 or 1
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    mov  w9, #1
    lsl  w19, w9, w0
    cmp  w1, #0
    csel w20, w19, wzr, ne
    bl   flags
    bic  w1, w0, w19
    orr  w1, w1, w20
    cmp  w1, #0
    orr  w1, w1, #0x40
    csel w1, w1, wzr, ne                // nothing chosen: the camera's own value, 0
    movz w0, #FLAGS
    mov  w2, #0
    CALL 0x11f3778
    ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

slot_of:                                // w0 = setting -> 0..3 front dial 1..4, 4 rear dial, -1 none. Changes w9, w10
    movz w9, #0x5bf
    sub  w9, w0, w9
    mov  w0, #0
    cbz  w9, 1f
    mov  w0, #1
    cmp  w9, #5
    b.eq 1f
    mov  w0, #2
    cmp  w9, #10
    b.eq 1f
    mov  w0, #3
    cmp  w9, #15
    b.eq 1f
    mov  w0, #4
    cmp  w9, #28
    b.eq 1f
    mov  w0, #-1
1:  ret

special:                                // w0 = 0..4 -> UI_AUTO, UI_CUSTOM or 0 = a function of the camera
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    str  x19, [sp, #0x10]
    mov  w19, w0
    bl   flags
    lsr  w0, w0, w19
    tbz  w0, #0, 1f
    adr  x9, slots
    ldrh w0, [x9, w19, uxtw #1]
    mov  w1, #0
    CALL 0x11f37a0
    mov  w1, w0
    mov  w0, w19
    bl   ours
    b    2f
1:  mov  w0, #0
2:  ldr  x19, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

ours:                                   // w0 = 0..4, w1 = stored value of a flagged place -> as special
    and  w9, w0, #3                     // rear dial: as place 1
    mov  w10, #7
    mul  w9, w9, w10
    lsr  w1, w1, w9
    mov  w0, #UI_AUTO
    cmp  w1, #8
    b.eq 1f
    mov  w0, #UI_CUSTOM
    cmp  w1, #0x10
    b.eq 1f
    mov  w0, #0
1:  ret

dial_special:                           // function of the command dial whose key is being handled, as special; 0 = none
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    ADDR w9, 0x2a0fe58
    ldrb w9, [x9]
    mov  w0, #4
    sub  w10, w9, #38
    cmp  w10, #1
    b.ls 1f                             // rear dial
    mov  w0, #0
    sub  w10, w9, #70
    cmp  w10, #1
    b.hi 2f
    CALL 0x11faf8c                      // front dial: the place that is active, 0..3
    and  w0, w0, #3
1:  bl   special
2:  ldp  x29, x30, [sp], #0x10
    ret

reset_hook:                             // replaces "bl 0x11f3778" at 0x300ba64: SET-UP RESET and INITIALIZE set the rear dial's
    stp  x29, x30, [sp, #-0x20]!        // function back, one setting after the other. Ours are not in the camera's list
    mov  x29, sp
    str  x19, [sp, #0x10]
    CALL 0x11f3778
    adr  x19, ours_too
1:  ldrh w0, [x19], #2
    cbz  w0, 2f
    ADDR w1, 0x1affffff                 // = as delivered
    mov  w2, #0
    CALL 0x11f3778
    b    1b
2:  ldr  x19, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

menu_set:                               // setting w0 becomes w1 (value of the menu) -> value for the camera, -1 = done
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    mov  w19, w1
    movz w9, #FLAGS
    cmp  w0, w9
    b.eq 3f
    bl   slot_of
    tbnz w0, #31, 2f
    sub  w20, w19, #UI_AUTO
    cmp  w20, #1
    cset w1, ls
    bl   set_flag
    add  w9, w20, #UI_ISO               // AUTO-ISO is stored as ISO, CUSTOM CHANGE as film simulation
    cmp  w20, #1
    csel w19, w9, w19, ls
2:  mov  w0, w19
    b    4f
3:  mov  w0, #5
    mov  w1, w19
    bl   set_flag
    mov  w0, #-1
4:  ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

convert_hook:                           // replaces the first instruction of convert(id, value, from, to) 0x13f27e0
    stp  x29, x30, [sp, #-0x40]!        // 0 = value of the menu, 1 = stored
    mov  x29, sp
    stp  x0, x1, [sp, #0x10]
    stp  x2, x3, [sp, #0x20]
    str  x19, [sp, #0x30]
    ADDR w9, TEXT_LAST
    ldrh w9, [x9]
    cbnz w9, 1f
    bl   texts
    ldr  w0, [sp, #0x10]
1:  movz w9, #FLAGS
    cmp  w0, w9
    b.eq 5f
    bl   slot_of
    tbnz w0, #31, 9f
    mov  w19, w0
    ldr  w2, [sp, #0x20]
    ldr  w3, [sp, #0x28]
    ldr  w1, [sp, #0x18]
    cbnz w2, 3f
    sub  w9, w1, #UI_AUTO               // ours -> what is stored for it
    cmp  w9, #1
    b.hi 9f
    add  w9, w9, #UI_ISO
    str  w9, [sp, #0x18]
    b    9f
3:  cmp  w2, #1
    b.ne 9f
    cbnz w3, 9f
    bl   flags
    lsr  w0, w0, w19
    tbz  w0, #0, 9f
    mov  w0, w19
    ldr  w1, [sp, #0x18]
    bl   ours
    cbz  w0, 9f
    b    8f
5:  ldr  w2, [sp, #0x20]                // the exposure dial's setting: 0 = compensation, 1 = ISO
    ldr  w3, [sp, #0x28]
    cmp  w2, #1
    b.ne 9f
    cbnz w3, 9f
    bl   flags
    ubfx w0, w0, #5, #1
8:  ldr  x19, [sp, #0x30]
    ldp  x29, x30, [sp], #0x40
    ret
9:  ldp  x0, x1, [sp, #0x10]
    ldp  x2, x3, [sp, #0x20]
    ldr  x19, [sp, #0x30]
    ldp  x29, x30, [sp], #0x40
    movz w4, #0x105a
    ADDR w16, 0x13f27e4
    br   x16

texts:                                  // ours, in place whenever the camera has loaded its own
    ADDR w10, TEXT0
    adr  x9, names
    mov  w11, #TEXTS
1:  mov  x12, x10
2:  ldrb w13, [x9], #1
    strh w13, [x12], #2
    cbnz w13, 2b
    add  x10, x10, #66
    subs w11, w11, #1
    b.ne 1b
    ret

iso_dial:                               // w0 = 1: the exposure dial sets the ISO
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    bl   flags
    ubfx w0, w0, #5, #1
    ldp  x29, x30, [sp], #0x10
    ret

usable_hook:                            // replaces the first instruction of 0x11fab88: w0 = place of a dial (setting) ->
    stp  x29, x30, [sp, #-0x20]!        // the function it has now, one bit. CUSTOM CHANGE would count as film simulation
    mov  x29, sp                        // there (mark beside the film, list of the front dial's functions): as the
    stp  x19, x20, [sp, #0x10]          // function without a name
    mov  w19, w0
    bl   slot_of
    tbnz w0, #31, 1f
    mov  w20, w0
    bl   special
    cmp  w0, #UI_CUSTOM
    b.ne 1f
    ADDR w9, 0x6946c8                   // the picture of that function, not used on this camera (SCENE, 0x740 in the
    ldr  w10, [x9, #8]                  // table at 0x68d2c8): the camera's own C1 (0x879) once the table is there
    ADDR w11, 0x7af800
    ldr  w12, [x9, #0x1398]
    cmp  w10, w11
    b.ne 2f
    ADDR w11, 0x9f92b0
    cmp  w12, w11
    b.ne 2f
    str  w12, [x9, #8]
2:  mov  w0, #NO_NAME
    and  w9, w20, #3
    mov  w10, #7
    mul  w9, w9, w10
    lsl  w0, w0, w9
    ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret
1:  mov  w0, w19
    ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    stp  x29, x30, [sp, #-0x40]!
    ADDR w16, 0x11fab8c
    br   x16

at_c:                                   // replaces "bl 0x142f55c" where the camera asks whether the dial is at C
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    bl   iso_dial
    cbnz w0, 1f
    ldp  x29, x30, [sp], #0x10
    ADDR w16, 0x142f55c
    br   x16
1:  movz w0, #0x3047                    // ISO dial: compensation is always on a command dial
    ldp  x29, x30, [sp], #0x10
    ret
at_c_menu:                              // the same for "bl 0x2dcf1c8" at 0x2dcf26c, which answers 1 for C
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    bl   iso_dial
    cbnz w0, 1f
    CALL 0x2dcf1c8
1:  ldp  x29, x30, [sp], #0x10
    ret

iso_now:                                // w0 = ISO of the current shooting mode, as UI value
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    ADDR w9, 0x29e5bc0                  // shooting mode
    ldr  w0, [x9]
    CALL 0x1440ca8                      // its row in the table of ISO settings
    ADDR w9, 0x1a2e9d0
    ldr  w0, [x9, w0, uxtw #2]
    cbz  w0, 1f
    mov  w1, #0
    CALL 0x11f37a0
    mov  w1, w0
    movz w0, #0x9b7
    mov  w2, #1                         // stored -> UI value
    mov  w3, #0
    CALL 0x11f5c18
1:  ldp  x29, x30, [sp], #0x10
    ret

last_auto:                              // w0 = the AUTO last used in this shooting mode, as UI value
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    ADDR w9, 0x29e5bc0
    ldr  w0, [x9]
    CALL 0x1441b80
    sub  w0, w0, #AUTO1
    cmp  w0, #2
    csel w0, w0, wzr, ls
    add  w0, w0, #AUTO1
    ldp  x29, x30, [sp], #0x10
    ret

// The exposure dial with ISO. The camera handles a turn in 0x2e5bae0: may the compensation be changed now? Then it asks for
// "compensation as the dial says" and carries that out. The two calls go to may and request.
may:                                    // replaces "bl 0x2f5e728" (w0 = 0x86) there and where the camera sends a turn again
    stp  x29, x30, [sp, #-0x10]!        // (0x142ff48). On stock the answer is no in manual exposure with a fixed ISO
    mov  x29, sp
    bl   iso_dial
    cbz  w0, 1f
    mov  w0, #0x63                      // busy (a video being recorded does not count)? E.g. 0.3 s after the shutter button was let
    CALL 0x1423b84                      // go: at the end the camera puts back all settings from before, a new ISO would be lost
    cbnz w0, 2f
    adr  x0, rear_key                   // could a command dial with ISO do something now? The camera asks this for its screen
    mov  w1, #8                         // ISO
    mov  w2, #0                         // only ask
    CALL 0x2f7a2f8
    ldp  x29, x30, [sp], #0x10
    ret
2:  mov  w0, wzr
    ldp  x29, x30, [sp], #0x10
    ret
1:  mov  w0, #0x86
    ldp  x29, x30, [sp], #0x10
    ADDR w16, 0x2f5e728
    br   x16

request:                                // replaces "bl 0x2f4c064" (w0 = 0x86) at 0x2e5bb00
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    bl   iso_dial
    cbz  w0, 3f
    ADDR w9, 0x2a0fe58                  // the key being handled: 0x3034 = +3 .. 0x303d = 0 .. 0x3046 = -3, 0x3047 = C
    ldr  w9, [x9]
    adr  x10, turned
    ldr  w11, [x10]
    cmp  w11, w9
    b.eq 4f
    mov  w11, #3                        // a new turn (see put_back)
    stp  w9, w11, [x10]
4:  sub  w9, w9, #3, lsl #12
    sub  w9, w9, #0x34
    cmp  w9, #POS_C
    b.hs 1f
    adr  x10, isos
    ldrb w0, [x10, w9, uxtw]
    b    2f
1:  bl   last_auto
2:  adr  x10, turned
    str  w0, [x10, #8]
    mov  w1, w0
    movz w0, #0x9ca
    mov  w2, #0
    CALL 0x2fdb738                      // ask for setting w0 = w1
    ldp  x29, x30, [sp], #0x10
    ret
3:  mov  w0, #0x86
    ldp  x29, x30, [sp], #0x10
    ADDR w16, 0x2f4c064
    br   x16

iso_was_set:                            // w0 = the ISO just set, 0 = a custom setting. It is the last one, so the place that the
    stp  x29, x30, [sp, #-0x20]!        // exposure dial has now is done with
    mov  x29, sp
    str  x19, [sp, #0x10]
    mov  w19, w0
    bl   iso_dial
    cbz  w0, 2f
    CALL 0x142f55c
    CALL 0x1403400
    adr  x9, turned
    ldr  w10, [x9, #8]
    stp  wzr, wzr, [x9, #8]
    cbz  w10, 2f
    cmp  w10, w19
    b.ne 2f
    bl   iso_and_mode                   // the exposure dial asked for it
    adr  x9, turned
    str  w0, [x9, #12]
2:  ldr  x19, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

iso_and_mode:
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    bl   iso_now
    ADDR w9, 0x29e5bc0
    ldr  w9, [x9]
    orr  w0, w0, w9, lsl #8
    ldp  x29, x30, [sp], #0x10
    ret

// Lists save all settings when they are opened and copy them back when they are left with BACK. An ISO that the exposure dial has
// set in between would be gone.
put_back:                               // replaces the call that copies x1 to x0 at 0x12c2eec, 0x12c2f64 and 0x12c30c0
    stp  x29, x30, [sp, #-0x30]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    str  x21, [sp, #0x20]
    mov  x19, x0
    mov  x20, x1
    mov  w21, #0
    adr  x9, turned
    ldr  w9, [x9, #12]                  // 0 = the last ISO is not from the exposure dial
    cbz  w9, 1f
    bl   iso_dial
    cbz  w0, 1f
    bl   iso_and_mode
    adr  x9, turned
    ldr  w9, [x9, #12]
    cmp  w0, w9
    csel w21, w0, wzr, eq
1:  mov  x0, x19
    mov  x1, x20
    movz w2, #0x2650
    movk w2, #1, lsl #16
    CALL 0x15ebbe4
    cbz  w21, 2f
    bl   iso_and_mode
    cmp  w0, w21
    b.eq 2f                             // it is still there
    adr  x9, turned
    ldr  w10, [x9, #4]                  // at most three times for one turn
    cbz  w10, 2f
    sub  w10, w10, #1
    str  w10, [x9, #4]
    str  wzr, [x9, #12]
    mov  w0, #0                         // no place: the camera finds the dial turned and sends its place again
    CALL 0x1403400
2:  ldp  x19, x20, [sp, #0x10]
    ldr  x21, [sp, #0x20]
    ldp  x29, x30, [sp], #0x30
    ret

place:                                  // replaces "bl 0x1403400" at 0x143a01c: back from the menu or playback the camera notes down the
    stp  x29, x30, [sp, #-0x20]!        // place w0 of the exposure dial. With ISO not: then it sees that the dial was turned meanwhile
    mov  x29, sp                        // and sends that turn. After switching on: always, only a turn sets the ISO
    str  x19, [sp, #0x10]
    mov  w19, w0
    adr  x9, started
    ldr  w10, [x9]
    mov  w11, #1
    str  w11, [x9]
    cbz  w10, 1f
    bl   iso_dial
    cbnz w0, 2f
1:  mov  w0, w19
    CALL 0x1403400
2:  ldr  x19, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

ev_hook:                                // replaces "bl 0x142f630" at 0x1436378: compensation of the dial
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    bl   iso_dial
    mov  w9, w0
    ldp  x29, x30, [sp], #0x10
    cbnz w9, 1f
    ADDR w16, 0x142f630
    br   x16
1:  stp  x29, x30, [sp, #-0x10]!        // as 0x142f630 does it for C
    mov  x29, sp
    ADDR w16, 0x142f6fc
    br   x16

get_hook:                               // replaces "bl 0x13e22dc" at 0x11f37a8: read a setting
    movz w16, #0x7b2                    // function of the rear dial's press
    cmp  w0, w16
    b.eq 2f
1:  ADDR w16, 0x13e22dc
    br   x16
2:  adr  x16, choosing
    ldr  w16, [x16]
    cbz  w16, 1b
    mov  w0, #0x28                      // SELECT CUSTOM SETTING
    ret

turn_minus:                             // replaces 0x2e86338 in the table of the shooting screen
    ADDR w9, 0x2e86338
    b    turn
turn_plus:                              // replaces 0x2e875ec
    ADDR w9, 0x2e875ec
turn:
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    stp  x19, x20, [sp, #0x10]
    mov  w19, w9
    bl   dial_special
    cmp  w0, #UI_CUSTOM
    b.ne 1f
    bl   movie
    cbnz w0, 2f                         // custom settings are for photos: nothing in movie mode
    ADDR w20, 0x2a0fe58                 // the key being handled
    adr  x19, choosing
    mov  w9, #1
    str  w9, [x19]
    ldr  w9, [x20]                      // now it is the rear dial's press
    str  w9, [x19, #4]
    mov  w9, #37
    str  w9, [x20]
    CALL 0x2e815ac                      // what the firmware does for that press
    ldr  w9, [x19, #4]
    str  w9, [x20]
    ADDR w10, 0x2a870e0                 // key that the list was opened with: its press selects
    str  w9, [x10]
    str  wzr, [x19]
    b    2f
1:  blr  x19
2:  ldp  x19, x20, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

row_key:                                // replaces "ldr w2, [key]" in the step through a grid of 4 by 4: at the end of a row
    ADDR w2, 0x2a0fe58                  // the front dial goes on to the next row. In the quick menu (screen machine 71,
    ldr  w2, [x2]                       // state 33) that is the rear dial here. Changes only w2, x16
    ADDR w16, 0x469d9d6
    ldrh w16, [x16]
    cmp  w16, #33
    b.ne 1f
    eor  w2, w2, #0x60                  // 0x26, 0x27 <-> 0x46, 0x47
1:  ret

custom_list:                            // w0 = 1 while the list of custom settings is up
    stp  x29, x30, [sp, #-0x10]!
    mov  x29, sp
    ADDR w9, 0x469d9d4                  // state of the shooting screens, 50 = a pop-up list
    ldrsh w9, [x9]
    mov  w0, #0
    cmp  w9, #50
    b.ne 1f
    CALL 0x11f541c                      // the setting this list is for
    cmp  w0, #226
    cset w0, eq
1:  ldp  x29, x30, [sp], #0x10
    ret

// Pop-up lists: press of the rear dial (stock 0x2e84154, sends OK), OK (0x2e48a60), BACK (0x2e60ac8).
// All three stay as they are, except in the list of custom settings: OK sets the marked one, BACK only closes
// (the camera's own BACK there leaves pre-shot and electronic shutter of the custom setting switched off).
click:
    stp  x29, x30, [sp, #-0x20]!
    mov  x29, sp
    str  x19, [sp, #0x10]
    ADDR w19, 0x2a0fe58
    ldr  w9, [x19]
    cmp  w9, #37
    b.eq 6f
    cmp  w9, #9
    b.eq 7f
    bl   custom_list
    cbz  w0, 5f
    adr  x9, chosen
    ldr  w1, [x9]
    mov  w10, #-1
    str  w10, [x9]
    cmn  w1, #1
    b.eq 5f
    mov  w0, #226
    bl   stock_apply
5:  CALL 0x2e48a60
    b    9f
6:  CALL 0x2e84154
    b    9f
7:  bl   custom_list
    cbz  w0, 8f
    mov  w9, #1                         // BACK closes the list the way OK does
    str  w9, [x19]
    mov  w9, #-1
    adr  x10, chosen
    str  w9, [x10]
    b    5b
8:  CALL 0x2e60ac8
9:  ldr  x19, [sp, #0x10]
    ldp  x29, x30, [sp], #0x20
    ret

    .balign 4
rear_key: .word 0x26                    // looks like the key message of the rear dial, 0x88 bytes are read from here
slots: .hword 0x5bf, 0x5c4, 0x5c9, 0x5ce, 0x5db
ours_too: .hword FLAGS, LIST, LIST+1, LIST+2, LIST+3, 0
isos: .byte 0x21, 0x20, 0x1f            // +3 = 12800, 10000, 8000
    .byte 0x1e, 0x1d, 0x1c              // +2 = 6400, 5000, 4000
    .byte 0x1b, 0x19, 0x18              // +1 = 3200, 2000, 1600    (2500 is left out)
    .byte 0x16, 0x15, 0x14              //  0 = 1000, 800, 640      (1250 is left out)
    .byte 0x13, 0x12, 0x11              // -1 = 500, 400, 320
    .byte 0x10, 0x0f, 0x0e              // -2 = 250, 200, 160
    .byte 0x0d                          // -3 = 125
names: .asciz "AUTO-ISO"
    .asciz "CUSTOM CHANGE"
    .asciz "EXPOSURE DIAL"
    .asciz "A-ISO"                      // short forms for the overview
    .asciz "C1-C7"
.p2align 2
started:  .word 0                       // 1 = the shooting screens have been open since switching on
turned:   .word 0, 0, 0, 0              // exposure dial: last key, how often it may be sent again, ISO asked for, ISO set | mode << 8
choosing: .word 0, 0                    // 1 = the rear dial opens the list; the key it replaced
chosen:   .word 0xffffffff              // custom setting marked in the list, UI value
