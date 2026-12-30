"""Private, temporary test copy. Use CHROME to select the Chromium executable."""
import os,sys,tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright
source=Path(sys.argv[1]).read_text()
if '--frames' in sys.argv:
 source=source.replace('const phase=h=>Math.min','const phase=h=>h.at??Math.min').replace('root.position.addScaledVector(shift,lock)','''window.report=[held, Math.round((touch.y-goal.y)*1000),Math.round(shift.length()*1000),u]
  root.position.addScaledVector(shift,lock)''').replace('const shift=goal.sub(touch)','const shift=goal.clone().sub(touch)')
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
fixture="""
window.forageTest={W,routes,z,me,doIt,panel,aim169,get s(){return s},get busy(){return !!busy},get trip(){return trip},get view(){return view},
 frame(k,u){
  busy=z.stroke=null
  let hand=({wood:'axe',rock:'pick',field:'hoe',water:'pail',brush:'knife'})[k]||'axe'
  let t=Object.assign(W.fresh(),{seed174:174,hand,tool:{hoe:true,pail:true},met:true})
  if(k==='water')t.plants=[0,0,0]
  let [x,d]=W.point(k==='water'?'field':k,W.forage(k)?2:0,t)
  t.pos=[x,d+1.1]
  if(k==='wood')t.pos=[x-.85,d+.46]
  startGame(t,true)
  let a=aim169()
  if(a?.id!==k)throw Error(k+' '+JSON.stringify(a))
  me().yaw=Math.atan2(a.p[0]-s.pos[0],a.p[1]-s.pos[1])
  me().bearing=me().yaw-Math.PI+.72;me().zoom=.225;me().pitch=.37
  busy=z.stroke={id:k==='field'||k==='brush'?'clear':k,a,hand:true,at:u,len:1,t:0}
  view='test';draw(s,0);z.paint();z.draw()
  return k==='water'?null:window.report
 },
 spawn(pos,extra={}){startGame(Object.assign(W.fresh(),{pos,met:true,hand:'pick'},extra),true)}}
forageTest.spawn([923,587],{seed174:174})
"""
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'demo.html';path.write_text(source.replace(anchor,fixture))
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/usr/bin/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=844,height=410),has_touch=True)
 errors=[]
 def fail(e):
  errors.append(str(e));print('ERROR',str(e)[:500],flush=True)
 p.on('pageerror',fail);p.on('console',lambda msg:fail(msg.text) if msg.type=='error' else None)
 p.set_default_timeout(300000)
 p.goto(path.as_uri());p.wait_for_function('!!window.forageTest')
 def ev(code):return p.evaluate('()=>{const {W,z,routes,s,me,doIt,panel,spawn,aim169}=forageTest;'+code+'}')
 def snap(name):p.screenshot(path='plot-'+name+'.png')
 def idle():p.wait_for_function('!forageTest.busy')
 audit=ev("""
 const problems=[],tour=[],r=routes.plan(s,'town')
 for(let seed174=1;seed174<=16;seed174++){
  let run={...s,seed174},all=[]
  for(const k of ['wild','fruit']){
   W.plots[k].forEach((_,j)=>{
    let p=W.point(k,j,run)
    if(z.f.floor(...p)==null||z.f.afloat(...p)||all.some(q=>W.dist(q,p)<1.2))problems.push(['land',k,j,p])
    const a=W.targets({...run,pos:p})
    if(a?.id!==k||a?.j!==j)problems.push(['focus',k,j,p])
    all.push(p)
   })
   let p=W.nearby(run,k)[0],route=routes.plan(run,k,p)
   if(!route||W.dist(route.at(1).p,p)>1.45)problems.push(['route',k,p])
  }
  for(let i=0;i<=500;i++){
   run.pos=r.at(i/500).p.slice(0,2)
   let a=W.targets(run)
   if(a&&W.forage(a.id))run=W.act(run,'strike',0)[0]
  }
  tour.push(W.quote(run))
 }
 return {problems,tour}
 """)
 print('terrain and trade',audit,flush=True)
 assert not audit["problems"] and min(audit["tour"])>0
 if '--audit' in sys.argv:
  b.close();sys.exit()
 if '--frames' in sys.argv:
  for k,u in [('wood',.49),('rock',.5),('field',.49),('water',.58),('wild',.48),('fruit',.01),('wood',.28),('brush',.48)]:
   report=ev("return forageTest.frame('%s',%s)"%(k,u))
   print(k,u,report,flush=True)
   if report and .48<=u<=.5:assert abs(report[1])<=4
   snap(k+str(u))
  assert not errors,errors
  b.close();sys.exit()
 ev("spawn(W.point('fruit',2,s),{seed174:174})")
 p.keyboard.press('e');idle()
 assert ev("return s.hand==='pick'&&W.count(s.bag,'fruit')===3")
 ev("spawn(W.point('wild',2,s),{bag:s.bag,seed174:174});")
 p.locator('#action').tap();idle()
 assert ev("return s.hand==='pick'&&W.count(s.bag,'wild')===2")
 ev("spawn(W.xy('town'),{bag:s.bag});panel('town')")
 assert ev('return W.quote(s)===18')
 p.locator('[data-op="bulk"]').tap()
 assert ev('return s.cash===48&&!s.bag.length')
 print('PASS keyboard harvest, touch harvest and sale',flush=True)
 ev("spawn(W.xy('home'));panel('map')")
 p.locator('[data-op=":seek wild"]').tap()
 p.wait_for_function('!forageTest.trip')
 assert ev("return aim169()?.id==='wild'&&!forageTest.view")
 print('PASS walk to nearby greens',flush=True)
 assert not errors,errors
 b.close()
