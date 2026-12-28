"""Build M5.28.3 using the verified M5.28.2 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "84d9514e655e7c4e6ca9145b1e7c445f43da73373ffd81fe081f333dcd513db2"
SCRIPTS = ['chronicle_test', 'city_rules', 'deployment_test', 'development_test', 'eras_test', 'guide', 'hud', 'peace_test', 'province', 'rankings', 'staff_test', 'strategy/campaign', 'strategy/construction', 'strategy/economic_ai', 'strategy/recruitment', 'strategy/regent', 'transfer', 'transfer_test', 'ui/actions', 'ui/command_grid', 'ui/construction', 'ui/recruitment']

def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    assert b"M5.28.2" in files["project.binary"]
    # Use the encoded Godot settings, including string length and alignment.
    assert b"M5.28.3" in patch["project.binary"]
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
