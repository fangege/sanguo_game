"""Keep the previous Windows build's imported art intact (M5.9.11 through M5.16.5).
python tools/repack5911.py old.exe exported.pck release.pck
Then run tools/embed5610.py old.exe release.pck new.exe.
"""
from hashlib import md5, sha256
from pathlib import Path
import struct
import sys

RELEASES = {
    "711c77084830b633750630892d72906837c7497d6da12411e89d3badbbf190be": (
        b"M5.16.5", ("control/input_router", "guide", "strategy/muster", "strategy/regent", "ui/actions", "ui/popups")),
    "f7a1fa015266927c915f470a2213965049a29e6854732ecbda1bade98aa4cc4e": (
        b"M5.16.4", ("city_rules", "control/battles", "guide", "hex/board", "hud",
                     "strategy/blockade", "strategy/campaign", "strategy/difficulty", "strategy/encounter", "strategy/muster", "strategy/regent",
                     "strategy/settlement", "strategy/strategy_policy", "ui/actions", "ui/dialogs", "ui/popups")),
    "5c9a18d9961198adb79d7513ccf2077b5a25d1cc37ae9ad1da323729dbf7ae9c": (
        b"M5.16.3", ("hud", "ui/vault")),
    "a0bd2aeb41008fbac7af74d0a30df09a586918d671114df953bb31a9726820aa": (
        b"M5.16.2", ("city_rules", "hud", "strategy/armory", "ui/menu", "ui/vault")),
    "d85dc5f54106ed7356ce0769577837cac8cee2af1c1b4648f705fbde3def12c3": (
        b"M5.16.1", ("controls_test", "growth", "guide", "hex/board", "hex/stratagems", "hex/ui",
                     "hud", "strategy/armory", "strategy/campaign", "strategy/encounter",
                     "strategy/recruitment", "ui/actions", "ui/menu", "ui/popups", "ui/vault")),
    "a6c56efa76a6ac380ca14faf0679742981d0820762f2122dc8c99beba78a7946": (
        b"M5.15.4", ("city_rules", "corps", "hex/board", "shared/contract", "strategy/campaign",
                     "strategy/encounter", "strategy/settlement", "ui/popups")),
    "9553cbe9003cc3b36c551662ea5e481593242ce7006971ec95a790fc012eef64": (
        b"M5.15.3", ("hex/board", "hex/brain", "hex/stratagems")),
    "2ecf10f75c955ecd9869ec88262ee3c29b0d36131192699c82939fa5d6653d15": (
        b"M5.15.2", ("hex/ui", "hex/themes/jade")),
    "4af952fb46654d7a30e96c0b42bb9f10645edaedb575e3ca9a6e099234c5662f": (
        b"M5.15.1", ("control/battles", "hex/brain", "hex/stratagems", "hex/ui", "hex/themes/jade")),
    "9ba070c22ad1f6f360f5802e589c8adeff7335807b7c3d2cf52bdec80628d30a": (
        b"M5.14.6", ("hud", "registry_test", "themes/geography")),
    "928e8f293367f0a65d32c3c4a15c5a17a637c03ff7a8ea745a87063746adb37f": (
        b"M5.14.5", ("atlas_test", "control/orders", "control/selection", "hud", "strategy/campaign",
                     "strategy/frontier", "themes/geography")),
    "800628e4c27fe60b7f4859d2ddeca7802867f6d2114900ceb13d98e0a5f941eb": (
        b"M5.14.4", ("atlas_test", "control/orders", "hud", "strategy/campaign", "strategy/frontier", "themes/geography")),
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
    "e51f7a322725aea4da57d04fa47868c3d65532e04f2c24f1c69b0ed005091b9b": (
        b"M5.10.3", ("hex/country", "hex/stage", "hex/ui", "hex/themes/classic", "hex/themes/jade",
                     "hex/themes/landscape", "hex/themes/legion")),
    "87bacd96f3af63811dc7cba32f1a675a46537d2c9c5608e844186c62fdb1f570": (
        b"M5.10.4", ("hex/country", "hex/stage", "hex/themes/catalog", "hex/themes/ink", "hex/themes/jade",
                     "hex/themes/landscape", "hex/themes/legion", "hex/themes/scroll_land", "ui/menu")),
    "4fda0e195975ef3ffac55d187aec4e4e98035973787e21dc31f199851eae16ec": (
        b"M5.11.1", ("control/selection", "grounding_test", "hud", "styles_test", "themes/registry",
                     "themes/scroll/renderer", "ui/menu", "ui/menu_skin", "ui/selection_panel", "valley")),
    "5694f6684b7824e00fdc768b3889c4471d7d97004136421cd7835bbb4226da78": (
        b"M5.11.2", ("atlas_test", "control/orders", "hud", "rankings", "shared/terrain",
                     "strategy/campaign", "strategy/frontier", "ui/territories")),
    "447785ddd350e448ca150c3cb4837e494f53f5985067981a80929d0d38cd2570": (
        b"M5.11.3", ("hex/board", "hex/scene", "hex/stage", "hex/themes/jade", "hex/ui")),
    "ed35b1b860ea31742cb7e88f39e4849080929048308ca02d4394c151c76003ee": (
        b"M5.12.1", ("hex/board", "hex/brain", "hex/scene", "hex/stage", "hex/themes/jade", "hex/ui")),
    "f8b9db083d98b2c32ae3ed915ecee3f510bdc6c8ff9dea294bc4fd2e23c49549": (
        b"M5.12.2", ("hex/board", "hex/brain", "hex/scene", "hex/stage", "hex/themes/jade", "hex/ui")),
    "eb6029e8556eaf9c836b57d37da1f52e547d1bd1a9bcbd157c7cb36e9c8ec969": (
        b"M5.12.3", ("hex/board", "hex/brain", "hex/scene", "hex/stage", "hex/themes/jade", "hex/ui")),
    "485270cefb11705ed0164ebfed66c573e3da285160d3ebb88d669215299a7c78": (
        b"M5.12.4", ("control/battles", "hex/board", "hex/brain", "hex/scene", "hex/stage", "hex/themes/jade", "hex/ui")),
    "5a096cc2696b0da264693a52a5209a2dab29a31d83ec41a99ab8b7baebf06a5e": (
        b"M5.12.5", ("archives", "control/battles", "hex/board", "hex/themes/jade", "hud", "main", "ui/actions")),
    "093f59033ab8aa44bf429f68cbc52b5273f4ac64675bf264883690ea6d662f8b": (
        b"M5.13.1", ("control/battles", "hex/board", "hex/brain", "hex/stratagems", "hex/tactic_fx",
                     "hex/ui", "hex/scene", "hex/stage", "hex/themes/jade")),
    "1c7ac9537b5589d2248d49a87380a86940319aac24cc3c65e9ff8106c6423bc0": (
        b"M5.14.1", ("control/input_router", "control/selection", "controls_test", "eras_test", "formation_test",
                     "hud", "main", "styles_test", "themes/scroll/peaks", "themes/scroll/renderer",
                     "ui/actions", "ui/era_scroll", "valley")),
    "8bd57aa144bf6cb7aaa16292b0da083cec57e854a2f1e76e4f067674cb31f614": (
        b"M5.14.2", ("control/input_router", "controls_test", "eras_test", "hud", "main",
                     "themes/scroll/peaks", "themes/scroll/renderer", "themes/scroll/garden",
                     "themes/scroll/precinct", "ui/actions", "ui/lords")),
    "a9afd9f820659c5000c47c6c5c9842030a0f85a4539546d314314638f0667ce8": (
        b"M5.14.3", ("hud", "strategy/campaign", "themes/geography", "themes/scroll/peaks", "valley")),
}


