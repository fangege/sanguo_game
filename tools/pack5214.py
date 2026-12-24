"""M5.21.4 Siege archers. Keep the validated M5.21.3 runtime and all unaffected assets.

Export project.godot, export_presets.cfg, and the scripts listed in CHANGED (.gd)
from an otherwise empty Godot 4.8 project with the original relative paths.
python tools/pack5214.py SanGuo-M5.21.3.exe hud.pck release.pck
python tools/embed5610.py SanGuo-M5.21.3.exe release.pck SanGuo-M5.21.4.exe
"""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = 'a7859c6854d1136c37ac4ff5d70c8234a5bd1b743cdb07d4e34d3ef15b011ac6'
CHANGED = {'project.binary'} | {f'game/hex/{name}.gdc' for name in (
    'board', 'brain', 'orders', 'scene', 'stage', 'stratagems', 'tactic_fx', 'ui', 'themes/jade')}


def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    assert patch['project.binary'] == files['project.binary'].replace(b'M5.21.3', b'M5.21.4')
    assert {k for k, v in patch.items() if not k.startswith('.godot/') and v != files.get(k)} == CHANGED
    for key in CHANGED:
        assert patch[key] and files[key]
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
