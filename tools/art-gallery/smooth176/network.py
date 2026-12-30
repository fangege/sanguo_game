"""Serve the private build over local HTTP, using only the bundled models."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
from threading import Thread
from urllib.parse import urlsplit
import json,sys,base64,os
source=Path(sys.argv[1]).read_text()
a=source.index('<script>window.startCounty')
b=source.index('</script><script>',a)
models=json.loads(source[source.index('window.pack=',a)+12:b])
script=source[b+17:source.rindex('</script>')].encode()
assert script.startswith(b'(()=>')
page=(source[:a]+'<script src="/gallery.js"></script></html>').encode()
hits=[]
class Local(BaseHTTPRequestHandler):
 def log_message(self,*a):pass
 def do_GET(self):
  path=urlsplit(self.path).path
  hits.append(path)
  if path=='/':data,mime=page,'text/html; charset=utf-8'
  elif path=='/gallery.js':data,mime=script,'text/javascript; charset=utf-8'
  elif path.startswith('/models/') and Path(path).stem in models:
   data,mime=base64.b64decode(models[Path(path).stem]),'model/gltf-binary'
  else:return self.send_error(404)
  self.send_response(200)
  self.send_header('Cache-Control','private, no-store')
  self.send_header('Content-Type',mime)
  self.send_header('Content-Length',str(len(data)))
  if mime.startswith('model'):self.send_header('Content-Encoding','gzip')
  self.end_headers()
  self.wfile.write(data)
http=ThreadingHTTPServer(('127.0.0.1',0),Local)
Thread(target=http.serve_forever,daemon=True).start()
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.environ.get('CHROME','/tmp/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=740,height=396))
 p.set_default_timeout(160000)
 errors=[]
 p.on('pageerror',lambda e:errors.append(str(e)))
 p.goto('http://127.0.0.1:%s/?zhuxi=1#SCENE-002'%http.server_port)
 p.wait_for_function('!!document.querySelector("#paper [data-op=\':new\']")')
 assert not p.locator('#enter176').count()
 assert hits.count('/models/SCENE-002.glb')==1,hits
 print('menu ready, one scene download',len(hits),'requests',flush=True)
 p.locator('[data-op=":new"]').first.click()
 p.wait_for_function('!!localStorage.getItem("changsha-zhuxi-P1")')
 assert not errors,errors
 print('PASS new save',flush=True)
 b.close()
http.shutdown()
