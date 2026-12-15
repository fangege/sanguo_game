#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
touch build/.gdignore
python3 tools/terrain.py
python3 tools/atlas.py
python3 tools/chengdu.py
python3 tools/mods.py
python3 tools/font.py "${CJK_FONT:-/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc}"
godot --headless --editor --import
godot --headless -- --test 2>&1 | tee build/test.log
grep -q 'PASS controls' build/test.log
grep -q "PASS overview" build/test.log
grep -q 'PASS M2.6' build/test.log
grep -q 'PASS crossing' build/test.log
grep -q 'PASS atlas' build/test.log
for part in M2.7 "M2.8 " M2.8.5 external; do grep -q "PASS $part" build/test.log; done
grep -q "PASS north" build/test.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/test.log; then exit 1; fi
godot --headless --export-release Win64 build/SanGuo-M2.8.5.exe
python3 - <<'PY'
from zipfile import ZipFile, ZIP_DEFLATED
from pathlib import Path
import hashlib
exe=Path("build/SanGuo-M2.8.5.exe")
raw=exe.read_bytes()
assert raw[:2]==b"MZ" and raw[int.from_bytes(raw[60:64],"little"):][:6]==b"PE\0\0d\x86"
for item in ("data/height26.bin","data/world.json","data/campaign.json","data/atlas.json","data/models.json","data/rules.json"):assert Path(item).read_bytes() in raw
name=Path("三国乱世-M2.8.5-Windows.zip")
with ZipFile(name,"w",ZIP_DEFLATED,compresslevel=6) as z:
 for p in [exe,Path("试玩说明.txt"),Path("docs/M2.6-长江东行.md"),Path("docs/M2.6.1-山河舆图.md"),Path("docs/M2.8.5-锦官城.md"),*Path("art").glob("*.txt")]:
  z.write(p,p.name)
 for f in ("models.json","chengdu.glb","chengdu_far.glb"):
  z.write(Path("build/cities")/f,"cities/"+f)
with ZipFile(name) as z:
 assert z.testzip() is None and z.read(exe.name)==raw
 print(z.namelist(),name.stat().st_size,hashlib.sha256(name.read_bytes()).hexdigest())
PY
