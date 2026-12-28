"""Repack a previously validated same-version 64-bit Godot Windows runner.
Usage: python tools/embed5281.py old.exe new.pck new.exe
No executable code is changed; replace only the embedded project PCK.
"""
from pathlib import Path
import hashlib
import struct as st
import sys

def index(buf, base):
    assert buf[base:base+4] == b"GDPC"
    offset, table = st.unpack_from("<QQ", buf, base+24)
    i = base+table
    n, = st.unpack_from("<I", buf, i)
    i += 4
    result = {}
    for _ in range(n):
        size, = st.unpack_from("<I", buf, i)
        i += 4
        name = buf[i:i+size].rstrip(b"\0").decode()
        i += size
        pos, length, md5, flags = st.unpack_from("<QQ16sI", buf, i)
        i += 36
        data = buf[base+offset+pos:base+offset+pos+length]
        assert hashlib.md5(data).digest() == md5, name
        result[name] = (length, md5, flags)
    return result

old, pack, dest = map(Path, sys.argv[1:])
runner = old.read_bytes()
pck = pack.read_bytes()
base = len(runner)-12-st.unpack_from("<Q", runner, len(runner)-12)[0]
assert runner[-4:] == b"GDPC"
assert runner[base:base+24] == pck[:24], "PCK engine/format mismatch"
old_index = index(runner, base)
new_index = index(pck, 0)
missing = old_index.keys() - new_index.keys()
from repack5911 import entries
from pack5281 import REMOVED, PREVIOUS
assert hashlib.sha256(runner).hexdigest() == PREVIOUS
assert missing == {"game/"+name+ext for name in REMOVED for ext in [".gdc",".gd.remap"]}
assert b"M5.28.1" in entries(pck)["project.binary"]
out = bytearray(runner[:base])+pck
out += bytes(-(len(out)+12)%8)
out += st.pack("<Q4s", len(out)-base, b"GDPC")
pe = st.unpack_from("<I", out, 60)[0]
assert out[pe:pe+4] == b"PE\0\0"
found = False
for i in range(st.unpack_from("<H", out, pe+6)[0]):
    j = pe+24+st.unpack_from("<H", out, pe+20)[0]+40*i
    if out[j:j+4] == b"pck\0":
        assert st.unpack_from("<I", out, j+20)[0] == base
        st.pack_into("<I", out, j+16, len(out)-base)
        found = True
assert found and index(out, base) == new_index
dest.write_bytes(out)
print("PASS embedded PCK", len(new_index), len(out), hashlib.sha256(out).hexdigest())
