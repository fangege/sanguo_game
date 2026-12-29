"""Exercise the actual page in a temporary browser profile. Hook only the copy."""
import os,sys,tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright
source=Path(sys.argv[1]).read_text()
fast='--fast' in sys.argv
fixture="""
window.seed168=(data={})=>{
 if(showing)leave()
 active=true
 s=Object.assign(W.fresh(),{day:6,t:814,cash:2,met:true,rested:true,ready:900,tool:{hoe:true,pail:true,saw:true},goals:{3:true},
 bag:[{k:'wild',n:4,exp:8},{k:'seed',n:9,exp:0}],
 store:[{k:'veg',n:6,exp:7},{k:'veg',n:10,exp:9},{k:'rice',n:6,exp:0},{k:'wood',n:4,exp:0},{k:'rot',n:4,exp:0}]},data)
 if(!window.fast168)land()
 panel('bag')
}
window.peek168=()=>s
window.seed168()
"""
if fast:
 anchor="try{\n scene=T.scene($('land')"
 fixture="""window.fast168=true;z={clear(){},sim:{s:{}},draw(){}};sync=()=>{};refresh=()=>{};
 $('zx').onclick=e=>{let cmd=e.target.closest('button')?.dataset.op;if(cmd)doIt(cmd)}
 """+fixture+";return;\n"
else:anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'demo.html';path.write_text(source.replace(anchor,fixture+(anchor if fast else '')))
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/usr/bin/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=1280,height=760));errors=[]
 def fail(e):
  errors.append(str(e));print('ERROR',str(e)[:800],flush=True)
 p.on('pageerror',fail);p.on('console',lambda msg:fail(msg.text) if msg.type=='error' else None)
 p.set_default_timeout(120000 if not fast else 6000)
 p.goto(path.as_uri());p.wait_for_function('!!window.seed168')
 def button(cmd):return p.locator('[data-ch="'+cmd+'"]')
 def click(cmd):button(cmd).click(timeout=45000 if not fast else 6000)
 def snap(name,w,h):
  p.set_viewport_size(dict(width=w,height=h));p.wait_for_timeout(200)
  dim=p.eval_on_selector('#paper','el=>[el.clientWidth,el.clientHeight,el.scrollWidth,el.scrollHeight]')
  print(name,dim,flush=True)
  p.screenshot(path=('fast-' if fast else 'game-')+name+'.png')
  assert dim[:2]==dim[2:],(name,dim)
 def seed(changes):p.evaluate('(data)=>seed168(data)',changes)
 def state():return p.evaluate('peek168()')
 snap('bag',1280,760)
 assert p.locator('[data-bin=bag] .squares:not(.gear) .slot').count()==10
 assert p.locator('[data-bin=store] .slot').count()==24
 assert p.locator('[data-bin=store] button.slot').count()==9
 click('pick store0');snap('wide',844,390)
 click('jar');assert state()['looked']
 snap('jar',1280,760)
 click('one');assert state()['store'][2]['n']==5
 click('pick bag2');click('one');assert state()['store'][2]['n']==6
 click(':bag');click('pick bag0');click('stack')
 assert state()['bag'][0]['k']=='seed'
 print('PASS stock, rice jar quest and stack transport',flush=True)
 if fast:
  seed({});snap('portrait',390,844);snap('short',667,320)
  click('jar');snap('tinyjar',667,320);snap('smalljar',844,390)
  seed({'size':96,'cap':32});snap('big',1280,760)
  click('next store');click('next bag');assert p.locator('.pager').count()==2
  seed({'bag':[{'k':'veg','n':4,'exp':6},{'k':'veg','n':4,'exp':8}]})
  click('pick bag1');click('one');assert [x['n'] for x in state()['bag']]==[4,3]
  assert any(x['exp']==8 and x['n']==1 for x in state()['store'])
  seed({'pos':[565.85,581.36]});click(':locker');click('one');assert state()['locker'][0]['n']==1
  click('pick locker0');click('one');assert not state()['locker']
  seed({'pos':[910,580]});assert not p.locator('[data-bin=store]').count()
  seed({});p.set_viewport_size(dict(width=1100,height=680))
  button('pick bag0').drag_to(p.locator('[data-bin=store]'))
  assert len(state()['bag'])==1
  print('PASS pages, batches, locker, remote and drag',flush=True)
 assert not errors,errors[:1]
 b.close()
