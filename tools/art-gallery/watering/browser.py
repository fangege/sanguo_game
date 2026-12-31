"""Check farm panel, home panel, save and reload in a fresh profile with matching models."""
from pathlib import Path
import tempfile,sys,os
from playwright.sync_api import sync_playwright
offline=Path(sys.argv[1]).read_text()
js=Path(sys.argv[2]).read_text()
head,tail=offline.split('</script><script>',1)
tail=tail[tail.index('</script>'):]
hook="""window.checkFarm194=()=>{
 startGame(W.fresh(),false); close()
 Object.assign(s,{met:true,t:360,day:15,gift189:true})
 s.farm=Array.from({length:36},()=>({wild:'',soil:true,wet:0,crop:'crop0',age:0,days:4}))
 const result=[]
 for(const time of [381,386,391]){
  ;[s]=W.act(s,'wait',null,time-s.t)
  panel('farm189')
  result.push([s.farm.filter(b=>b.wet===s.day).length,$('paper').textContent.includes('娘今天已浇 '+s.help189.length+' / 3 块地')])
 }
 save()
 const saved=read()
 if(!saved)throw Error('save invalid')
 startGame(saved,true)
 panel('home')
 return [result,$('paper').textContent.includes('娘今天已浇 3 / 3 块地'),s.help189,s.farm.filter(b=>b.wet===s.day).length]
}
"""
mark="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit()"
assert js.count(mark)==1
js=js.replace(mark,hook+mark).replace('o.render(s,r),p?.annotate()','p?.annotate()')
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'index.html'
 path.write_text(head+'</script><script>'+js+tail)
 b=pw.chromium.launch(executable_path=os.getenv('CHROMIUM'),args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 t=b.new_page(viewport={'width':1024,'height':590})
 errors=[]
 t.on('pageerror',lambda e:errors.append(str(e)))
 t.set_default_timeout(145000)
 t.goto(path.as_uri()+'?zhuxi=1#SCENE-002',wait_until='domcontentloaded')
 t.wait_for_function('!!window.checkFarm194')
 assert 'V1.93.2' in t.title()
 data=t.evaluate('checkFarm194()')
 print(data,errors,flush=True)
 assert not errors and data==[[[12,True],[24,True],[36,True]],True,[0,12,24],36]
 print('PASS UI and saved game',flush=True)
 b.close()
