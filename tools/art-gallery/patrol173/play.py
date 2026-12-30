"""Exercise actual controls in a temporary local game, without touching saves."""
import os,sys,tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright
source=Path(sys.argv[1]).read_text()
fast='--fast' in sys.argv
fixture="""
window.nightStart=(pos,extra={})=>{
 let x=Object.assign(W.fresh(),{t:1440,met:true,tool:{hoe:true,pail:true},pos:W.xy(pos)},extra)
 startGame(x,true)
}
window.nightTest={W,get s(){return s},get busy(){return !!busy},get view(){return view},get z(){return z},get masks(){return masks173},aim169,doIt,panel,save,read,startGame,tick,me}
nightStart('wood',{cash:100})
"""
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
if fast:
 a=" scene=T.scene($('land')"
 b=" $('tools').innerHTML=b('行路'"
 source=source[:source.index(a)]+"""
 const canvas=document.createElement('canvas');canvas.style='width:100%;height:100%';$('land').append(canvas)
 z={sim:{s:{yaw:0},update(){}},f:{floor:()=>0,afloat:()=>false},act:{reset(){}},draw(){},paint(){},clear(){},render:{domElement:canvas}}
 """+source[source.index(b):]
 source=source.replace("const atlasEl=z.ui.querySelector('.atlas')","const atlasEl=document.createElement('div')")
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'demo.html';path.write_text(source.replace(anchor,fixture))
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/usr/bin/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=844,height=410),has_touch=True)
 errors=[]
 def fail(e):
  errors.append(str(e));print('ERROR',str(e)[:500],flush=True)
 p.on('pageerror',fail);p.on('console',lambda msg:fail(msg.text) if msg.type=='error' else None)
 p.set_default_timeout(150000 if not fast else 30000)
 p.goto(path.as_uri());p.wait_for_function('!!window.nightTest')
 ev=p.evaluate
 def idle():p.wait_for_function('!nightTest.busy')
 def snap(name):
  p.screenshot(path=('pfast-' if fast else 'patrol-')+name+'.png',timeout=120000)
  print(name,ev('[nightTest.s.hand,nightTest.s.bag,nightTest.view,nightTest.aim169()?.id]'),flush=True)
 def press(key):p.keyboard.press(key)
 def choose(cmd):p.locator('#paper [data-op=":'+cmd+'172"]').tap()
 def state():return ev('[nightTest.view,nightTest.s.cash,nightTest.s.day,nightTest.s.t]')
 assert state()==['bandit',100,1,1440]
 assert '只保今夜这一区' in p.locator('#paper').inner_text()
 choose('pay')
 assert state()==['',0,1,1440]
 ev("nightTest.startGame(nightTest.read(),true)")
 assert state()==['',0,1,1440]
 if not fast:
  press('m')
  p.wait_for_function('!!nightTest.masks')
  p.locator('.atlas .center').click()
  ev("document.querySelector('.atlas-controls button').click()")
  p.wait_for_function("new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(()=>resolve(true))))")
  snap('map')
  p.locator('.atlas .back').click()
 else:
  ev("window.__ice.riskLayer(document.createElement('canvas').getContext('2d'))")
 def pixel(name):
  return ev("""k=>{let [x,y]=nightTest.W.xy(k),m=nightTest.masks[0]
   return [...m.g.getImageData(Math.floor(4*(x-m.x)),Math.floor(4*(y-m.d)),1,1).data]}""",name)
 print('map colors',pixel('wood'),pixel('log'),pixel('home'))
 assert pixel('wood')[1]>pixel('wood')[0] and pixel('log')[0]>pixel('log')[1] and not pixel('home')[3]
 ev("{const p=nightTest.W.xy('log');nightTest.me().player=[...p,nightTest.z.f.floor(...p)??0];nightTest.tick(.01)}")
 assert state()==['bandit',0,1,1440]
 assert '交钱也得战斗' in p.locator('#paper').inner_text()
 snap('short')
 for k in ['Escape','b','p','m']:press(k)
 choose('pay')
 idle()
 assert state()==['rescue',0,2,360]
 assert '好心人' in p.locator('#paper').inner_text()
 choose('awake')
 print('PASS 100 paid, reload, map colors, second area, empty purse forced battle, mother')
 if fast:
  for cash in [1,99]:
   ev("nightStart('wood',{cash:"+str(cash)+"})")
   assert '交钱也得战斗' in p.locator('#paper').inner_text()
   choose('pay')
   assert ev('nightTest.busy')
   idle()
   assert state()==['rescue',0,2,360]
   assert ev('nightTest.s.rescue.lost')==cash
   choose('awake')
  ev("nightStart('wood',{cash:261});nightTest.doIt(':fight172')")
  idle()
  assert state()==['rescue',0,2,360]
  ev("nightStart('log',{t:1439});nightTest.tick(1.01)")
  for w,h in [(375,667),(667,320),(1024,768)]:
   p.set_viewport_size(dict(width=w,height=h))
   assert ev("Array.from(document.querySelectorAll('#paper button')).every(b=>b.getBoundingClientRect().bottom<=innerHeight && b.getBoundingClientRect().right<=innerWidth)")
  print('PASS 1, 99, fight, midnight, mobile and desktop')
 assert not errors,errors
 b.close()
