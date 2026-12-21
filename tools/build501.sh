#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
touch build/.gdignore
python3 tools/terrain.py
python3 tools/jade.py
python3 tools/hero_paths.py
python3 tools/atlas.py
python3 tools/chengdu.py
python3 tools/mods.py
python3 tools/font.py "${CJK_FONT:-/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc}"
python3 tools/ui_font.py "${UI_FONT:-/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc}"
godot --headless --editor --import
timeout 160 godot --headless --script tools/han532.gd 2>&1 | tee build/han.log
grep -q "PASS han532" build/han.log
timeout 160 godot --headless --script tools/standards533.gd 2>&1 | tee build/standards.log
grep -q "PASS standards533" build/standards.log
timeout 160 godot --headless --script tools/cloth534.gd 2>&1 | tee build/cloth.log
grep -q "PASS cloth534" build/cloth.log
timeout 160 godot --headless --script tools/banners544.gd 2>&1 | tee build/banners.log
grep -q "PASS banners544" build/banners.log
timeout 160 godot --headless --script tools/fiscal541.gd 2>&1 | tee build/fiscal.log
grep -q "PASS fiscal541" build/fiscal.log
timeout 160 godot --headless --script tools/settlements542.gd 2>&1 | tee build/settlements.log
grep -q "PASS settlements542" build/settlements.log
timeout 160 godot --headless --script tools/produce531.gd 2>&1 | tee build/produce.log
grep -q "PASS produce531" build/produce.log
godot --headless --script tools/jade511.gd 2>&1 | tee build/jade.log
grep -q "PASS Jade" build/jade.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/jade.log; then exit 1; fi
godot --headless -- --test 2>&1 | tee build/test.log
for part in timber hero481 "formation trials" "formation city" blockade recruitment grounding menus alliances fronts peace minimap finish painted contract heroic styles maneuver flag formations fieldhud fieldart prisoners ammunition commandloss bombard talents gates ford arrears wages supply demonstration cadres branches occupancy auxiliaries cohorts realtime manual defenses artwork treasury payroll renown frontlines governor chronicle chronicles development reserves citytabs rest transfers squads camera navigation registry scenarios atlas archives ferries economy guarantee reserves_ui siege growth interface guidance intelligence roster draft gauges portraits controls deployments recovery immediate phases turns march governance agenda external geography crossing regent outcomes; do grep -q "PASS $part" build/test.log; done
for faction in wei shu wu; do grep -q "PASS deployments $faction " build/test.log; done
if grep -qE 'SCRIPT ERROR|ERROR:' build/test.log; then exit 1; fi
godot --headless --script tools/formation_sim.gd 2>&1 | tee build/formation.log
grep -q "PASS 4400" build/formation.log
godot --headless --script tools/regions482.gd 2>&1 | tee build/regions482.log
grep -q "PASS regions482" build/regions482.log
godot --headless --script tools/routes483.gd 2>&1 | tee build/routes483.log
grep -q "PASS routes483" build/routes483.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/regions482.log build/routes483.log; then exit 1; fi
godot --headless --script tools/ferries484.gd 2>&1 | tee build/ferries484.log
grep -q "PASS ferries484" build/ferries484.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/ferries484.log; then exit 1; fi
godot --headless --script tools/rivers486.gd 2>&1 | tee build/rivers486.log
grep -q "PASS rivers486" build/rivers486.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/rivers486.log; then exit 1; fi
godot --headless --script tools/hetao487.gd 2>&1 | tee build/hetao487.log
grep -q "PASS hetao487" build/hetao487.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/hetao487.log; then exit 1; fi
for suite in formation4910 commanders4910 siege4910 cavalry4911 cavalry_sim cavalry_mix4911; do
 timeout 600 godot --headless --script "tools/$suite.gd" 2>&1 | tee "build/$suite.log"
 if grep -qE 'SCRIPT ERROR|ERROR:' "build/$suite.log"; then exit 1; fi
