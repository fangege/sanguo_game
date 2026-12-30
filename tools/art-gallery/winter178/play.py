from playwright.sync_api import sync_playwright
import sys,os,tempfile
from pathlib import Path
source=Path(sys.argv[1]).read_text()
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
hook="""window.test=code=>eval(code);panel('intro');window.ready=true"""
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 f=Path(tmp)/'test.html';f.write_text(source.replace(anchor,hook))
 b=pw.chromium.launch(executable_path=os.getenv('CHROME'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=880,height=495))
 errors=[]
 def err(a):errors.append(str(a));print(str(a)[:1100],flush=True)
 p.on('pageerror',err);p.on('console',lambda e:err(e.text) if e.type=='error' else None)
 p.set_default_timeout(100000)
 p.goto(f.as_uri());p.wait_for_function('window.ready===true')
 def ev(s):return p.evaluate('a=>window.test(a)',s)
 def out(s):print(ev(s),flush=True)
 ev("""window.start178=(pos,t,cash=30,power=0)=>startGame(Object.assign(W.fresh(),{pos,t,cash,power,savings:150,met:true}),true);
 window.state178=()=>[view,s.day,s.t,s.cash,s.power,s.savings];
 window.edge=(()=>{for(let x=1120;x>980;x-=2)for(let d=845;d>710;d-=2)if(z.f.floor(x,d)!=null&&!z.f.afloat(x,d)&&!solid177.hit(x,d))return [x,d]})();true""")
 out("edge")
 assert ev('edge')
 assert ev('start178(edge,1456);state178()')==['bandit',1,1456,30,0,150]
 ev("doIt(':pay172');true")
 p.wait_for_function("state178()[0]==='rescue'")
 out('state178()')
 assert ev('s.rescue.lost===30&&s.cash===0&&s.day===2&&s.savings===150&&s.t===360&&near("home")')
 assert ev("doIt(':awake172');start178(edge,1560,100);state178()")==['bandit',1,1560,100,0,150]
 def check(expression,expected):
  ans=ev(expression+""";window.res178=[...state178(),W.dist(s.pos,window.orig178)<.001,read('.morning')?.day,read()?.day,s.days.length];view='paused';res178""")
  print(ans,flush=True)
  assert ans==expected+[True,2,2,1]
 check("window.orig178=edge;doIt(':pay172')",['',2,360,0,0,150])
 for name,power in [('home',65),('goose',0),('city',0)]:
  check("start178(W.xy('%s'),1559);window.orig178=s.pos.slice();tick(1.01)"%name,['',2,360,30,power,150])
 check("start178(W.xy('goose'),1559,30,27);window.orig178=s.pos.slice();tick(1.01)",['',2,360,30,27,150])
 print('PASS midnight, rescue, pay, home, outdoors, reload slots',flush=True)
 ev("start178([915.55,699.4],423);view='paused';true")
 p.wait_for_timeout(1300)
 import base64
 ev("""window.g178=z.group;while(g178.parent)window.g178=g178.parent;window.shot178=(yr)=>{
  s.t=423;s.tint=yr;s.sky=0;s.pos=[915.55,699.4];land();env.tick(s,.04);art.tick(s,.04,env);z.hero.visible=false
  const cam=z.camera
  const h=z.f.base(915,698)
  cam.position.copy(T.vec([916.6,701.4,h+.134]));cam.lookAt(T.vec([913.8,697.6,h+.016]));cam.fov=49;cam.updateProjectionMatrix()
  z.render.render(g178,cam)
  return z.render.domElement.toDataURL()
 };true""")
 def snap(k,yr):
  data=ev(f"shot178({yr})")
  Path(sys.argv[1]+k+'.png').write_bytes(base64.b64decode(data.split(',')[1]))
 shot=ev("shot178(3);true")
 for month in (3,0,1,2,3):
  ev("s.tint=%d;env.tick(s,.03);land();z.paint();true"%month)
  p.wait_for_timeout(360)
  rows=ev("""(()=>{let r=[];g178.traverseVisible(m=>{if(m.name.startsWith('CS-028')&&m.count>0){let g=m.geometry;g.computeBoundingBox();r.push([m.name,m.count,g.boundingBox.max.y])}});return r})()""")
  assert ev("window.__ice.season178")==month
  height=max(r[2] for r in rows)
  print(month,len(rows),height,flush=True)
  assert sum(r[1] for r in rows if '近' in r[0])>=12
  assert ((height<.25 and all(r[2]<.13 for r in rows if '远' in r[0])) if month==3 else height>1 if month==2 else .25<height<1)
 if len(sys.argv)>2:
  p.wait_for_timeout(1500)
  snap('winter',3)
 b.close()
 assert not errors
