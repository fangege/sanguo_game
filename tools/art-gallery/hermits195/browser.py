from pathlib import Path
import tempfile,sys,os
from playwright.sync_api import sync_playwright
offline=Path(sys.argv[1]).read_text()
js=Path(sys.argv[2]).read_text()
head,tail=offline.split('</script><script>',1)
tail=tail[tail.index('</script>'):]
hook="window.huntTest=()=>{ startGame(W.fresh(),false); close();let f=z.f;"+Path(sys.argv[3]).read_text()+"\n}\n"
mark="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit()"
assert js.count(mark)==1
js=js.replace(mark,hook+mark).replace('o.render(s,r),p?.annotate()','p?.annotate()')
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'index.html'
 path.write_text(head+'</script><script>'+js+tail)
 b=pw.chromium.launch(executable_path=os.getenv('CHROMIUM','/tmp/chromium'),args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 t=b.new_page(has_touch=True,viewport={'width':1024,'height':590})
 errors=[]
 t.on('pageerror',lambda e:errors.append(str(e)))
 t.set_default_timeout(145000)
 t.goto(path.as_uri()+'?zhuxi=1#SCENE-002',wait_until='domcontentloaded')
 t.wait_for_function('!!window.huntTest')
 print(t.title(),errors,flush=True)
 import base64
 out=t.evaluate('huntTest()')
 for i,v in enumerate(out.pop('files',[])):Path('view'+str(i)+'.jpg').write_bytes(base64.b64decode(v.split(',')[1]))
 print(out,errors,flush=True)
 assert not errors
 if Path(sys.argv[3]).name=='controls.js':
  import textwrap
  exec(textwrap.dedent(Path(__file__).with_name('controls.py').read_text()))
 b.close()
