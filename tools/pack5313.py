"""Build M5.31.3 from the verified M5.31.2 executable and Win64 PCK.
Pass output PCK to embed5610.py using the same base EXE.
"""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "90ee48ca8e07433fce0b1d327aea4e53ce6480e4d52ba50e6821ecc9f50ec1a9"
SCRIPTS = ["themes/geography"]
ASSET = "game/themes/jade/heng5313.bin"

def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    changes.update([ASSET,"game/themes/jade/heng_mist.gdshader","game/themes/scroll/peaks.gdshader"])
    assert b"M5.31.2" in files["project.binary"]
    assert b"M5.31.3" in patch["project.binary"]
    files["project.binary"] = files["project.binary"].replace(b"M5.31.2", b"M5.31.3")
    for key in sorted(changes):
        assert patch[key],key
        files[key] = patch[key]
    offset, = struct.unpack_from('<Q', original, 24)
    result = bytearray(original[:offset])
    table = bytearray(struct.pack('<I', len(files)))
    for key, data in sorted(files.items()):
        name = key.encode()
        name += bytes(-len(name) % 4)
        table += struct.pack('<I', len(name)) + name
        table += struct.pack('<QQ16sI', len(result)-offset, len(data), md5(data).digest(), 0)
        result += data
        result += bytes(-len(result) % 16)
    struct.pack_into('<Q', result, 32, len(result))
    result += table
    assert entries(bytes(result)) == files
    dest.write_bytes(result)
    print('PASS', len(files), 'entries', sha256(result).hexdigest())


if __name__ == '__main__':
    pack(*map(Path, sys.argv[1:]))
