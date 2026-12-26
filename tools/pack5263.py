"""Build M5.26.3 using the verified M5.26.2 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "9cbbcf2bbe7f42cac4ca81ef1e3cd1fc4569ca7b40a07eeadf2dff88595daae2"
SCRIPTS = ['control/freight_control', 'control/input_router', 'control/orders', 'guide', 'hud', 'main', 'strategy/campaign', 'strategy/exchange', 'strategy/freight', 'strategy/settlement', 'ui/actions', 'ui/command_grid', 'ui/exchange_panel', 'ui/freight_panel']
def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    assert b"M5.26.2" in files["project.binary"]
    files["project.binary"] = files["project.binary"].replace(b"M5.26.2", b"M5.26.3")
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