done
grep -q 'PASS formation4910' build/formation4910.log
grep -q 'PASS 14000' build/commanders4910.log
grep -q 'PASS 2000' build/siege4910.log
grep -q 'PASS cavalry4911' build/cavalry4911.log
grep -q 'PASS 11256' build/cavalry_sim.log
grep -q "PASS 2800" build/cavalry_mix4911.log
timeout 900 godot --headless --script tools/economy4912.gd 2>&1 | tee build/economy4912.log
grep -q 'PASS economy4912' build/economy4912.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/economy4912.log; then exit 1; fi
timeout 120 godot --headless --script tools/coast4913.gd 2>&1 | tee build/coast4913.log
grep -q 'PASS coast4913 18' build/coast4913.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/coast4913.log; then exit 1; fi
timeout 120 godot --headless --script tools/coast4914.gd 2>&1 | tee build/coast4914.log
grep -q 'PASS coast4914 72 gate trips, 468 voyages' build/coast4914.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/coast4914.log; then exit 1; fi
timeout 120 godot --headless --script tools/pass4915.gd 2>&1 | tee build/pass4915.log
grep -q 'PASS pass4915' build/pass4915.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/pass4915.log; then exit 1; fi
timeout 120 godot --headless --script tools/war4917.gd 2>&1 | tee build/war4917.log
grep -q 'PASS war4917' build/war4917.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/war4917.log; then exit 1; fi
python3 tools/architecture410.py
for suite in architecture410 perf410 ai411 campaign411 league411 realtime411 perf411 ruler412 ui412 tiers412 campaign412 realtime412 forecast412; do
 timeout 600 godot --headless --script "tools/$suite.gd" 2>&1 | tee "build/$suite.log"
 grep -q "PASS $suite" "build/$suite.log"
 if grep -qE 'SCRIPT ERROR|ERROR:' "build/$suite.log"; then exit 1; fi
done
timeout 90 godot --headless --script tools/breakout546.gd 2>&1 | tee build/breakout546.log
grep -q "PASS breakout546" build/breakout546.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/breakout546.log; then exit 1; fi
for test in rules5510 siege5413 appeal5412 dispatch5411 wall5410 siege548 mirrored548; do
 timeout 260 godot --headless --script "tools/$test.gd" -- bots 2>&1 | tee "build/$test.log"
 grep -q "PASS $test" "build/$test.log"
 if grep -qE "SCRIPT ERROR|ERROR:|FAIL " "build/$test.log"; then exit 1; fi
