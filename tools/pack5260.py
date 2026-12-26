"""Build M5.26.0 using the verified M5.25.6 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "288fed65544df2d4e311f374ab0ff74709aa3a4d19d5c95f6c157b8cd7914e37"
SCRIPTS = ['city_rules', 'city_test', 'control/input_router', 'control/orders', 'controls_test', 'corps', 'development_test', 'formation_ui', 'freight_view', 'guide', 'hud', 'main', 'mobile/landscape', 'province', 'squad_test', 'strategy/blockade', 'strategy/campaign', 'strategy/construction', 'strategy/freight', 'strategy/recruitment', 'strategy/regent', 'strategy/settlement', 'strategy/strategy_policy', 'supply_test', 'transfer', 'transfer_test', 'treasury_test', 'turns', 'ui/actions', 'ui/construction', 'ui/freight_panel', 'ui/menu', 'ui/selection_panel', 'valley', 'wages_test']
def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    assert b"M5.25.6" in files["project.binary"]
    files["project.binary"] = files["project.binary"].replace(b"M5.25.6", b"M5.26.0")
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
