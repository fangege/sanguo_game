"""Exercise actual controls in a temporary local game, without touching saves."""
import os,sys,tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright
source=Path(sys.argv[1]).read_text()
fast='--fast' in sys.argv
fixture="""
window.reset169=(pos,extra={})=>{
 let x=Object.assign(W.fresh(),{t:540,met:true,tool:{hoe:true,saw:true,pail:true},pos:W.xy(pos)},extra)
 startGame(x,true)
}
window.test169={W,get s(){return s},get busy(){return !!busy},get view(){return view},get z(){return z},aim169,doIt,panel,save}
reset169('wood')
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
 p.set_default_timeout(120000 if not fast else 6000)
 p.goto(path.as_uri());p.wait_for_function('!!window.test169')
 ev=p.evaluate
 def idle():p.wait_for_function('!test169.busy')
 def snap(name):
  p.screenshot(path=('fast-' if fast else 'game-')+name+'.png',timeout=120000)
  print(name,ev('[test169.s.hand,test169.s.bag,test169.view,test169.aim169()?.id]'),flush=True)
 if '--dining' not in sys.argv:
  p.keyboard.press('3')
  assert ev("test169.s.hand==='axe'")
  snap('axe')
  if not fast:print('palm',ev("test169.z.hero.getObjectByName('Palm1')?.children.map(o=>[o.visible,o.children.length])"),flush=True)
  p.mouse.click(403,172);idle()
  assert ev("test169.s.bag[0]?.k==='wood' && !test169.view")
  p.keyboard.press('5')
  p.locator('#swing').tap();idle()
  assert ev("test169.s.bag[1]?.k==='log'")
  ev("reset169('rock')")
  p.locator('[data-op=":equip pick"]').tap()
  p.locator('#swing').tap();idle()
  assert ev("test169.s.bag[0]?.k==='rock'")
  ev("reset169('field')")
  p.keyboard.press('6');p.keyboard.press('e');idle()
  assert ev("test169.s.plants.reduce((a,b)=>a+b)===11&&!test169.view")
  snap('field')
  if fast:
   ev("reset169('wood')");p.keyboard.press('4')
   p.mouse.click(380,200);idle()
   assert ev('test169.s.power===100&&test169.s.t===540')
   p.keyboard.press('3');p.mouse.move(380,180);p.mouse.down();p.mouse.move(450,200);p.mouse.up()
   assert ev('!test169.busy')
   p.mouse.down();p.wait_for_timeout(1450);p.mouse.up();idle()
   assert ev('test169.s.bag[0].n===2')
   p.keyboard.press('b');p.locator('[data-ch="pick pick"]').click();p.locator('[data-ch=":shift pick"]').click()
   p.locator('[data-ch=":equip pick"]').click()
   assert ev("test169.s.hand==='pick' && test169.s.belt[2]==='pick'")
 if fast or "--meals" in sys.argv or "--dining" in sys.argv:
  def finish_meal():
   if fast:tap(':skip')
   else:idle()
  ev("reset169('home',{met:false,power:76,cash:150,bag:[{k:'fruit',n:2,exp:2}]});test169.panel('home')")
  def tap(op):p.locator('[data-op="'+op+'"]:visible').first.tap()
  def item(cmd):p.locator('[data-ch="'+cmd+'"]').first.tap()
  tap('meet veg')
  assert ev('test169.s.me.dish==="青菜饭"')
  tap(':kitchen');tap('recipe fish');snap('kitchen')
  tap(':home');tap('box')
  assert ev('test169.s.lunch.length===1')
  tap('cook');snap('home')
  tap(':bag');item('pick lunch');item(':lunchbox');tap('eat 0');finish_meal()
  assert ev('test169.s.meals===1&&test169.s.power===102')
  print('meal ok',flush=True)
  tap('sleep');finish_meal()
  assert ev('test169.s.day===2&&test169.s.power===100')
  print('sleep ok',flush=True)
  ev("reset169('rock',{power:56,bag:[{k:'fruit',n:2,exp:3}]})")
  p.keyboard.press('b');item('snack')
  assert ev('test169.s.power===61')
  p.keyboard.press('Escape')
  for w,h in [(1280,760),(667,320),(390,844),(844,390)]:
   p.set_viewport_size(dict(width=w,height=h))
   assert ev("""(()=>{let a=['belt','swing','action','quest','status'].map(k=>document.getElementById(k).getBoundingClientRect());return a.every((r,i)=>r.x>=0&&r.right<=innerWidth&&r.y>=0&&r.bottom<=innerHeight&&a.slice(i+1).every(t=>t.x>=r.right||t.right<=r.x||t.bottom<=r.y||t.y>=r.bottom))})()"""),(w,h,ev("['belt','swing','action','quest','status'].map(k=>document.getElementById(k).getBoundingClientRect())"))
 assert not errors,errors
 print('PASS',flush=True)
 b.close()
