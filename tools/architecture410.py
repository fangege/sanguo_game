"""Guard explicit Godot resource dependencies in the three extension modules."""
from pathlib import Path
import re

allowed = {
    "strategy": {"strategy", "shared", "battle/automatic.gd", "growth.gd", "march.gd", "province.gd", "river.gd"},
    "battle": {"battle", "shared", "brocade.gdshader", "citadel.gd", "masonry.gdshader", "mount.gd", "sculpt.gd"},
    "themes": {"themes", "shared", "citadel.gd", "grove.gd", "sculpt.gd", "wind.gdshader"},
}
for module, targets in allowed.items():
    paths = list((Path("game") / module).rglob("*.gd"))
    if not paths:
        raise SystemExit(f"Missing {module}")
    for path in paths:
        for target in re.findall(r'res://game/([\w./-]+)', path.read_text(encoding="utf-8")):
            if ".." in target.split("/") or not (target in targets or target.split("/")[0] in targets):
                raise SystemExit(f"{path} -> {target}")
print("PASS dependency410")
