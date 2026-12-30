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
 p=b.new_page(viewport=dict(width=1120,height=630))
 errors=[]
 def err(a):errors.append(str(a));print(str(a)[:1100],flush=True)
 p.on('pageerror',err);p.on('console',lambda e:err(e.text) if e.type=='error' else None)
 p.set_default_timeout(100000)
 p.goto(f.as_uri());p.wait_for_function('window.ready===true')
 def ev(s):return p.evaluate('a=>window.test(a)',s)
 def out(s):print(ev(s),flush=True)
 proxies=ev('(()=>{let hidden=0,visible=0\n for(const [id,box] of Object.entries(sr)){\n  const low=pp(id,box)\n  if(low.drawRange.count===0)hidden++;else visible++\n  low.dispose()\n }\n return [hidden,visible]})()')
 print('loading shapes',proxies,flush=True)
 assert sum(proxies)==98 and proxies[0]>40

 import base64
 ev("""window.root=z.group;while(root.parent)window.root=root.parent;
 window.place179=(x,d,month=3)=>{s.pos=[x,d];s.t=635;s.tint=month;s.sky=0;land();env.tick(s,.04);art.tick(s,.04,env);z.hero.visible=false;z.paint();return s.pos};
 window.shoot=(x0,d0,h0,x1,d1,h1,deg)=>{
  const c=z.camera
  c.position.copy(T.vec([x0,d0,z.f.base(x1,d1)+h0*.082]));c.lookAt(T.vec([x1,d1,z.f.base(x1,d1)+h1*.082]));c.fov=deg;c.updateProjectionMatrix()
  z.render.render(root,c);return z.render.domElement.toDataURL()
 };true""")
 def snap(k,a,b,c,d,e,f,deg=47,mo=3):
  out(f'place179({a},{b},{mo})')
  p.wait_for_timeout(1000)
  data=ev(f"shoot({a},{b},{c},{d},{e},{f},{deg})")
  Path(sys.argv[1]+k+'.png').write_bytes(base64.b64decode(data.split(',')[1]))
  out('[z.render.info.render.calls,z.render.info.render.triangles]')
 snap('tea',913.95,801.2,1.77,919.2,805.3,.47)
 snap('tea2',916,811.7,1.33,918.8,814.3,.5)
 snap('rice',826,661.2,1.5,827,657,.42)
 snap('wild',1120,845,1.27,1122,849,.19)
 snap('camp',419,689,1.28,421,691,.6)
 snap('pasture',682,144,1.36,678,141,.5)
 snap('garden',642,585,1.56,640,582,.46)
 snap('fish',584.5,339.5,1.08,587.4,335,.56)
 snap('look',405,655,1.33,399,652,.62)
 snap('briar',906,581,1,907.6,580,.24)
 snap('log',909.2,586.96,.9,908,585.4,.15)
 snap('rocks',922,572,.91,922,574.4,.21)
 info=ev("""(()=>{
 const result={}
 root.traverse(m=>{
  const key=m.geometry?.name
  if(!key||!['tea179','briar179','blade179','rush179','reed179','rice179','litter179'].includes(key))return
  result[key]=(result[key]||0)+(m.count??1)
  const geo=m.geometry
  if(![...geo.attributes.position.array].every(Number.isFinite))throw Error(key)
 })
 return result
 })()""")
 print(info,flush=True)
 assert info['tea179']==72 and info['rice179']==140 and info['briar179']==3
 assert info['reed179']==52
 assert info['rush179']>0 and info['blade179']>0
 limits=[(.15,.32),(.4,.68),(.69,.92),(.06,.16)]
 for yr in (3,0,1,2,3):
  res=ev("""(()=>{place179(827,660,%d);z.paint()
   const g=root.getObjectByName('稻香驿 · 稻行').geometry;g.computeBoundingBox()
   return [window.__ice.season178,g.boundingBox.max.y]})()"""%yr)
  print('rice',res,flush=True)
  assert res[0]==yr and limits[yr][0]<res[1]<limits[yr][1]
 b.close()
 assert not errors
