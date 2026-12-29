"""Build the cumulative hex updates from the original verified M5.28.8 exe and Win64 PCK.
Pass output PCK to embed5610.py using the same base EXE.
"""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "42d7be54bd0b0dcdabf5cd00ee8708db09ec7125108ffbdd32aa4cf27e16cba5"
LAYERS = [
    ["ui","themes/jade","readout"],
    ["country","themes/qingxi","themes/landscape","relief"],
    ["scene","tactic_fx","motion","stage"],
]

def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    version = next(i for i in range(len(LAYERS)) if ("M5.29.%d"%i).encode() in patch["project.binary"])
    SCRIPTS = ["hex/"+s for layer in LAYERS[:version+1] for s in layer]
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    if version >= 1:
        changes.update("game/hex/themes/"+f+".gdshader" for f in ["meadow","qingxi_grass"])
    assert b"M5.28.8" in files["project.binary"]
    # Use the encoded Godot settings, including string length and alignment.
    assert b"M5.29." in patch["project.binary"]
    files["project.binary"] = patch["project.binary"]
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
