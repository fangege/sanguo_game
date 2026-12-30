"""Build M5.33.4 using the verified M5.33.3 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "fa6613eb87b752eadaa15408e861244e15be64ab9cca350416d680f17a33dbaf"
SCRIPTS = ['city_rules', 'controls_test', 'corps', 'formation_ui', 'growth', 'guide', 'hud', 'legion_test', 'mobile/landscape', 'rankings', 'station_test', 'strategy/campaign', 'strategy/economic_ai', 'strategy/expedition', 'strategy/recruitment', 'strategy/regent', 'strategy/strategy_policy', 'transfer', 'ui/freight_panel', 'ui/person', 'ui/recruitment']
def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    assert b"M5.33.3" in files["project.binary"]
    # Use the encoded Godot settings, including string length and alignment.
    assert b"M5.33.4" in patch["project.binary"]
    files["project.binary"] = patch["project.binary"]
    for key in sorted(changes):
        assert patch[key],key
        files[key] = patch[key]
    for name in ["eras", "growth", "visitors"]:
        key = "data/" + name + ".json"
        files[key] = (Path(__file__).resolve().parents[1] / key).read_bytes()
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
