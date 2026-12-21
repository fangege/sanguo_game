"""Keep M5.9.10's imported art intact when rebuilding the M5.9.11 Windows pack.
python tools/repack5911.py old.exe exported.pck release.pck
Then run tools/embed5610.py old.exe release.pck new.exe.
"""
from hashlib import md5, sha256
from pathlib import Path
import struct
import sys

BASE = "ee7ff9ca775bd94463fdcde4fb588fc836a5bd3cc315845d60cb48d5796ee7f7"
UPDATES = {"project.binary"} | {"game/" + path + ".gdc" for path in (
    "battle/formation", "battle/formation_ui", "hex/board", "strategy/blockade",
    "strategy/campaign", "turns", "ui/dialogs", "ui/popups"
)}


def entries(pack):
    assert pack[:4] == b"GDPC"
    offset, i = struct.unpack_from("<QQ", pack, 24)
    count, = struct.unpack_from("<I", pack, i)
    i += 4
    files = {}
    for _ in range(count):
        size, = struct.unpack_from("<I", pack, i)
        i += 4
        name = pack[i:i+size].rstrip(b"\0").decode()
        i += size
        pos, length, checksum, flags = struct.unpack_from("<QQ16sI", pack, i)
        i += 36
        data = pack[offset+pos:offset+pos+length]
        assert not flags and md5(data).digest() == checksum and name not in files, name
        files[name] = data
    return files


def build(source, exported, dest):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() == BASE and runner[-4:] == b"GDPC"
    size, = struct.unpack_from("<Q", runner, len(runner)-12)
    original = runner[-12-size:-12]
    pack = exported.read_bytes()
    assert original[:32] == pack[:32]
    old, new = entries(original), entries(pack)
    assert old.keys() <= new.keys()
    assert {k for k in new if k.endswith(".gdc") and new[k] != old.get(k)} == UPDATES - {"project.binary"}
    assert b"M5.9.11" in new["project.binary"]
    offset, = struct.unpack_from("<Q", original, 24)
    result = bytearray(original[:offset])
    index = bytearray(struct.pack("<I", len(old)))
    for key, item in old.items():
        data = new[key] if key in UPDATES else item
        name = key.encode()
        name += bytes(-len(name) % 4)
        index += struct.pack("<I", len(name)) + name
        index += struct.pack("<QQ16sI", len(result)-offset, len(data), md5(data).digest(), 0)
        result += data
        result += bytes(-len(result) % 16)
    struct.pack_into("<Q", result, 32, len(result))
    result += index
    actual = entries(bytes(result))
    assert {k for k in actual if actual[k] != old[k]} == UPDATES
    dest.write_bytes(result)
    print("PASS restored original assets", len(actual), "entries,", len(UPDATES), "changes")


if __name__ == "__main__":
    build(*map(Path, sys.argv[1:]))
