# Bird mode that starts by itself, Fujifilm X-E5 firmware 1.12

When you pick a custom setting (C1 to C7) saved with **electronic shutter** and
**pre-shot ON**, the drive switches to **CH burst**. When you leave it, the drive
goes back to single. Nothing else changes: the camera keeps Fujifilm's own menus
and look, and it starts normally, without a card and without holding the dials.

This is one 1 KB data file, `FUREZ.BIN`, for the install card of
[FUREZ 1.1.8](https://github.com/teiermobi/furez/releases/tag/xe5-furez-1.1.8)
by teiermobi. That installer does all the work. It is not included here: get it
from teiermobi's release. The FUREZ interface itself is not installed.

> **This writes to the camera's internal memory.** X-E5 with firmware 1.12 only.
> It has been installed on **one** camera. Removing it has **not been tested on
> any camera**. There is no warranty, and Fujifilm says its own may be void once
> other software is installed. You do this at your own risk.

## Install

1. Have a way back first: an SD boot v1 card that you have seen start your
   camera. It gets the camera running, but it does not repair the memory.
2. Charge the battery fully and unplug USB. Format a 4 to 32 GB card in the
   camera (this erases the card).
3. Copy the three files of `2-install` from the FUREZ 1.1.8 zip to the top level
   of the card. Then replace `FUREZ.BIN` with the one from here.
4. Battery out and back in. Hold both command dials pressed in, switch on, let go
   after about 2 seconds.
5. The page says "Install FUREZ". That is the installer's own text. Press
   MENU/OK **once**. This only reads. It must say `Ready`, `Version 1.0.0` and
   `Setup 7ed026ba`.
6. Press MENU/OK again and do not switch off. It must say `Installed` and
   `Setup 76210b67`.
7. Switch off, take out the card, battery out and back in, switch on normally.

If a screen shows anything else, stop, take a photo and switch off.

If FUREZ is already installed, this replaces it. That case is untested.

**Remove it before any Fujifilm firmware update:** start the same card, MENU/OK,
joystick down, MENU/OK. This is the installer's own function.

## Tested

On one X-E5 1.12: installed with this card, starts by itself, bird mode works,
also after the camera has switched itself off and is woken up again.

In the emulator: install, start without a card, drive to CH and a burst, back to
single, damaged data starts as stock, SD boot v1 cards still start afterwards.

Not tested: removal, the Fn button RECALL CUSTOM 1 SETTING in this version,
updating from or to FUREZ.

## Limits

- It reacts to picking a custom setting, not to switching pre-shot on by hand.
- Leaving a bird setting by turning the film simulation dial keeps the drive at CH.

## Build

`python3 build.py` makes the same `FUREZ.BIN` from `bird.s` and `loader-hook.s`:
sha256 `27de1fdf04d8ff226edcc0757f406933bb4cf0653ceb8c176e5ba4156b082b02`.

## Credits and license

Installer, file format and load hook: FUREZ by teiermobi. Card start:
OpenFugaku. Built and tested in the emulator with help from Claude (AI).
GPL-2.0, see `LICENSE`.
