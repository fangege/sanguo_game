"""Build versioned releases up to M5.21.2 with the validated Windows runtime and original art.
python tools/pack5181.py SanGuo-M5.21.1.exe fresh.pck release.pck
python tools/embed5610.py SanGuo-M5.21.1.exe release.pck SanGuo-M5.21.2.exe
"""
from hashlib import md5, sha256
from pathlib import Path
import struct
import sys
from repack5911 import entries


def pack(source, exported, destination):
    runner = source.read_bytes()
    assert sha256(runner).hexdigest() in {
        "09e6f7cef81b4e56278ebe365f1d6772f148ad524f0a12e9f8b8b223c641fa27",
        "fb6253320215df2c539a2e43891f5e40364d8305671e5fb8fddf92578268dc6f",
        "585332910bd937d5aa7b6ae2a943ff2389f7d59b2173fb633fb8f8841c017b81",
        "bcd4ca9cf8129fbca598347718a74e8257a02795d92b7ee7ff085ed8df484a39",
        "35590923c1c0bebcb5f9ce40ff76c0587cfb026aa3f980784d9e35f4f9007f9d",
        "ccb9dcda081f6b45748b4af0dddbbd3856731f68749aca8231cf1ce24f8077d1",
        "876829ae278d4d7ce930b7cee262c705f39c6ac51f385cd0da44ca3ce8c19a26",
        "8689e27733e682b99d259898b50f5bedc82154a0885673278cbfdb0d5123d3e3",
        "3ffca7610459dd7aed08797b177565535664d673278b15e9bb5847f9d0800fca",
        "587a2370a3f888b28f554f94c5f9b9964253fdb1b1d9438c9f18f5ef5eadf407",
        "2a7a7bc3bece3ba26b1cf0d4f796b2b23be9214e294f6b79c631006b86acb07f",
        "fd92d4853b25598dfc015bce3fad6a58141f2e2b5ed494ffbd9e58b64c0767ff",
        "ba453db71e73ece1320005d95a66ff937b312fd51bb6ac0b29d680443e19d6e2",
        "4fd4f81c856e131d5ff882901617f412815db9f4da098284d4ea09bce5335984",
    }
    size, magic = struct.unpack_from("<Q4s", runner, len(runner) - 12)
    previous = runner[-12-size:-12]
    fresh = exported.read_bytes()
    assert magic == b"GDPC" and previous[:32] == fresh[:32]
    old, files = entries(previous), entries(fresh)
    assert any(v in files["project.binary"] for v in (b"M5.18.1", b"M5.18.3", b"M5.18.5", b"M5.18.6", b"M5.19.1", b"M5.19.2", b"M5.19.3", b"M5.19.4", b"M5.19.5", b"M5.19.6", b"M5.19.7", b"M5.19.8", b"M5.19.9", b"M5.20.0", b"M5.21.0", b"M5.21.1", b"M5.21.2"))
    if any(v in files["project.binary"] for v in (b"M5.19.4", b"M5.19.5", b"M5.19.6", b"M5.19.7", b"M5.19.8", b"M5.19.9", b"M5.20.0", b"M5.21.0", b"M5.21.1", b"M5.21.2")):
        for lod in ("near", "far"):
            assert files[f"game/themes/chique135_{lod}.res"]
    if any(v in files["project.binary"] for v in (b"M5.19.5", b"M5.19.6", b"M5.19.7", b"M5.19.8", b"M5.19.9", b"M5.20.0", b"M5.21.0", b"M5.21.1", b"M5.21.2")):
        for name in ("knight_arm", "knight_body", "knight_leg", "horse", "shield_body", "shield_arm", "shield_leg"):
            assert files[f"game/hex/themes/guard_{name}.res"]
        assert files["game/hex/themes/hero.gdc"] and files["game/hex/themes/guard.gdshader"]
    if any(v in files["project.binary"] for v in (b"M5.19.7", b"M5.19.8", b"M5.19.9", b"M5.20.0", b"M5.21.0", b"M5.21.1", b"M5.21.2")):
        for unit in ("militia", "spear", "crossbow"):
            for part in ("body", "arm", "leg"):
                assert files[f"game/hex/themes/guard_{unit}_{part}.res"]
    if b"M5.21.2" in files["project.binary"]:
        assert files["game/hex/precinct.gdc"] and files["game/hex/fortress.gdshader"]
    if any(v in files["project.binary"] for v in (b"M5.21.1", b"M5.21.2")):
        assert files["game/hex/orders.gdc"]
    if any(v in files["project.binary"] for v in (b"M5.21.0", b"M5.21.1", b"M5.21.2")):
        assert files["game/hex/rampart.gdc"]
    if any(v in files["project.binary"] for v in (b"M5.20.0", b"M5.21.0", b"M5.21.1", b"M5.21.2")):
        for k in range(7):
            assert len(files[f"game/themes/medium_{k}_motion.bin"]) > 1024
    if any(v in files["project.binary"] for v in (b"M5.19.9", b"M5.20.0", b"M5.21.0", b"M5.21.1", b"M5.21.2")):
        for k in range(7):
            for level in ("near", "far"):
                assert files[f"game/themes/medium_{k}_{level}.bin"][:4] == b"ERA1"
        for name in ("medium.gdc", "medium.gdshader", "medium_mount.gdc"):
            assert files["game/themes/"+name]
    for key in ("board", "brain", "scene", "stage", "country", "ui", "themes/jade"):
        assert f"game/hex/{key}.gdc" in files
    for key in ("game/hex/scroll", "game/hex/pasture", "game/hex/brocade",
                "data/menu_realm", "data/menu_scroll_cards", "data/menu_era",
                "data/menu_lords", "data/menu_court"):
        assert files[key + ".bin"]
    # Keep the asset set intact, including two unreferenced legacy shaders.
    # Every script, scene, strategy table and project setting must come from the new export.
    for key in old.keys() - files.keys():
        assert key.startswith(("art/", ".godot/imported/")) or key in {
            "game/hex/soil.gdshader", "game/hex/stream.gdshader"}, key
        files[key] = old[key]
    for key in old:
        if key.startswith(("art/", ".godot/imported/")):
            # Linux imports may regenerate texture mipmaps, font data and UIDs.
            # This release changes no legacy art. Use the validated originals.
            if any(v in files["project.binary"] for v in (b"M5.19.4", b"M5.19.5", b"M5.19.7", b"M5.19.8", b"M5.19.9", b"M5.20.0", b"M5.21.0", b"M5.21.1", b"M5.21.2")):
                files[key] = old[key]
            assert old[key] == files[key]
    offset, = struct.unpack_from("<Q", fresh, 24)
    result = bytearray(fresh[:offset])
    table = bytearray(struct.pack("<I", len(files)))
    for key, data in sorted(files.items()):
        name = key.encode()
        name += bytes(-len(name) % 4)
        table += struct.pack("<I", len(name)) + name
        table += struct.pack("<QQ16sI", len(result)-offset, len(data), md5(data).digest(), 0)
        result += data
        result += bytes(-len(result) % 16)
    struct.pack_into("<Q", result, 32, len(result))
    result += table
    assert entries(bytes(result)) == files
    destination.write_bytes(result)
    print("PASS", len(files), "entries", sha256(result).hexdigest())


if __name__ == "__main__":
    pack(*map(Path, sys.argv[1:]))
