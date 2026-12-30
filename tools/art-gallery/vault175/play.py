"""Exercise actual controls in a temporary local game, without touching saves."""
import os,sys,tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright
source=Path(sys.argv[1]).read_text()
fast='--fast' in sys.argv
fixture="""
window.reset169=(pos,extra={})=>{
 let x=Object.assign(W.fresh(),{t:540,met:true,tool:{hoe:true,pail:true},pos:W.xy(pos)},extra)
 if(W.forage(pos))x.pos=W.point(pos,2,x)
 startGame(x,true)
}
window.test169={W,get s(){return s},get busy(){return !!busy},get view(){return view},get z(){return z},aim169,doIt,panel,save}
reset169('home',{cash:1255});test169.panel('bag')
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
 p.set_default_timeout(120000 if not fast else 45000)
 p.goto(path.as_uri());p.wait_for_function('!!window.test169')
 def tap(cmd):p.locator('[data-ch="'+cmd+'"]').tap()
 def funds(wallet,saved):
  assert p.evaluate('[test169.s.cash,test169.s.savings]')==[wallet,saved]
 def snap(w,h):
  p.set_viewport_size(dict(width=w,height=h))
  p.wait_for_timeout(180)
  sizes=p.eval_on_selector('#paper','e=>[e.clientWidth,e.clientHeight,e.scrollWidth,e.scrollHeight]')
  print(w,h,sizes,flush=True)
  p.screenshot(path='vault-%s-%s.png'%(w,h))
  assert sizes[:2]==sizes[2:]
 tap(':vault')
 funds(1255,0)
 tap('preset 100');tap('part in')
 funds(1155,100)
 p.wait_for_timeout(1900)
 snap(844,390)
 if fast:
  for w,h in [(1280,760),(390,844),(320,640),(667,320)]:snap(w,h)
  p.set_viewport_size(dict(width=844,height=390))
 field=p.locator('#coinCount')
 field.fill('1.5');tap('part out');funds(1155,100)
 field.fill('101');tap('part out');funds(1155,100)
 field.fill('');field.press_sequentially('37')
 tap('part out');funds(1192,63)
 tap('whole in');funds(0,1255)
 assert p.locator('[data-ch="whole in"]').is_disabled()
 tap(':close')
 p.keyboard.press('b');tap(':vault');funds(0,1255)
 p.evaluate("test169.doIt(':resume')")
 funds(0,1255)
 p.keyboard.press('b');tap(':vault')
 tap('whole out');funds(1255,0)
 tap('jar');tap(':vault');tap(':bag')
 p.evaluate("reset169('wood');test169.panel('bag')")
 assert not p.locator('[data-ch=":vault"]').count()
 assert not errors,errors
 print('PASS coins, touch, invalid values, auto save, home restrictions',flush=True)
 b.close()
