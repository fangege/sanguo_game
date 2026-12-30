"""Compare game logic along the same route. All diagnostics stay in a temporary copy."""
from pathlib import Path
import sys,tempfile,os
from playwright.sync_api import sync_playwright
source=Path(sys.argv[1]).read_text()
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
hook="""
window.checkRows=()=>{
 const results=[]
 const route=routes.plan(s,'town')
 for(const t of [0,.08,.15,.26,.5,.71,.94,1,.5,.08,0]){
  const test={...s,pos:route.at(t).p.slice(0,2)}
  const rows=[]
  for(let i=0;i<380;i++)env.tick(test,0)
  z.group.traverse(o=>{
   if(o.name!=='稻行'||!o.visible)return
   const p=o.geometry.attributes.position.array
   let sum=0
   for(let j=0;j<p.length;j++)sum=(Math.imul(31,sum)+Math.round(p[j]*1e6))|0
   rows.push([p.length,sum])
  })
  results.push(rows.sort())
 }
 return results
}
startGame(Object.assign(W.fresh(),{met:true,seed174:174}),true);view='test'
window.runRoute=()=>{
 const plan=routes.plan(s,'town'),samples=[],frames=720
 if(!plan)throw Error('route')
 const origin=JSON.stringify(s)
 const begin=performance.now()
 env.tick(s,0)
 const reset=performance.now()-begin
 for(let i=0;i<=frames;i++){
  const v=plan.at(i/frames)
  const x={...s,pos:v.p.slice(0,2)}
  const t=performance.now()
  env.tick(x,1/30)
  samples.push(performance.now()-t)
 }
 const sorted=samples.slice().sort((a,b)=>a-b)
 const slow=samples.filter(n=>n>8)
 if(origin!==JSON.stringify(s))throw Error('game state changed')
 return {reset,length:plan.length,steps:samples.length,over8:slow.length,over16:samples.filter(n=>n>16.67).length,
  p99:sorted[Math.floor(samples.length*.99)],worst:sorted.at(-1),total:samples.reduce((a,b)=>a+b,0)}
}
"""
assert source.count(anchor)==1
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 f=Path(tmp)/'game.html';f.write_text(source.replace(anchor,hook))
 b=pw.chromium.launch(executable_path=os.environ.get("CHROME","/tmp/chromium"),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=740,height=396))
 errors=[]
 p.on('pageerror',lambda e:errors.append(str(e)))
 p.set_default_timeout(180000)
 p.goto(f.as_uri());p.wait_for_function('!!window.runRoute')
 for i in range(3):print(p.evaluate('runRoute()'),flush=True)
 import hashlib
 rows=p.evaluate('checkRows()')
 assert sum(len(i) for i in rows)>0
 print('rice',list(map(len,rows)),hashlib.sha256(str(rows).encode()).hexdigest(),flush=True)
 b.close()
 assert not errors,errors
