from pathlib import Path
from hashlib import sha256
import gzip,json,sys
# python tools/cloudflare_web.py build/web new-output-directory
src,dest=map(Path,sys.argv[1:])
if dest.exists() and any(dest.iterdir()):
 raise SystemExit("请指定空的输出目录，避免残留旧资源")
(dest/"assets").mkdir(parents=True, exist_ok=True)
def put(name,data):
 (dest/name).write_bytes(data)
def asset(b,ext):
 digest=sha256(b).hexdigest()
 path='assets/'+digest+'.'+ext
 put(path,b)
 return path
manifest={}
for name in ['index.wasm','index.pck']:
 raw=(src/name).read_bytes()
 data=gzip.compress(raw,6,mtime=0) if name.endswith('wasm') else raw
 parts=[]
 while data:
  n=524288 if not parts else 1572864
  parts.append(asset(data[:n],'bin'))
  data=data[n:]
 manifest[name]=parts
 merged=b''.join((dest/path).read_bytes() for path in parts)
 assert (gzip.decompress(merged) if name.endswith("wasm") else merged)==raw
js=(src/'index.js').read_text()
assert js.count('return fetch(file).then(')==1
js=js.replace('return fetch(file).then(','return sgFetch(file).then(').replace('controller.close();\n\t\t\t\t});','controller.close();\n\t\t\t\t}, err=>controller.error(err));',1)
js+='\n'+Path(__file__).with_name('cloudflare_loader.js').read_text().replace('MANIFEST',json.dumps(manifest))
name=asset(js.encode(),'js')
put('index.html',(src/'index.html').read_text().replace('src="index.js"',f'src="{name}"').replace('lang="en"','lang="zh-CN"').encode())
for f in [*src.glob('*.png'),*src.glob('*.worklet.js')]:
 put(f.name,f.read_bytes())
put('_headers',b'/assets/*\n  Cache-Control: public, max-age=31536000, immutable\n/\n  Cache-Control: no-cache\n/index.html\n  Cache-Control: no-cache\n')
put('404.html','游戏资源不存在，请返回首页重新加载。'.encode())
for license in ("Godot-COPYRIGHT.txt","Godot-LICENSE.txt","OFL.txt"):
 f=src.parent/license
 put(license,(f if f.exists() else Path("art")/license).read_bytes())
