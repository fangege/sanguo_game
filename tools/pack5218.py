"""M5.21.8 Gait edition. Keep the validated M5.21.7 runtime and all unaffected assets.

Export project.godot, export_presets.cfg, medium.gd, medium.gdshader and medium_*.bin
from an otherwise empty Godot 4.8 project with the original relative paths.
python tools/pack5218.py SanGuo-M5.21.7.exe fresh.pck release.pck
python tools/embed5610.py SanGuo-M5.21.7.exe release.pck SanGuo-M5.21.8.exe
"""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "71bf7672c77836e8103c79153db37c1f03d9806ac20d8cb6fd81dff29f388cf7"
CHANGED = {'project.binary','game/themes/medium.gdc'} | {
    f'game/themes/medium_{k}_{detail}.bin' for k in range(7)
    for detail in ("near","far","motion") if k in (4,5) or detail=="motion" or (detail=="far" and k!=2)}


def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    assert patch['project.binary'] == files['project.binary'].replace(b'M5.21.7', b'M5.21.8')
    print('changed',sorted(k for k,v in patch.items() if v != files.get(k) and not k.startswith('.godot/')))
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
