"""Rebuild the game pack from the M5.22.2 runtime and M5.23.0 presentation files.
The donor is checked before combining resources. No game data or executable code changes.
"""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "56971a29e68691e10a5601ef00861f839079918b91bf6a4624c3bd0efeca6975"
SCRIPTS = ["themes/medium_mount","themes/gallery_assets","themes/gallery_rider",
           "themes/hero_renderer","valley","hud","art_test","formations_test","battle/warfield",
           "battle/formation_field","hex/stage","hex/themes/hero","hex/themes/jade"]
def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    assert patch["project.binary"] == files["project.binary"].replace(b"M5.22.2",b"M5.23.0")
    changes = {"game/"+s+".gdc" for s in SCRIPTS}
    changes.update("game/themes/gallery_"+s+".gd.remap" for s in ["assets","rider"])
    changes.update({"game/themes/medium.gdshader","data/gallery5230.json","project.binary"})
    art = {k for k in patch if k.startswith("game/gallery/") and k.endswith(".bin")}
    assert len(art)==335, len(art)
    for key in sorted(changes|art):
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
