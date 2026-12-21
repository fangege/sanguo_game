"""Keep the previous Windows build's imported art intact (M5.9.11 through M5.10.2).
python tools/repack5911.py old.exe exported.pck release.pck
Then run tools/embed5610.py old.exe release.pck new.exe.
"""
from hashlib import md5, sha256
from pathlib import Path
import struct
import sys

RELEASES = {
    "ee7ff9ca775bd94463fdcde4fb588fc836a5bd3cc315845d60cb48d5796ee7f7": (
        b"M5.9.11", ("battle/formation", "battle/formation_ui", "hex/board", "strategy/blockade",
                     "strategy/campaign", "turns", "ui/dialogs", "ui/popups")),
    "ba9af050d58de48cb787a159a9038c61aae9639fe2ef9031250b8c522a293793": (
        b"M5.9.12", ("blockade_test", "strategy/blockade", "ui/command_grid", "ui/selection_panel")),
    "67af365f6093fddffec31c6185c193f2f74f75eeadb08705cecba00fbb23f1ff": (
        b"M5.10.1", ("control/battles", "hex/country", "hex/scene", "hex/stage", "hex/ui", "ui/menu",
                     "hex/themes/catalog", "hex/themes/classic", "hex/themes/jade", "hex/themes/landscape")),
    "499d97eb813cb6340e59171b5a0286bbf8f8d3249c83105225e6f32c870b1f4c": (
        b"M5.10.2", ("hex/country", "hex/stage", "hex/themes/classic", "hex/themes/jade", "hex/themes/landscape")),
}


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
    assert runner[-4:] == b"GDPC"
    version, paths = RELEASES[sha256(runner).hexdigest()]
    updates = {"project.binary"} | {"game/" + path + ".gdc" for path in paths}
    size, = struct.unpack_from("<Q", runner, len(runner)-12)
    original = runner[-12-size:-12]
    pack = exported.read_bytes()
    assert original[:32] == pack[:32]
    old, new = entries(original), entries(pack)
    assert old.keys() <= new.keys()
    assert {k for k in new if k.endswith(".gdc") and new[k] != old.get(k)} == updates - {"project.binary"}
    if version == b"M5.10.1":
        updates.update("game/" + path + ".gd.remap" for path in paths if path.startswith("hex/themes/"))
    if version in (b"M5.10.1", b"M5.10.2"):
        updates.update({"game/hex/themes/azure.gdshader", "game/hex/themes/meadow.gdshader"})
    files = {**old, **{key: new[key] for key in updates}}
    assert version in new["project.binary"]
    offset, = struct.unpack_from("<Q", original, 24)
    result = bytearray(original[:offset])
    index = bytearray(struct.pack("<I", len(files)))
    for key, data in files.items():
        name = key.encode()
        name += bytes(-len(name) % 4)
        index += struct.pack("<I", len(name)) + name
        index += struct.pack("<QQ16sI", len(result)-offset, len(data), md5(data).digest(), 0)
        result += data
        result += bytes(-len(result) % 16)
    struct.pack_into("<Q", result, 32, len(result))
    result += index
    actual = entries(bytes(result))
    assert {k for k in actual if actual[k] != old.get(k)} == updates
    dest.write_bytes(result)
    print("PASS restored original assets", len(actual), "entries,", len(updates), "changes")


if __name__ == "__main__":
    build(*map(Path, sys.argv[1:]))
