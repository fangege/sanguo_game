from playwright.sync_api import sync_playwright
from pathlib import Path
import sys,base64,time
mode=sys.argv[1];name={'k':'古开福寺','l':'麓山寺'}[mode];mt=mode=='l';label='麓山寺' if mt else '开福寺'
with sync_playwright() as p:
 b=p.chromium.launch(executable_path=__import__('os').getenv('CHROME'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 t=b.new_page(viewport=dict(width=1248,height=754));t.set_default_timeout(120000)
 errors=[]
 t.on('pageerror',lambda e:errors.append(str(e)[:500]));t.on('console',lambda e:errors.append(e.text[:650]) if e.type=='error' else None)
 t.goto((Path(sys.argv[2] if len(sys.argv)>2 else '.')/(name+'.html')).resolve().as_uri())
 assert not errors,errors
 def render(n):
  data=t.evaluate("""async n=>{let q=document.querySelector("select");q.value='hall'+n;q.dispatchEvent(new Event('change'));await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));return [q.value,document.querySelector('canvas').toDataURL('image/jpeg',.955).split(',')[1]]}""",n)
  assert data[0]=='hall'+str(n)
  file='长沙府-V1.61.0-'+label+'.jpg' if not n else mode+str(n)+'.jpg'
  Path(file).write_bytes(base64.b64decode(data[1]));print(file,len(data[1]),flush=True)
 for i in range(3 if mt else 4):render(i)
 print(t.evaluate("""()=>{const m=document.querySelector('select');m.value='1';m.dispatchEvent(new Event('change'));return [view.snapshot().walking,document.querySelector('.ktip b').innerText]}"""),errors,flush=True)
 assert not errors,errors
 t.evaluate("view.destroy()");b.close()
