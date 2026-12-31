#!/usr/bin/env python3
"""Builds FUREZ.BIN: bird mode and dial choices for the Fujifilm X-E5 1.12, as data for the install card of FUREZ.

  python3 build.py [OUTPUT]        needs Apple's clang (arm64) and nm; reads no Fujifilm file

File format and rotating_sum follow build.py and install/cards.py of FUREZ by teiermobi, GPL-2.0:
https://github.com/teiermobi/furez
"""
import hashlib, pathlib, struct, subprocess, sys, tempfile, zlib

HERE = pathlib.Path(__file__).resolve().parent
BASE = 0xF2D000         # free area in RAM where the code runs: bird mode,
DIALS = BASE + 0x400    # then the dials, then the longer menu lists, then the loader hook
VERSION = 0x10401       # the install page shows "1.4.1"
NAME = b"Bird mode"     # and this, from FUREZ 1.2.2 on; up to 20 letters
EXPECTED = "97aa70e1fed0b38c4f87043b3ad4520a8dfb55d8fbec8dfbf5ffd231cb6af1b0"
B, BL = 0x14000000, 0x94000000


def branch(op, at, to):
    return op | (((to - at) >> 2) & 0x3FFFFFF)


def assemble(name, *options):
    """-> the code and the places of its labels"""
    with tempfile.TemporaryDirectory() as folder:
        out = pathlib.Path(folder) / "o"
        subprocess.run(["clang", "-arch", "arm64", "-c", *options, HERE / name, "-o", out], check=True)
        o = out.read_bytes()
        labels = subprocess.run(["nm", out], check=True, capture_output=True, text=True).stdout
    i = o.index(b"__text\0")
    (size,), (at,) = struct.unpack_from("<Q", o, i + 40), struct.unpack_from("<I", o, i + 48)
    return bytearray(o[at : at + size]), {n: int(a, 16) for a, _, n in map(str.split, labels.splitlines())}


def rotating_sum(b):
    t = 0
    for (w,) in struct.iter_unpack("<I", b):
        t = (w + (t >> 1 | (t & 1) << 31)) & 0xFFFFFFFF
    return t


bird, _ = assemble("bird.s")
dials, labels = assemble("dials.s")
at = {name: DIALS + offset for name, offset in labels.items()}
code = bytes(bird) + bytes(DIALS - BASE - len(bird)) + bytes(dials)
code += bytes(-len(code) % 16)

# --- The menu. A page has a list of rows (number, page behind it) and a list of names (numbers of texts). A longer list
# --- needs another place in memory, so the whole list lies in our file: the camera's own rows as numbers, and ours.

END = struct.pack("<IIQ", 0x7FFFFFFE, 0, 0)
AUTO, CUSTOM, DIAL, AUTO_SHORT, CUSTOM_SHORT = range(0x13A0, 0x13A5)  # our texts, "names" in dials.s


def row(number, page=0):
    return struct.pack("<IIQ", number, 0, page)


def name(title, short, label):
    return struct.pack("<24I", title, 0, short, 0, label, *bytes(19))


def place(data):
    global code
    address = BASE + len(code)
    code += data
    return address


def longer(page, rows, names, items):
    """gives a page longer lists -> the two words of the page that lead to them: address, stock, new"""
    return [(page + 0x20, rows, place(b"".join(row(n, p) for n, p, _ in items) + END)),
            (page + 0x28, names, place(b"".join(name(*texts) for *_, texts in items)))]


# COMMAND DIAL SETTING. The camera's functions: number, short and long text. Ours are 7 and 8.
FUNCTIONS = {0: (0x988, 0x998), 1: (0x987, 0x997), 2: (0xEBE, 0xA74), 3: (0x989, 0x999), 4: (0x12F1, 0x12F3),
             6: (0x98A, 0x99A), 7: (AUTO_SHORT, AUTO), 8: (CUSTOM_SHORT, CUSTOM)}
FULL = (0, 1, 2, 3, 4, 7, 8, 6)
words = []
for page, rows, names, title, functions in (
        (0x19F18E8, 0x19F1728, 0x19F1768, 0x993, (0, 1, 4, 7, 8)),   # front dial 1
        (0x19F1060, 0x19F0D50, 0x19F0DC0, 0x994, FULL),              # 2
        (0x19F13A8, 0x19F1098, 0x19F1108, 0x995, FULL),              # 3
        (0x19F16F0, 0x19F13E0, 0x19F1450, 0x12F2, FULL),             # 4
        (0x19F2368, 0x19F2058, 0x19F20C8, 0x996, FULL)):             # rear dial
    words += longer(page, rows, names, [(n, 0, (title, *FUNCTIONS[n])) for n in functions])

# BUTTON/DIAL SETTING: number, page, text of the camera's rows; EXPOSURE DIAL comes after COMMAND DIAL SETTING.
BUTTONS = 0x1DBA8E0
ROWS = [(363, 0x19FBB00, 0x361), (364, 0x19D61E0, 0xC0C), (365, 0x19D65D0, 0xC0D), (368, 0x1A00AA0, 0x5A8),
        (369, 0x1A00368, 0xD67), (370, 0x19F23A0, 0x5BF), (373, 0x1A183C0, 0x71E), (371, 0x19F1D80, 0xCDA),
        (379, 0x1A02F28, 0x680), (380, 0x1A02A90, 0x685), (381, 0x1A25390, 0x5C0), (382, 0x19597C0, 0x851),
        (386, 0x1A076B0, 0xD6C), (388, 0x1981760, 0x5C5), (389, 0x198B5F8, 0xA60), (377, 0x19E8EA8, 0x975),
        (392, 0x1918818, 0x5CA), (595, 0x19FB0F0, 0x1153), (393, 0x1A18E40, 0x812), (190, 0x1A025F8, 0x723)]
