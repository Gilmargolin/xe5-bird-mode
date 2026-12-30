#!/usr/bin/env python3
"""Builds FUREZ.BIN: bird mode for the Fujifilm X-E5 1.12, as data for the FUREZ 1.1.8 install card.

  python3 build.py [OUTPUT]        needs clang with the arm64 target; reads no Fujifilm file

File format and rotating_sum follow build.py and install/cards.py of FUREZ by teiermobi, GPL-2.0:
https://github.com/openfugaku/openfugaku-tools/pull/1885
"""
import hashlib, pathlib, struct, subprocess, sys, tempfile, zlib

HERE = pathlib.Path(__file__).resolve().parent
BASE = 0xF2D000      # free area in RAM where the code runs
VERSION = 0x10000    # the install page shows "Version 1.0.0"
EXPECTED = "27de1fdf04d8ff226edcc0757f406933bb4cf0653ceb8c176e5ba4156b082b02"


def branch(op, at, to):
    return op | (((to - at) >> 2) & 0x3FFFFFF)


def assemble(name):
    with tempfile.TemporaryDirectory() as folder:
        out = pathlib.Path(folder) / "o"
        subprocess.run(["clang", "-arch", "arm64", "-c", HERE / name, "-o", out], check=True)
        o = out.read_bytes()
    i = o.index(b"__text\0")
    (size,), (at,) = struct.unpack_from("<Q", o, i + 40), struct.unpack_from("<I", o, i + 48)
    return bytearray(o[at : at + size])


def rotating_sum(b):
    t = 0
    for (w,) in struct.iter_unpack("<I", b):
        t = (w + (t >> 1 | (t & 1) << 31)) & 0xFFFFFFFF
    return t


bird, hook = assemble("bird.s"), assemble("loader-hook.s")
at = (len(bird) + 15) & ~15
# address, stock word, new word; every stock word is checked on the camera before anything changes
late = [(0x2F781A4, 0x9792D520, branch(0x94000000, 0x2F781A4, BASE + 0x100)),
        (0x3011040, 0xA9B77BFD, branch(0x14000000, 0x3011040, BASE))]
hook[-24:] = b"".join(struct.pack("<3I", *w) for w in late)
code = bird + bytes(at - len(bird)) + hook
code += bytes(-len(code) % 256)
table = struct.pack("<3I", 0x15B6A74, 0xD65F03C0, branch(0x14000000, 0x15B6A74, BASE + at))
body = struct.pack("<4IQ32s", 0x48 + len(code) + len(table), len(code), 1, 0, BASE, b"xe5-112") + code + table
start = b"FMSDB2\0\0" + struct.pack("<I", 1)
program = start + struct.pack("<I", zlib.crc32(start + bytes(4) + body)) + body
result = struct.pack("<4I", 0x315A5546, len(program), rotating_sum(program), VERSION) + program
output = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else HERE / "FUREZ.BIN")
output.write_bytes(result)
digest = hashlib.sha256(result).hexdigest()
print(output, len(result), "bytes", digest, "(as released)" if digest == EXPECTED else "(DIFFERS from the release)")
