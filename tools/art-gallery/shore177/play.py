"""Exercise the real scene and movement. Pass a private build; keep captures local."""
from playwright.sync_api import sync_playwright
import sys,os,tempfile
from pathlib import Path
source=Path(sys.argv[1]).read_text()
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
hook="""window.test=code=>eval(code);panel('intro');window.ready=true"""
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 f=Path(tmp)/'test.html';f.write_text(source.replace(anchor,hook))
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/tmp/chromium'),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 bench=os.environ.get('WATER_BENCH')=='1'
 p=b.new_page(viewport=dict(width=576,height=324) if bench else dict(width=880,height=495))
 errors=[]
 def err(a):errors.append(str(a));print(str(a)[:1100],flush=True)
 p.on('pageerror',err);p.on('console',lambda e:err(e.text) if e.type=='error' else None)
 p.set_default_timeout(100000)
 p.goto(f.as_uri());p.wait_for_function('window.ready===true')
 def ev(s):return p.evaluate('a=>window.test(a)',s)
 def out(s):print(ev(s),flush=True)
 if bench:
  ev("""s.pos=[926,579.6];land();window.g177=z.group;while(g177.parent)window.g177=g177.parent;z.camera.position.copy(T.vec([926,579.6,.27]));z.camera.lookAt(T.vec([926,576,.1]));z.camera.updateProjectionMatrix();true""")
  out("""(()=>{const r=z.render,gl=r.getContext(),px=new Uint8Array(4),ts=[]
  for(let i=0;i<5;i++){
   let t=performance.now();env.tick(s,.033);art.tick(s,.033,env);r.render(g177,z.camera);gl.readPixels(1,1,1,1,gl.RGBA,gl.UNSIGNED_BYTE,px)
   ts.push(Math.round(performance.now()-t))
  }
  return [r.info.render.calls,ts]})()""")
  b.close()
  assert not errors
  sys.exit(0)
 out("""(()=>{
  const m=solid177,f=z.f
  function ok(b,t){if(!b)throw Error(t)}
  const start=s
  const walk=(x,d,a,b)=>f.move([x,d,f.floor(x,d)],a,b,false)
  let tests=0
  for(const key of ['wood','rock']){
   for(let j=0;j<W.nodes[key][0];j++){
    let [x,d]=W.point(key,j)
    ok(m.hit(x,d)?.kind===key,key+j)
    let q=walk(x,d-.67,0,1.45)
    ok(q[1]<d-.19&&!m.hit(q[0],q[1]),key+j+' crossed '+q)
    s={...W.fresh(),pos:[x,d-.61],hand:key==='wood'?'axe':'pick'}
    const aim=W.targets(s,0)
    ok(aim?.id===key&&aim.j===j,'target '+key+j)
    ;[s]=W.act(s,'strike',0)
    ok(!m.hit(x,d),'not released '+key+j)
    ok(walk(x,d-.61,0,.61)[1]>d-.03,'blocked after '+key+j)
    s.day+=2;ok(m.hit(x,d)?.kind===key,'no respawn')
    s=start;tests++
   }
  }
  let contact=walk(919.26,584.68,0,1.84),glance=walk(919.45,584.68,0,1.84)
  ok(contact[1]<585.32,'scenery tree')
  ok(glance[0]>919.48&&!m.hit(glance[0],glance[1]),'slide')
  ok(walk(923,587,0,3)[1]>589.7,'gate')
  ok(walk(924.6,588.5,0,1)[1]<589.22,'rail')
  ok(walk(926,578.3,0,-2)[1]>577.24,'pier')
  ok(walk(926.68,578.3,0,-2)[1]>577.62,'bank')
  s={...W.fresh(),pos:[919.26,585.53]};land();ok(!m.hit(...s.pos),'old save')
  s=start;land()
  let used=0
  for(let x=906;x<938;x+=.18)for(let d=565;d<603;d+=.18){
   const h=m.hit(x,d)
   if(h?.kind==='outcrop'&&!m.hit(h.x,h.z-h.r-.16)){
    ok(walk(h.x,h.z-h.r-.16,0,h.r+.45)[1]<h.z,'outcrop')
    used++;d+=1.2
   }
  }
  ok(used,'no rocks')
  const trips={}
  for(let dest of ['road','wood','rock','fish','field','fruit','log','wild','town','manor','pier','inn','city']){
   const route=routes.plan(s,dest)
   ok(route,'path '+dest)
   for(let i=0;i<=route.length*40;i++){
    let p=route.at(i/(route.length*40)).p
    ok(!m.hit(p[0],p[1]),'path crosses '+dest+' '+p)
   }
   trips[dest]=Math.round(route.length)
  }
  const x=919.26, d=584.68
  const times=[]
  for(let i=0;i<9;i++){
   let t=performance.now()
   for(let j=0;j<500;j++)walk(x+(j%21)*.02,d+.45,0,.21)
   times.push((performance.now()-t)/500)
  }
  return {tests,used,trips,walk_ms:times.sort((a,b)=>a-b)[4]}
 })()""")
 import base64
 ev("""window.scene177=z.group;while(scene177.parent)window.scene177=scene177.parent;window.brook=scene177.getObjectByName('Brook');window.shot177=(x,d,y,X,Z,Y,time=790,weather=0)=>{
  s.t=time;s.sky=weather;s.pos=[x,d];land();env.tick(s,.06);art.tick(s,.06,env);z.hero.visible=false
  const cam=z.camera
  cam.position.copy(T.vec([x,d,y]));cam.lookAt(T.vec([X,Z,Y]))
  cam.fov=48;cam.updateProjectionMatrix()
  z.render.render(scene177,cam)
  return z.render.domElement.toDataURL()
 };true""")
 def snap(label,values):
  data=ev(f"shot177({values})")
  Path(sys.argv[1]+label+'.png').write_bytes(base64.b64decode(data.split(',')[1]))
 snap('pond','926,579.6,.27,926,576,.1')
 snap('river','...W.xy("pier"),.22,...W.xy("port"),-.45')
 snap('rain','926,579.6,.27,926,576,.1,1000,2')
 snap('night','926,579.6,.27,926,576,.1,1320,0')
 b.close()
 assert not errors
