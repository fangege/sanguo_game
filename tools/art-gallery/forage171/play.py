"""Private, temporary test copy. Use CHROME to select the Chromium executable."""
import os,sys,tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright
source=Path(sys.argv[1]).read_text()
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
fixture="""
window.forageTest={W,routes,z,me,doIt,panel,aim169,get s(){return s},get busy(){return !!busy},get trip(){return trip},get view(){return view},
 spawn(pos,extra={}){startGame(Object.assign(W.fresh(),{pos,met:true,hand:'pick'},extra),true)}}
forageTest.spawn([916.2,587.38])
"""
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'demo.html';path.write_text(source.replace(anchor,fixture))
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/usr/bin/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=844,height=410),has_touch=True)
 errors=[]
 def fail(e):
  errors.append(str(e));print('ERROR',str(e)[:500],flush=True)
 p.on('pageerror',fail);p.on('console',lambda msg:fail(msg.text) if msg.type=='error' else None)
 p.set_default_timeout(150000)
 p.goto(path.as_uri());p.wait_for_function('!!window.forageTest')
 def ev(code):return p.evaluate('()=>{const {W,z,routes,s,me,doIt,panel,spawn,aim169}=forageTest;'+code+'}')
 def snap(name):p.screenshot(path='plot-'+name+'.png')
 def idle():p.wait_for_function('!forageTest.busy')
 audit=ev("""
 const inaccessible=[],miss=[],tour=[],badRoutes=[]
 for(const k of ['wild','fruit'])W.plots[k].forEach((p,j)=>{
   if(z.f.floor(...p)==null||z.f.afloat(...p))inaccessible.push([k,j,p])
   const a=W.targets({...s,pos:p});if(a?.id!==k||a?.j!==j)miss.push([k,j])
 })
 const r=routes.plan(W.fresh(),'town')
 let run=W.act(W.fresh(),'meet')[0],minutes=0
 for(let i=0;i<=1000;i++){
  const p=r.at(i/1000).p
  run.pos=p.slice(0,2)
  const a=W.targets(run)
  if(a&&W.forage(a.id)){
   run=W.act(run,'strike',0)[0];tour.push([a.id,a.j])
  }
 }
 run=W.act(run,'wait',null,r.minutes)[0]
 const amount=W.quote(run)
 const end=W.act(run,'bulk')[0]
 for (const k of ['fruit','wild']){
  const p=W.nearby(W.fresh(),k)[0],r=routes.plan(W.fresh(),k,p)
  if(!r||W.dist(r.at(1).p,p)>1.45)badRoutes.push(k)
 }
 return {inaccessible,miss,tour,badRoutes,minutes:r.minutes,amount,cash:end.cash,time:W.time(end.t)}
 """)
 print('terrain and first day',audit,flush=True)
 assert not audit["inaccessible"] and not audit["miss"] and not audit["badRoutes"]
 assert audit["amount"]==78 and audit["cash"]==108 and audit["time"]=="16:37"
 if '--audit' in sys.argv:
  b.close();sys.exit()
 snap('fruit')
 p.keyboard.press('e');idle()
 assert ev("return s.hand==='pick'&&W.count(s.bag,'fruit')===3")
 ev("spawn([918.35,589.05],{bag:s.bag});")
 snap('wild')
 p.locator('#action').tap();idle()
 assert ev("return s.hand==='pick'&&W.count(s.bag,'wild')===2")
 ev("spawn(W.xy('town'),{bag:s.bag});panel('town')")
 snap('sale')
 assert ev('return W.quote(s)===18')
 p.locator('[data-op="bulk"]').tap()
 assert ev('return s.cash===48&&!s.bag.length')
 print('PASS keyboard harvest, touch harvest and sale',flush=True)
 ev("spawn(W.xy('home'));panel('map')")
 snap('trail')
 p.locator('[data-op=":seek wild"]').tap()
 p.wait_for_function('!forageTest.trip')
 assert ev("return aim169()?.id==='wild'&&!forageTest.view")
 print('PASS walk to nearby greens',flush=True)
 assert not errors,errors
 b.close()
