from playwright.sync_api import sync_playwright
import sys,os,tempfile,base64
from pathlib import Path
source=Path(sys.argv[1]).read_text()
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
hook="""window.test=code=>eval(code);panel('intro');window.ready=true"""
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 f=Path(tmp)/'test.html';f.write_text(source.replace(anchor,hook))
 b=pw.chromium.launch(executable_path=os.getenv("CHROME"),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=512,height=512))
 errors=[]
 def err(a):errors.append(str(a));print(str(a)[:1100],flush=True)
 p.on('pageerror',err);p.on('console',lambda e:err(e.text) if e.type=='error' else None)
 p.set_default_timeout(380000)
 p.goto(f.as_uri());p.wait_for_function('window.ready===true')
 def ev(s):return p.evaluate('a=>window.test(a)',s)
 def out(s):print(ev(s),flush=True)
 ev("""z.render.setPixelRatio(.35);window.orig192=z.render.render.bind(z.render);z.render.render=()=>{};
 startGame(W.act(W.fresh(),'meet')[0],true);panel('book');s.cash=30000;s.t=765;true""")
 result=ev("""W.market192.map(m=>{
  s.pos=W.xy(m.town);land();close();panel(m.town)
  doIt(':to192 '+m.i)
  const walk=!!trip&&trip.store192===m&&W.dist(trip.at(1).p,m.stop)<.43
  cancelWalk();s.pos=m.stop.slice();land();sync()
  const a=z.shops192.get(m.i)
  close();use()
  const seen=view==='shop192'&&desk192===m
  doIt(':mode192 sell')
  return [m.i,walk,seen,W.dist(s.pos,m.stop)<.001,W.counter192(s)===m,a.who.root.visible,a.g.visible,
   !!solid177.hit(m.x,m.z),z.f.floor(m.x,m.z)!=null,!!a.who.root.getObjectByName('Head')]
 })""")
 print('walk / counter / collision / keeper',result,flush=True)
 p.set_viewport_size(dict(width=1040,height=620))
 ev("s.pos=W.market192[3].stop.slice();land();sync();close();true")
 p.keyboard.press("e")
 out("[view,$('paper').innerText.slice(0,60)]")
 if len(sys.argv)>2:p.screenshot(path='trade-test.png')
 def click(action):
  print(action,flush=True)
  p.locator('#paper [data-op="'+action+'"],#paper [data-ch="'+action+'"]').dispatch_event('click')
 click(':pick192 ax2')
 click(':deal192')
 assert ev("s.cash===29320&&s.using192.axe==='ax2'&&valid(JSON.parse(localStorage.getItem(key)))")
 click(':kit192')
 click(':fit192 base')
 assert ev("!s.using192.axe")
 p.keyboard.press('b')
 click(':kit192')
 click(':pick192 ax2')
 click(':fit192 ax2')
 assert ev("s.using192.axe==='ax2'")
 p.keyboard.press('q')
 assert ev("""!!$('paper').querySelector('[data-op^=":district192"]')""")
 ev("s.pos=W.market192[1].stop.slice();land();sync();close();use();true")
 for w,h in [(844,390),(390,780)]:
  p.set_viewport_size(dict(width=w,height=h))
  assert ev("""$('paper').scrollWidth<=$('paper').clientWidth+1&&getComputedStyle($('turn192')).float==='none'""")
  if len(sys.argv)>2:p.screenshot(path='trade-test-%d.png'%w)
 click(':season192 0')
 click(':pick192 '+ev('W.cropList[0].seed'))
 click(':qty192 max')
 click(':deal192')
 assert ev("W.count(s.bag,W.cropList[0].seed)===36")
 assert ev("""W.market192.every(m=>{
  s.pos=m.stop.slice();land();sync();close();use()
  if(m.kind==='seed')tab192=-1
  for(const k of m.stock){
   pick192=k;display192()
   if(pick192!==k||!$('turn192')||!$('paper').innerText.includes(W.goodsName(k)))return false
  }
  return true
 })""")
 print("PASS 116 product views, equipment, max quantity, mobile and persisted save",flush=True)
 if len(sys.argv)>2:
  p.set_viewport_size(dict(width=512,height=512))
  ev("close();z.render.setPixelRatio(.65)")
  ev("""window.root=z.group;while(root.parent)window.root=root.parent;
  window.shopPic=(i,offset=.1,back=3.45,hi=1.24,deg=48)=>{
  const m=W.market192[i];s.pos=m.stop;land();sync();env.tick(s,.04);art.tick(s,.04,env);z.hero.visible=false;
  const c=z.camera,H=z.f.floor(m.x,m.z)??z.f.base(m.x,m.z)
  const {x,z:d}=m,a=m.r*Math.PI/2,cs=Math.cos(a),sn=Math.sin(a)
  c.position.copy(T.vec([x+offset*cs+back*sn,d+back*cs-offset*sn,H+hi*.082]));c.lookAt(T.vec([x+.24*sn,d+.24*cs,H+.85*.082]));c.far=.63;c.fov=deg;c.updateProjectionMatrix();window.orig192(root,c);return z.render.domElement.toDataURL()
  };true""")
  for i in [4,0,10,16,17]:
   data=ev(f'window.shopPic({i})')
   Path('check'+str(i)+'.png').write_bytes(base64.b64decode(data.split(',')[1]))
 b.close()
 assert not errors
 assert all(all(t[1:]) for t in result)