done
timeout 90 godot --headless --script tools/autosave549.gd 2>&1 | tee build/autosave549.log
grep -q "PASS autosave549" build/autosave549.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/autosave549.log; then exit 1; fi
timeout 90 godot --headless --script tools/focus547.gd 2>&1 | tee build/focus547.log
grep -q "PASS focus547" build/focus547.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/focus547.log; then exit 1; fi
timeout 90 godot --headless --script tools/command545.gd 2>&1 | tee build/command545.log
grep -q "PASS command545" build/command545.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/command545.log; then exit 1; fi
timeout 180 godot --headless --script tools/hex501.gd 2>&1 | tee build/hex501.log
grep -q "HEX PASS" build/hex501.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/hex501.log; then exit 1; fi
timeout 120 godot --headless --script tools/aid502.gd 2>&1 | tee build/aid502.log
grep -q "PASS aid502" build/aid502.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/aid502.log; then exit 1; fi
timeout 120 godot --headless --script tools/visual503.gd 2>&1 | tee build/visual503.log
grep -q "PASS visual503" build/visual503.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/visual503.log; then exit 1; fi
timeout 120 godot --headless --script tools/hero504.gd 2>&1 | tee build/hero504.log
grep -q "PASS hero504" build/hero504.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/hero504.log; then exit 1; fi
timeout 180 godot --headless --script tools/depth521.gd 2>&1 | tee build/depth521.log
grep -q "PASS depth521" build/depth521.log
if grep -qE "SCRIPT ERROR|ERROR:|FAIL " build/depth521.log; then exit 1; fi
godot --headless --script tools/terrain5610.gd
godot --headless --export-release Win64 build/SanGuo-M5.6.10.exe
python3 - <<'PY'
from zipfile import ZipFile, ZIP_DEFLATED
from pathlib import Path
import hashlib
exe=Path("build/SanGuo-M5.6.10.exe")
raw=exe.read_bytes()
assert raw[:2]==b"MZ" and raw[int.from_bytes(raw[60:64],"little"):][:6]==b"PE\0\0d\x86"
for item in ("game/themes/jade/sites.bin","game/themes/jade/districts.bin","data/visitors.json","data/menu_hero.bin","data/menu_icons.bin","data/map_styles.json","data/talents.json","data/legions.json","data/cities.json","data/city_rules.json","data/growth.json","data/portraits.json","data/height30.bin","data/world.json","data/campaign.json","data/eras.json","data/atlas.json","data/models.json","data/rules.json"):assert Path(item).read_bytes() in raw
name=Path("三国乱世-M5.6.10-Windows.zip")
with ZipFile(name,"w",ZIP_DEFLATED,compresslevel=6) as z:
 import json
 for key,pack in json.loads(Path("data/map_styles.json").read_text()).items():
  z.writestr("themes/"+key+"/theme.json",json.dumps(pack,ensure_ascii=False,indent=2))
 for p in [exe,Path("docs/游戏设计.md"),Path("docs/开发规划.md"),Path("docs/M4.3.15-群雄起兵.md"),Path("docs/M4.3.14-势力地图与战役档案.md"),Path("docs/M4.3.13-轻简内政.md"),Path("docs/M4.3.12-势力配色与山河.md"),Path("docs/M4.3.7-锦绣山河.md"),Path("docs/M4.3.6-战斗接口标准化.md"),Path("docs/M4.3.5-英雄战纪.md"),Path("docs/M4.3.4-山河四景.md"),Path("docs/M4.2.4-列阵争锋.md"),Path("docs/M4.2.0.3-军令与俘将.md"),Path("docs/M4.2.0.2-军心与石弹.md"),Path("docs/M4.2.0.1-投石破城.md"),Path("docs/M4.2.0-关河争锋.md"),Path("docs/M4.1.7.1-欠饷与逃兵.md"),Path("docs/M4.1.7-军粮与溃散.md"),Path("docs/M4.1.6-百人方阵.md"),Path("docs/M4.0-临阵指挥.md"),Path("docs/M3.3-山河新貌.md"),Path("docs/M3.1.6.10-国库与名将.md"),Path("docs/M3.1.6.9-前线布防.md"),Path("docs/M3.1.6.8-太守与战报.md"),Path("docs/M3.1.6.7-城市自发展.md"),Path("docs/M3.1.6.6-城内整备.md"),Path("docs/M3.1.6.5-驻城调配.md"),Path("docs/M3.1.6.4-整队驻城.md"),Path("docs/M3.1.6.3-远景与移屏.md"),Path("docs/M3.1.6.2-渡口争夺.md"),Path("docs/M3.1.6.1-天下耳目.md"),Path("试玩说明.txt"),Path("docs/M3.1.6-城郭与军备.md"),Path("docs/M3.1-将星初耀.md"),Path("docs/M3.0.13-墨金军令.md"),Path("docs/M3.0.12-知人善任.md"),Path("docs/M3.0.11-敌情快报.md"),Path("docs/M3.0.10-武将名册.md"),Path("docs/M3.0.9-点将出征.md"),Path("docs/M3.0.8-军情一览.md"),Path("docs/M3.0.7-武将绘卷.md"),Path("docs/M3.0.6-敌军动向.md"),*Path("art").glob("*.txt")]:
  z.write(p,p.name)
 z.write("docs/M4.7.1-军阵试玩测试.md","M4.7.1-军阵试玩测试.md")
 z.write("docs/M4.8.1-地图测试.md","M4.8.1-地图测试.md")
 z.write("docs/M4.8.2-地域与交互测试.md","M4.8.2-地域与交互测试.md")
 z.write("docs/M4.8.3-山河路网与森林测试.md","M4.8.3-山河路网与森林测试.md")
 z.write("docs/M4.8.4-渡口测试.md","M4.8.4-渡口测试.md")
 z.write("docs/M4.8.5-渡口悬停与林冠测试.md","M4.8.5-渡口悬停与林冠测试.md")
 z.write("docs/M4.8.6-河名悬停测试.md","M4.8.6-河名悬停测试.md")
 z.write("docs/M4.8.7-河套三城测试.md","M4.8.7-河套三城测试.md")
 z.write("docs/M4.9.10-军阵与武将技测试.md","M4.9.10-军阵与武将技测试.md")
 z.write("docs/M4.9.11-骑兵平衡测试.md","M4.9.11-骑兵平衡测试.md")
 z.write("docs/M4.9.12-军费与供养测试.md","M4.9.12-军费与供养测试.md")
 z.write("docs/M4.9.13-关隘与海港测试.md","M4.9.13-关隘与海港测试.md")
 z.write("docs/M4.9.14-关隘与沿海航路测试.md","M4.9.14-关隘与沿海航路测试.md")
 z.write("docs/M4.9.15-六关与三城测试.md","M4.9.15-六关与三城测试.md")
 z.write("docs/M4.9.16-三城近景测试.md","M4.9.16-三城近景测试.md")
 z.write("docs/M4.9.17-宣战测试.md","M4.9.17-宣战测试.md")
 z.write("docs/M4.10.10-架构重构与测试.md","M4.10.10-架构重构与测试.md")
 z.write("docs/M4.11.10-AI架构与测试.md","M4.11.10-AI架构与测试.md")
 z.write("docs/M4.12.10-AI难度与君主测试.md","M4.12.10-AI难度与君主测试.md")
 z.write("docs/M4.14.10-手机横屏测试.md","M4.14.10-手机横屏测试.md")
 z.write("docs/M4.13.10-双版本测试.md","M4.13.10-双版本测试.md")
 z.write("docs/M5.0.1-六角战场测试.md","M5.0.1-六角战场测试.md")
 z.write("docs/M5.0.2-入口测试.md","M5.0.2-入口测试.md")
 z.write("docs/M5.0.3-战场表现测试.md","M5.0.3-战场表现测试.md")
 z.write("docs/M5.0.4-武将刀弓测试.md","M5.0.4-武将刀弓测试.md")
 z.write("docs/M5.1.1-青绿沙盘测试.md","M5.1.1-青绿沙盘测试.md")
 z.write("docs/M5.2.1-立体战场测试.md","M5.2.1-立体战场测试.md")
 z.write("docs/M5.2.2-地表测试.md","M5.2.2-地表测试.md")
 z.write("docs/M5.2.3-行军测试.md","M5.2.3-行军测试.md")
 z.write("docs/M5.6.10-地形测试.md","M5.6.10-地形测试.md")
 z.write("docs/M5.5.10-经济测试.md","M5.5.10-经济测试.md")
 z.write("docs/M5.4.13-持续围城测试.md","M5.4.13-持续围城测试.md")
 z.write("docs/M5.3.1-资源景观测试.md","M5.3.1-资源景观测试.md")
 z.write("docs/M5.2.4-攻击测试.md","M5.2.4-攻击测试.md")
with ZipFile(name) as z:
 assert z.testzip() is None and z.read(exe.name)==raw
 print(z.namelist(),name.stat().st_size,hashlib.sha256(name.read_bytes()).hexdigest())
PY
