"""Package the Godot Web export and an optional-to-run loopback launcher."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import json, re, subprocess, hashlib
build = Path("build")
web = build / "web"
config = json.loads(re.search(r"const GODOT_CONFIG = (.*);", (web/"index.html").read_text()).group(1))
assert not config["gdextensionLibs"]
for name, size in config["fileSizes"].items():
    assert (web/name).stat().st_size == size
assert (web/"index.wasm").read_bytes()[:4] == b"\0asm"
assert (build/"Start-Web.exe").read_bytes()[:2] == b"MZ"
out = Path("三国乱世-M4.14.10-HTML.zip")
with ZipFile(out, "w", ZIP_DEFLATED, compresslevel=6) as z:
    for path in sorted(web.glob("index.*")):
        z.write(path, "web/"+path.name)
    z.write(build/"Start-Web.exe", "Start-Web.exe")
    z.write("tools/Web试玩说明.txt", "Web试玩说明.txt")
    for name in ("Godot-LICENSE.txt","Godot-COPYRIGHT.txt","OFL.txt"):
        z.write(Path("art")/name, name)
    z.write(Path(subprocess.check_output(["go","env","GOROOT"],text=True).strip())/"LICENSE", "Go-LICENSE.txt")
with ZipFile(out) as z:
    assert z.testzip() is None
print(out, hashlib.sha256(out.read_bytes()).hexdigest())
