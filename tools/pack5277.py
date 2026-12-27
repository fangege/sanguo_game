"""Build M5.27.7 using the verified M5.27.6 Windows distribution."""
import struct
import sys
from hashlib import md5, sha256
from pathlib import Path
from repack5911 import entries

PREVIOUS = "d7d8b6d19793c28932469f2147ee97c87b808fe79fc6658d4ac38b7879903f26"
SCRIPTS = ["hud", "portraits5277", "hex/themes/jade", "ui/lords"]
def pack(source, update, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == PREVIOUS
    size, magic = struct.unpack_from('<Q4s', runner, len(runner)-12)
    original = runner[-12-size:-12]
    fresh = update.read_bytes()
    assert magic == b'GDPC' and fresh[:32] == original[:32]
    files, patch = entries(original), entries(fresh)
    changes = {"game/"+s+ext for s in SCRIPTS for ext in [".gdc",".gd.remap"]}
    assert b"M5.27.6" in files["project.binary"]
    files["project.binary"] = files["project.binary"].replace(b"M5.27.6", b"M5.27.7")
    import json
    manifest = "data/portraits5277.json"
    changes.add(manifest)
    roster = json.loads(files["data/gallery5230.json"])
    classic = json.loads(files["data/portraits.json"])
    new = json.loads(patch[manifest])
    assert len(classic) == 110 and len(roster) == 400
    assert set(new) == set(roster) - set(classic)
    assert sorted(row["slot"] for row in new.values()) == list(range(1,291))
    hashes = set()
    for person, row in new.items():
        assert roster[person][0] == row["model"]
        target = "game/gallery/ink5277_%03d.bin" % row["slot"]
        assert target not in files and patch[target][8:12] == b"WEBP"
        hashes.add(sha256(patch[target]).digest())
        changes.add(target)
    assert len(hashes) == 290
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
