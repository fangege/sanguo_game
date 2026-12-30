from playwright.sync_api import sync_playwright
import sys,tempfile,os
from pathlib import Path
src=Path(sys.argv[1]).read_text().replace('window.startCounty=true;', 'window.startCounty=false;')
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert src.count(anchor)==1
src=src.replace('group.userData.clay187=mud.finish()', 'window.town187=group;group.userData.clay187=mud.finish()').replace(anchor,"window.go187=i=>{shot=i;aim()};window.ready187=true;shot=1;exhibit()")
with tempfile.TemporaryDirectory() as d,sync_playwright() as pw:
 f=Path(d)/'app.html';f.write_text(src)
 b=pw.chromium.launch(executable_path=os.getenv("CHROME"),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=860,height=478))
 errors=[]
 def err(e):errors.append(str(e));print('ERROR',str(e)[:220],flush=True)
 p.on('pageerror',err)
 p.on('console',lambda c:err(c.text) if c.type=='error' else print(c.type,c.text[:105],flush=True))
 p.set_default_timeout(130000)
 p.goto(f.as_uri()+'?village=1',wait_until='domcontentloaded')
 p.wait_for_function('window.ready187===true')
 data=p.evaluate("""()=>{const {lots,bins}=town187.userData.clay187;return [lots.length,lots.reduce((a,l)=>(a[l.source]=(a[l.source]||0)+1,a),{}),town187.userData.village165,bins.map(o=>o.count),lots.slice(0,3).map(t=>[t.x,t.z,[...t.m.elements]]),lots.filter(t=>t.source==='散户').map(({x,z})=>[x,z])]}""")
 print('DATA',data,flush=True)
 assert data[0]>160
 for i in [1,2,3]:
  if i!=1:p.evaluate('i=>go187(i)',i)
  p.wait_for_timeout(850)
  print(i,p.evaluate("town187.userData.clay187.bins.map(x=>x.count)"),flush=True)
  p.screenshot(path='rural%d.png'%i,timeout=180000)
 print('ERRORS',len(errors),flush=True)
 assert not errors
 b.close()
