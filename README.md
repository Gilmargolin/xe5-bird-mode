# Bird mode and dial choices, Fujifilm X-E5 firmware 1.12

- **Bird mode:** pick a custom setting with pre-shot, and the drive switches to
  CH burst by itself.
- **Dial choices:** C1 to C7 or Auto ISO on a command dial, ISO on the exposure
  dial. You choose them in the camera's own menu.

The camera keeps Fujifilm's menus and look. It starts normally, without a card
and without holding the dials.

This is one small data file, `FUREZ.BIN`, for the install card of FUREZ by
teiermobi. That installer does all the work. It is not included here: get it from
teiermobi's release, either
[1.1.8](https://github.com/teiermobi/furez/releases/tag/xe5-furez-1.1.8), which I
used on my camera, or
[1.2.4](https://github.com/teiermobi/furez/releases/tag/xe5-furez-1.2.4), tested
with this file in the emulator only. The FUREZ interface itself is not installed.

Only want bird mode? Take
[version 1.0.0](https://github.com/Gilmargolin/xe5-bird-mode/releases/tag/v1.0.0).
Have 1.4.0? Then you have everything: 1.4.1 only adds the name "Bird mode" for the
page of the newer install cards.

> **This writes to the camera's internal memory.** X-E5 with firmware 1.12 only.
> I know of **one** camera it runs on, mine. Removing it has **not been tested on
> any camera**. There is no warranty, and Fujifilm says its own may be void once
> other software is installed. You do this at your own risk.

## What it does

**Bird mode.** When you pick a custom setting (C1 to C7) saved with electronic
shutter and pre-shot ON, the drive switches to CH burst. When you leave it, the
drive goes back to single.

**Command dials.** SET UP > BUTTON/DIAL SETTING > COMMAND DIAL SETTING has two
more functions, for all four places of the front dial and for the rear dial.
Everything Fujifilm offers is still in the list.

- `CUSTOM CHANGE`: a turn opens the list C1 to C7, more turns move in it. Press
  the dial or MENU/OK to select. Half-press the shutter button or press BACK, and
  nothing changes. The list shows only custom settings that you have saved.
- `AUTO-ISO`: the dial goes through AUTO1, AUTO2 and AUTO3.

**Exposure dial.** SET UP > BUTTON/DIAL SETTING has a new row, `EXPOSURE DIAL`:
EXPOSURE COMPENSATION as before, or ISO. With ISO, each place is a fixed value,
the same in every mode:

```
+3       12800        +1        3200        -1         500
+2 2/3   10000        +2/3      2000        -1 1/3     400
+2 1/3    8000        +1/3      1600        -1 2/3     320
+2        6400         0        1000        -2         250
+1 2/3    5000        -1/3       800        -2 1/3     200
+1 1/3    4000        -2/3       640        -2 2/3     160
 C       Auto ISO                           -3         125
```

`C` takes the Auto ISO used last. 1250 and 2500 are left out so that the range
fits on the dial. What was set last counts, by whichever dial or menu, even if the
exposure dial then points at another value. To keep exposure compensation at hand,
put it on a command dial.

**Quick Menu.** The front dial changes the value and the rear dial moves, the
other way round from Fujifilm's. This has no setting. Everything else works as
before until you choose something.

## Install

The steps are the same for a first install and for an update.

1. Have a way back first: an SD boot v1 card that you have seen start your
   camera. It gets the camera running, but it does not repair the memory.
2. Charge the battery fully and unplug USB. Format a card in the camera (this
   erases the card). **A 128 GB card worked here**, formatted as exFAT by the
   camera. Cards up to 32 GB get FAT32, which teiermobi has used.
3. Copy the three files of `2-install` from the FUREZ zip to the top level of the
   card. Then replace `FUREZ.BIN` with the one from here. Eject the card
   before you take it out.
4. Battery out and back in. Hold both command dials pressed in, switch on, let go
   after about 2 seconds.
5. The page says "Install Bird mode" with the card of 1.2.4. With the one of 1.1.8
   it says "Install FUREZ", that is its own text. Press MENU/OK **once**. This only
   reads. It must say:

   ```
   card    in the camera    page
   1.2.4   nothing yet      Ready              Bird mode 1.4.1        Setup 7ed026ba
   1.2.4   1.0.0 or 1.4.0   Ready to replace   Bird mode 1.4.1        Setup 76210b67
   1.1.8   nothing yet      Ready              Version 1.4.1          Setup 7ed026ba
   1.1.8   1.0.0 or 1.4.0   Ready to update    From 1.4.0 to 1.4.1    Setup 76210b67
   ```

   Over 1.0.0 the last line says `From 1.0.0 to 1.4.1`.

6. Press MENU/OK again and do not switch off. It must say `Installed`, `1.4.1` and
   `Setup 76210b67`.
7. Switch off, take out the card, battery out and back in, switch on normally.

If a screen shows anything else, stop, take a photo and switch off. If the page
does not appear at all, nothing was written. Copy the files again, if need be to
another card: here a card or its reader stored files wrongly, without any error
message.

Other versions of the install card are not tested with this file.

**Bird mode only:** the same steps with the `FUREZ.BIN` of 1.0.0, also to go back
from 1.4.1. That file has no name in it. The card of 1.2.4 therefore says "Install
this file" and `Version 1.0.0`, the one of 1.1.8 `From 1.4.1 to 1.0.0`.

**Remove it before any Fujifilm firmware update:** start the same card, MENU/OK,
joystick down, MENU/OK. This is the installer's own function.

After either of these, a dial set to `CUSTOM CHANGE` is back at FILM SIMULATION,
one set to `AUTO-ISO` at ISO, and the exposure dial at exposure compensation.

## Tested

On one X-E5 1.12:

- 1.0.0: first install, starts by itself, bird mode works, also after the camera
  has switched itself off and is woken up again.
- 1.4.0: installed over 1.0.0 from a 128 GB card (exFAT). It starts by itself. The
  exposure dial sets the ISO, in manual exposure too. CUSTOM CHANGE works on the
  front dial and AUTO-ISO on the rear dial.

In the emulator:

- 1.4.1 with the cards of 1.1.8 and 1.2.4: first install on an untouched 1.12,
  over 1.4.0, and from there to 1.0.0. With 1.2.4 also over 1.0.0, over FUREZ
  1.2.4, and removing. Then a start without a card each time. The program itself
  is the one of 1.4.0, byte for byte.
- 1.0.0 with the card of 1.2.4: first install
- 1.4.0 with the card of 1.1.8: first install, over 1.0.0, back to 1.0.0, removing
- nothing chosen: all settings come out as on the stock camera
- the dials in P, S, A, M and movie mode, in all drive modes, during a half-press,
  photos, lists, menus and playback, after switching off and on and after a reset
- menus in English, French and German

Not tested on a camera: 1.4.1, the card of 1.2.4 with this file, a first install
with the dial choices, removing, and replacing FUREZ.

## Limits

- Bird mode reacts to picking a custom setting, not to switching pre-shot on by
  hand.
- Leaving a bird setting by turning the film simulation dial keeps the drive at CH.
- The new menu entries are in English in every language.
- Some modes do not offer every ISO. The camera then adjusts by itself: DR400
  becomes DR200 or DR100 below ISO 500, F-Log takes 500.

## Build

`python3 build.py` makes the same `FUREZ.BIN` from `bird.s`, `dials.s` and
`loader-hook.s`: sha256
`97aa70e1fed0b38c4f87043b3ad4520a8dfb55d8fbec8dfbf5ffd231cb6af1b0`.
It needs Apple's command line tools and reads no Fujifilm file.

## Credits and license

Installer, file format and load hook: FUREZ by teiermobi. Card start:
OpenFugaku. Built and tested in the emulator with help from Claude (AI).
GPL-2.0, see `LICENSE`.
