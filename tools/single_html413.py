"""Build a standalone file:// edition from Godot 4.8 WebLite export."""
import base64
import gzip
import html
import json
import re
from pathlib import Path

web = Path("build/web")
out = Path("三国乱世-M4.13.10-单文件版.html")
page = (web/"index.html").read_text(encoding="utf8")
js = (web/"index.js").read_text(encoding="utf8")
config = json.loads(re.search(r'const GODOT_CONFIG = (.*);', page)[1])
assert "const GODOT_THREADS_ENABLED = false" in page
assert set(config["fileSizes"]) == {"index.wasm", "index.pck"}
assert not config["gdextensionLibs"] and not config.get("serviceWorker")

def encode(data):
    return base64.b64encode(data).decode("ascii")

def replace_once(source, old, new):
    if source.count(old) != 1:
        raise ValueError("Unexpected Godot template: " + old)
    return source.replace(old, new)

page = page.replace('lang="en"', 'lang="zh-CN"')
for p in sorted(web.glob("index*.png")):
    page = replace_once(page, '"'+p.name+'"', '"data:image/png;base64,'+encode(p.read_bytes())+'"')
js = replace_once(js, 'return fetch(file).then(', 'return localGameAsset(file).then(')
# Avoid unrelated games sharing the generic /userfs database on file origins.
js = replace_once(js, 'IDBFS.indexedDB().open(name,', 'IDBFS.indexedDB().open("SanGuoM30:"+name,')
for suffix in ("audio.worklet.js", "audio.position.worklet.js"):
    code = (web/("index."+suffix)).read_text(encoding="utf8")
    js = replace_once(js, '`${loadPath}.'+suffix+'`',
                      json.dumps('data:application/javascript;base64,'+encode(code.encode())))
js = replace_once(js, 'function _godot_js_pwa_cb(p_update_cb){', 'function _godot_js_pwa_cb(p_update_cb){if(location.protocol==="file:")return;')
assets = []
for name, size in config["fileSizes"].items():
    raw = (web/name).read_bytes()
    assert len(raw) == size
    assets.append('<script type="application/octet-stream" id="'+name+'">'+encode(gzip.compress(raw, compresslevel=6, mtime=0))+'</script>')
loader = """
async function localGameAsset(name) {
    if (typeof DecompressionStream === "undefined")
        throw Error("当前浏览器不支持离线解压，请用新版 Chrome 或 Edge 打开。");
    const tag = document.getElementById(name);
    if (!tag) throw Error("文件不完整，请重新下载游戏。");
    const b64 = tag.textContent;
    const parts = [];
    for (let i=0; i<b64.length; i+=262144) {
        const chunk = atob(b64.slice(i,i+262144));
        const bytes = new Uint8Array(chunk.length);
        for (let j=0; j<chunk.length; j++) bytes[j]=chunk.charCodeAt(j);
        parts.push(bytes);
    }
    tag.remove();
    const body = new Blob(parts).stream().pipeThrough(new DecompressionStream("gzip"));
    return new Response(body, { headers: { "Content-Type": name.endsWith(".wasm") ? "application/wasm" : "application/octet-stream" } });
}
"""
assert "</script" not in js.lower()
page = replace_once(page,'<script src="index.js"></script>', ''.join(assets)+'<script>'+loader+js+'</script>')
licenses = '\n'.join((Path("art")/name).read_text(encoding="utf8") for name in ("Godot-LICENSE.txt","Godot-COPYRIGHT.txt","OFL.txt"))
page = page.replace('</body>', '<template id="licenses"><pre>'+html.escape(licenses)+'</pre></template></body>')
out.write_text(page,encoding="utf8")
print(out, out.stat().st_size)
