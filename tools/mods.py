from pathlib import Path
import json,shutil
folder=Path("build/cities")
folder.mkdir(parents=True,exist_ok=True)
records=json.loads(Path("data/models.json").read_text())
for entry in records.values():
 for key in ["model","far"]:
  if key not in entry:continue
  asset=Path(entry[key].removeprefix("res://"))
  shutil.copyfile(asset,folder/asset.name)
  entry[key]=asset.name
(folder/"models.json").write_text(json.dumps(records,indent=2))