two = place(row(0) + row(1) + END)                                      # EXPOSURE COMPENSATION, ISO
two_names = place(name(0, 0xEBE, 0xA74) + name(0, 0x989, 0x999))
page = place(struct.pack("<6I3Q2I", 0xC1, 0xA, 41, 8, 0, 0, BUTTONS, two, two_names, 0x33B, 0))
ROWS.insert(6, (0x174, page, DIAL))
words += longer(BUTTONS, 0x1DB9FB0, 0x1DBA100, [(n, p, (0x357, 0, text)) for n, p, text in ROWS])

# --- The words that change: address, stock word, new word. Every stock word is checked before anything changes.


def call(address, stock, new, op=BL):
    """the call of a function of the camera goes to one of ours"""
    return address, branch(BL, address, stock), branch(op, address, at[new])


LIST = lambda event: 0x36736BC + 4 * (event - 0x6F) * 63    # table of the shooting screens, state 50 = a list
FUNCTION = 0x367D748                                        # functions of the shooting screens
words += [
    (0x2F781A4, 0x9792D520, branch(BL, 0x2F781A4, BASE + 0x100)),       # Fn recall (bird mode)
    (0x3011040, 0xA9B77BFD, branch(B, 0x3011040, at["apply_hook"])),    # a setting is set -> dials -> bird mode
    call(0x1436378, 0x142F630, "ev_hook"),                              # compensation of the exposure dial
    call(0x11F37A8, 0x13E22DC, "get_hook"),
    (0x13F27E0, 0x52820B44, branch(B, 0x13F27E0, at["convert_hook"])),
    (0x11FAB88, 0xA9BC7BFD, branch(B, 0x11FAB88, at["usable_hook"])),
    call(0x300BA64, 0x11F3778, "reset_hook"),                           # SET-UP RESET, INITIALIZE
    call(0x2DCF26C, 0x2DCF1C8, "at_c_menu"),
    (FUNCTION + 8 * 909, 0x2E86338, at["turn_minus"]),                  # command dials on the shooting screens
    (FUNCTION + 8 * 928, 0x2E875EC, at["turn_plus"]),
    (FUNCTION + 8 * 874, 0x2E84154, at["click"]),                       # press of the dial, OK and BACK in lists
    (LIST(0x22), 0x10014, 0x10000 | 874),
    (LIST(0x24), 0x1017C, 0x10000 | 874)]
# exposure dial: may it be changed now? (its turn; sent again; anything still to come?) and what a turn asks for
words += [call(a, 0x2F5E728, "may") for a in (0x2E5BAEC, 0x2FD1CAC, 0x2DDD46C, 0x2F75968)]
words += [call(0x2E5BB00, 0x2F4C064, "request"), call(0x143A01C, 0x1403400, "place")]
# saved settings are copied back
words += [call(0x12C2EEC, 0x15EBBE4, "put_back"), call(0x12C2F64, 0x12C2F0C, "put_back"), call(0x12C30C0, 0x12C2F0C, "put_back")]
# is the exposure dial at C?
words += [call(a, 0x142F55C, "at_c") for a in (0x11FABA0, 0x2F4A0D8, 0x2F8847C, 0x2F8B1D0, 0x2F92E10, 0x2F9F880)]
# Quick Menu: front and rear dial change places, right and left; and at the end of a row
for a, front, b, rear in ((0x36853A4, 0x10067, 0x36855DC, 0x10179), (0x3685288, 0x10091, 0x36854C0, 0x10170)):
    words += [(a, front, rear), (b, rear, front)]
words += [(a, 0xB94E5842, branch(BL, a, at["row_key"])) for a in (0x300E7A8, 0x300F3EC)]

# --- The file. The camera app is changed before it starts, the setup menu and the recording app when they are loaded.

late = sorted(w for w in words if w[0] >= 0x1DA9000)
hook, _ = assemble("loader-hook.s", f"-Wa,-defsym,WORDS={len(late)}")
hook[-12 * len(late):] = b"".join(struct.pack("<3I", *w) for w in late)
code += bytes(-len(code) % 16)
early = [w for w in words if w[0] < 0x1DA9000]
early.append((0x15B6A74, 0xD65F03C0, branch(B, 0x15B6A74, BASE + len(code))))
code += bytes(hook)
code += bytes(-len(code) % 256)
table = b"".join(struct.pack("<3I", *w) for w in sorted(early))
body = struct.pack("<4IQ32s", 0x48 + len(code) + len(table), len(code), len(early), 0, BASE, b"xe5-112") + code + table
start = b"FMSDB2\0\0" + struct.pack("<I", 1)
program = start + struct.pack("<I", zlib.crc32(start + bytes(4) + body)) + body
result = struct.pack("<4I", 0x315A5546, len(program), rotating_sum(program), VERSION) + program
result += struct.pack("<2I20s", 0x454D414E, rotating_sum(program), NAME)
output = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else HERE / "FUREZ.BIN")
output.write_bytes(result)
digest = hashlib.sha256(result).hexdigest()
print(output, len(result), "bytes", digest, "(as released)" if digest == EXPECTED else "(DIFFERS from the release)")
