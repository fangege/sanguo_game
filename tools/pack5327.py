"""Build M5.32.7 using the verified M5.31.4 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "ed4858bc22b90f8f66457ae50ca06ac3f9c61148d1ab22c8f5793d06c47d860b"
SCRIPTS = ['city_rules', 'diplomacy', 'hud', 'province', 'strategy/alliance', 'strategy/campaign', 'strategy/construction', 'strategy/difficulty', 'strategy/expedition', 'strategy/freight', 'strategy/front_supply', 'strategy/gate_supply', 'strategy/grand_strategy', 'strategy/muster', 'strategy/peace', 'strategy/recruitment', 'strategy/regent', 'strategy/settlement', 'strategy/strategy_policy', 'strategy/training']
def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    assert b"M5.31.4" in files["project.binary"]
    # Use the encoded Godot settings, including string length and alignment.
    assert b"M5.32.7" in patch["project.binary"]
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