CLASSIC = {"game/hex/soil.gdshader", "game/hex/stream.gdshader",
           "game/hex/themes/classic.gdc", "game/hex/themes/classic.gd.remap"}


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
    # City sources are ignored by git. Preserve their verified imports and
    # only the exact compiled resources those imports reference in the runner.
    cities = {k for k in old if k.startswith("art/cities/") and k.endswith(".import")}
    linked = {line.split('"')[1][6:] for k in cities for line in old[k].decode().splitlines()
              if line.startswith('path="res://.godot/imported/')}
    missing = old.keys() - new.keys()
    removed = CLASSIC if version == b"M5.10.4" else set()
    assert removed <= missing
    if version in (b"M5.15.1", b"M5.15.2", b"M5.15.3", b"M5.15.4", b"M5.16.1", b"M5.16.2", b"M5.16.3", b"M5.16.4", b"M5.16.5"):
        # A code-only export may omit art imports. The hash-pinned pack supplies them.
        assert all((k.startswith("art/") and k.endswith(".import")) or
                   (k.startswith(".godot/imported/") and k.endswith((".scn", ".ctex", ".fontdata")))
                   for k in missing)
    else:
        assert missing <= cities | linked | removed, missing - cities - linked - removed
    assert {k for k in new if k.endswith(".gdc") and new[k] != old.get(k)} == updates - {"project.binary"}
    if version == b"M5.16.1":
        updates.update({"game/strategy/armory.gd.remap", "game/ui/vault.gd.remap"})
    if version == b"M5.10.1":
        updates.update("game/" + path + ".gd.remap" for path in paths if path.startswith("hex/themes/"))
    if version in (b"M5.10.1", b"M5.10.2"):
        updates.update({"game/hex/themes/azure.gdshader", "game/hex/themes/meadow.gdshader"})
    if version == b"M5.10.3":
        updates.update({"game/hex/themes/legion.gd.remap", "game/hex/themes/meadow.gdshader",
                        "game/hex/themes/cliffs.gdshader",
                        "game/hex/pasture.bin", "game/hex/brocade.bin"})
    if version == b"M5.10.4":
        updates.update({"game/hex/themes/ink.gd.remap", "game/hex/themes/scroll_land.gd.remap",
                        "game/hex/themes/silk.gdshader", "game/hex/themes/azurite.gdshader",
                        "game/hex/scroll.bin"})
    if version == b"M5.11.1":
        updates.update({"data/map_styles.json", "data/menu_realm.bin", "data/menu_scroll_cards.bin",
                        "game/themes/map_finish.gdshader", "game/themes/scroll/renderer.gd.remap",
                        "game/themes/scroll/land.gdshader", "game/themes/scroll/brush.gdshader",
                        "game/water.gdshader"})
    if version == b"M5.11.2":
        updates.update({"game/ui/territories.gd.remap", "game/strategy/frontier.gd.remap",
                        "game/earth.gdshader", "game/themes/jade/land.gdshader",
                        "game/themes/hero_land.gdshader", "game/themes/scroll/land.gdshader"})
    if version == b"M5.13.1":
        updates.update({"game/hex/stratagems.gd.remap", "game/hex/tactic_fx.gd.remap"})
    if version == b"M5.14.1":
        updates.update({"game/ui/era_scroll.gd.remap", "game/themes/scroll/peaks.gd.remap",
                        "game/themes/scroll/peaks.gdshader", "game/themes/scroll/keep.gdshader",
                        "game/themes/scroll/wood.gdshader", "data/menu_era.bin"})
    if version == b"M5.14.2":
        updates.update({"game/themes/scroll/garden.gd.remap", "game/themes/scroll/precinct.gd.remap",
                        "game/ui/lords.gd.remap", "data/menu_lords.bin", "data/menu_court.bin",
                        "game/themes/scroll/land.gdshader", "game/themes/scroll/wood.gdshader",
                        "game/themes/scroll/peaks.gdshader", "game/themes/scroll/keep.gdshader",
                        "game/water.gdshader"})
    if version == b"M5.14.6":
        updates.update({"data/world.json", "game/themes/waterscape.gdshaderinc"})
    if version == b"M5.14.5":
        updates.add("data/world.json")
    if version == b"M5.14.4":
        updates.update({"data/world.json", "game/themes/waterscape.gdshaderinc",
                        "game/themes/hero_land.gdshader", "game/themes/jade/land.gdshader"})
    if version == b"M5.14.3":
        updates.update({"data/world.json", "data/campaign.json", "game/themes/geography.gd.remap",
                        "game/themes/waterscape.gdshaderinc", "game/themes/hero_land.gdshader",
                        "game/themes/jade/land.gdshader", "game/themes/scroll/land.gdshader"})
    files = {k: v for k, v in old.items() if k not in removed}
    files.update({key: new[key] for key in updates})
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
    assert old.keys() - actual.keys() == removed
    assert all(actual[k] == old[k] for k in cities | linked)
    dest.write_bytes(result)
    print("PASS restored original assets", len(actual), "entries,", len(updates), "changes")


if __name__ == "__main__":
    build(*map(Path, sys.argv[1:]))
