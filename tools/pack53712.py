"""Build M5.37.12 using the verified M5.37.11 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "10c12e037e4b129b6dd9ff6b0c843ffe5e1a01ad617658e1a8dfb4b49ea2df98"
SCRIPTS = ['control/camera', 'control/freight_control', 'control/selection', 'freight_view', 'landing', 'life', 'themes/canopy', 'themes/jade/renderer', 'themes/jade/south', 'themes/produce', 'themes/scroll/renderer', 'themes/shoal', 'themes/standard_renderer', 'valley']
def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    changes.update(['game/earth.gdshader', 'game/themes/hero_land.gdshader', 'game/themes/jade/land.gdshader', 'game/themes/scroll/land.gdshader', 'game/themes/waterscape.gdshaderinc', 'game/water.gdshader', 'data/relief.bin'])
    assert b"M5.37.11" in files["project.binary"]
    # Use the encoded Godot settings, including string length and alignment.
    assert b"M5.37.12" in patch["project.binary"]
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
    # Preserve the verified Windows runner and adjust its PCK section length.
    base = len(runner)-size-12
    out = bytearray(runner[:base])+result
    out += bytes(-(len(out)+12)%8)
    out += struct.pack('<Q4s',len(out)-base,b'GDPC')
    pe, = struct.unpack_from('<I',out,60)
    assert out[pe:pe+4]==b'PE\0\0'
    headers = pe+24+struct.unpack_from('<H',out,pe+20)[0]
    for i in range(struct.unpack_from('<H',out,pe+6)[0]):
        j = headers+40*i
        if out[j:j+4]==b'pck\0':
            assert struct.unpack_from('<I',out,j+20)[0]==base
            struct.pack_into('<I',out,j+16,len(out)-base)
            break
    else:
        raise ValueError('Missing PCK section')
    assert entries(out[base:-12])==files
    dest.write_bytes(out)
    print('PASS', len(files), 'entries', sha256(out).hexdigest())


if __name__ == '__main__':
    pack(*map(Path, sys.argv[1:]))
