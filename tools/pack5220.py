"""M5.22.0: export ui.gd, themes/jade.gd, battle_sound.gd and the private
SFX-001.bin ... SFX-017.bin MP3s under game/hex/ in a minimal Godot 4.8 project
using project.godot and export_presets.cfg. Keep original runner and art.
python tools/pack5220.py SanGuo-M5.21.9.exe audio.pck battle.pck
python tools/embed5610.py SanGuo-M5.21.9.exe battle.pck SanGuo-M5.22.0.exe
"""
import json
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = 'f8e052cafd0970099e921966192aac1a36edef2a2eeb24ae78a624fae11563d0'
CHANGED = {'project.binary', 'game/hex/ui.gdc', 'game/hex/themes/jade.gdc'}
AUDIO = {'game/hex/'+item['id']+'.bin':item['sha256'] for item in
         json.loads(Path(__file__).with_name('audio5220.json').read_text(encoding='utf8'))}
ADDED = {'game/hex/battle_sound.gdc', 'game/hex/battle_sound.gd.remap'} | AUDIO.keys()


def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    assert patch['project.binary'] == files['project.binary'].replace(b'M5.21.9', b'M5.22.0')
    assert {k for k, v in patch.items() if not k.startswith('.godot/') and v != files.get(k)} == CHANGED | ADDED
    assert not (ADDED & files.keys()) and len(AUDIO) == 17
    for key, digest in AUDIO.items():
        assert sha256(patch[key]).hexdigest() == digest
    for key in CHANGED | ADDED:
        assert patch[key]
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
