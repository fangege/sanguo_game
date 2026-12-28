"""Build M5.28.1 using the verified M5.28.0 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "8b9b04dd996ed06d1d419609deaad55e6abacf46b12e7961ad773a4c097f641f"
SCRIPTS = ['battle_modes_test', 'control/battles', 'control/input_router', 'guide', 'hex/army', 'hex/board', 'hud', 'main', 'mobile/landscape', 'realm_test', 'strategy/encounter', 'ui/actions', 'ui/era_scroll', 'ui/popups']
REMOVED = ['battle/formation', 'battle/formation_ai', 'battle/formation_ui', 'battle/formation_field', 'formation_test']

def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    assert b"M5.28.0" in files["project.binary"]
    # Use the encoded Godot settings, including string length and alignment.
    assert b"M5.28.1" in patch["project.binary"]
    files["project.binary"] = patch["project.binary"]
    for key in sorted(changes):
        assert patch[key],key
        files[key] = patch[key]
    for name in REMOVED:
        for ext in [".gdc",".gd.remap"]:
            del files["game/"+name+ext]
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
