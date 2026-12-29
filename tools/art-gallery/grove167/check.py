from pathlib import Path
from playwright.sync_api import sync_playwright
import base64,sys,tempfile,os
src=Path(sys.argv[1]).read_text()
hook="""window.probe=(d,a=0)=>{
 if(showing)leave()
 if(!active)startGame(W.fresh(),true)
 s.t=720;s.tint=3;s.sky=0;s.pos=[923+Math.sin(a)*d,587+Math.cos(a)*d];land();Object.assign(me(),{bearing:a,pitch:.115,yaw:a+Math.PI,zoom:.40});z.draw()
 return s.pos
}
window.sample=()=>[art.root.visible,art.root.children.filter(x=>x.visible).length,z.render.info.render.calls,z.render.info.render.triangles]
"""
anchor='if(cityView||location.search.includes(\'grove=1\')'
assert src.count(anchor)==1
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'walk.html';path.write_text(src.replace(anchor,hook+anchor))
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/usr/bin/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 page=b.new_page(viewport=dict(width=864,height=384));errors=[]
 def fail(e):
  errors.append(str(e));print('ERROR',str(e)[:1100],flush=True)
 page.on('pageerror',fail);page.on('console',lambda msg:fail(msg.text) if msg.type=='error' else None)
 page.goto(path.as_uri(),timeout=120000);page.wait_for_function('!!window.probe',timeout=90000)
 print('ready',flush=True)
 cases=sys.argv[3:] or ['30.01','29.99','30.01,1.57','29.99,1.57','30.01,-1.57','29.99,-1.57','30.01,-1.57','55','95','19.01','18.99','3','230']
 for q in cases:
  d,*a=map(float,q.split(','))
  result=page.evaluate("""async input=>{const p=probe(...input);for(let i=0;i<3;i++)await new Promise(requestAnimationFrame);return [p,sample(),document.querySelector('#land canvas').toDataURL('image/png').split(',')[1]]}""",[d,*a])
  print(q,result[:2],flush=True)
  Path(sys.argv[2]+q+'.png').write_bytes(base64.b64decode(result[2]))
  assert not errors,errors[:1]
  if 'V1.67.1' in src:
   if d<=95: assert result[1][0], 'Grove disappeared near the house'
   if d>=230: assert not result[1][0], 'Distant grove still active'
 b.close()
