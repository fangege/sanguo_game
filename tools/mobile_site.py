"""Prepare a static host with a per-file limit below the uncompressed engine size."""
import gzip
import shutil
import sys
from pathlib import Path

src = Path("build/web")
dest = Path(sys.argv[1])
dest.mkdir(exist_ok=True, parents=True)
for f in src.glob("index.*"):
    if f.suffix in (".wasm", ".pck"):
        raw = f.read_bytes()
        packed = gzip.compress(raw, compresslevel=6, mtime=0)
        assert gzip.decompress(packed) == raw
        (dest / (f.name + ".bin")).write_bytes(packed)
    elif f.name == "index.js":
        js = f.read_text()
        assert js.count("return fetch(file).then(") == 1
        fn = """
async function sgAsset(url) {
    if (!/\\.(wasm|pck)$/.test(url)) return fetch(url);
    const response = await fetch(url+'.bin');
    if (!response.ok) return response;
    const stream = response.body.pipeThrough(new DecompressionStream('gzip'));
    const type = url.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
    return new Response(stream,{headers:{'Content-Type':type}});
}
"""
        (dest/f.name).write_text(js.replace("return fetch(file).then(","return sgAsset(file).then(")+fn)
    else:
        shutil.copyfile(f,dest/f.name)
for name in ("Godot-LICENSE.txt","Godot-COPYRIGHT.txt","OFL.txt"):
    shutil.copyfile(Path("art")/name,dest/name)
