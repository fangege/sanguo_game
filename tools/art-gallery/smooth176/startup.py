from playwright.sync_api import sync_playwright
import sys,tempfile,os
from pathlib import Path
source=Path(sys.argv[1]).read_text()
def once(a,b):
 global source
 assert source.count(a)==1,(a,source.count(a))
 source=source.replace(a,b)
once("async function start(T){","async function start(T){window.markT=x=>console.log('bench',x,Math.round(performance.now()));markT('begin');")
for a,label in [(" scene=T.scene($('land')","context"),("await scene.show({id:'SCENE-002'})","show"),(" scene.mode(T.mode);","mode"),("draw=makeYard(T,z,W)","yard"),("env=seasons(T,z,W)","season"),("art=grove(T,z,W,","grove"),("land()\n new MutationObserver","land")]:
 once(a,"markT('"+label+"');"+a)
for a,label in [('Z.map(G=>G.scene?G:new b3().parseAsync(G,""))','parsed-input'),('cp(E,C,$.map(G=>G.scene))','places'),('vp(E,C,x.district,l)','forest'),('am(n,x.district,c,r,e1,h1,','tour')]:
 if label=='tour':once(a,"(markT('tour'),am)(n,x.district,c,r,e1,h1,")
 else:once(a,"(markT('"+label+"'),"+a+")")
once('o.render(s,r),p?.annotate()',"(markT('draw'),o.render(s,r),markT('draw-end')),p?.annotate()")
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
once(anchor,"markT('interactive');panel('intro');window.startResult=1;requestAnimationFrame(()=>requestAnimationFrame(()=>{markT('paint');window.startResult=2}))")
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 f=Path(tmp)/'demo.html';f.write_text(source)
 b=pw.chromium.launch(executable_path=os.environ.get('CHROME','/tmp/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=740,height=396))
 p.on('pageerror',lambda e:print('error',str(e)[:150],flush=True))
 p.on('console',lambda e:print(e.text[:136],flush=True) if e.text.startswith('bench') or e.type=='error' else None)
 p.set_default_timeout(180000)
 p.goto(f.as_uri());p.wait_for_function('window.startResult===2')
 p.screenshot(path=sys.argv[1]+'.jpg')
 b.close()
