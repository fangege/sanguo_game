"""Run the production game module against the corresponding offline model pack in a fresh browser profile."""
import os,sys,tempfile,base64
from pathlib import Path
from playwright.sync_api import sync_playwright
offline=Path(sys.argv[1]).read_text()
script=Path(sys.argv[2]).read_text()
head,tail=offline.split('</script><script>',1)
tail=tail[tail.index('</script>'):]
draw='o.render(s,r),p?.annotate()'
assert script.count(draw)==1
script=script.replace(draw,"""(window.frame2=()=>{o.render(s,r);return o.domElement.toDataURL('image/png').split(',')[1]}),p?.annotate()""").replace('let landArt\n window.__land2','''let landArt
 window.test2={
 state:()=>[active,view,showing,walking2,s.pos,newArt,!!landArt,z.hero.visible,env.weather],
 game:()=>{close();s.pos=[821.6,560.84];land();save();return read().pos},
 home:()=>{s.pos=[923,587];land();return read().pos},
 check:()=>{save();return read()?.pos??null},
 art:()=>{let a=z.group;while(a.parent)a=a.parent;return !!a.getObjectByName('东屯渡 · 春水两岸')?.visible}
 }
 window.__land2''')
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 path=Path(tmp)/'index.html'
 path.write_text(head+'</script><script>'+script+tail)
 b=pw.chromium.launch(executable_path=os.getenv('CHROMIUM'),args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 t=b.new_page(viewport={'width':1024,'height':590})
 err=[]
 def error(e):
  print(str(e)[:800],flush=True);err.append(str(e)[:800])
 t.on('pageerror',error)
 t.on('console',lambda e:error(e.text) if e.type=='error' else None)
 t.set_default_timeout(120000)
 t.goto(path.as_uri()+'?zhuxi=1#SCENE-002',wait_until='domcontentloaded')
 t.wait_for_function('!!window.frame2&&!!window.test2')
 def status():
  t.wait_for_timeout(280)
  state=t.evaluate('[...test2.state(),test2.art()]')
  print(state,flush=True)
  return state
 def button(k):
  t.locator('#zhx [data-c="'+k+'"]').click(timeout=6500)
 assert status()[1]=='intro'
 assert 'V1.93.0' in t.title()
 t.get_by_text('浏阳河 · 两岸新景',exact=True).click(timeout=6500)
 assert status()[-1]
 if len(sys.argv)>3:
  Path(sys.argv[3]).write_bytes(base64.b64decode(t.evaluate('frame2()')))
 t.keyboard.press('b')
 assert not status()[-1]
 button('compare2')
 for i in [1,2,3,0]:
  button('cam'+str(i));button('yr'+str(i));button('air')
  q=status()
  assert q[-1] and q[-2]==i
 button('play')
 state=status()
 assert state[3] and state[7] and state[-1]
 t.keyboard.down('w');t.wait_for_timeout(340);t.keyboard.up('w')
 assert status()[4]!=state[4]
 assert t.evaluate('test2.check()') is None
 t.keyboard.press('Escape')
 assert status()[2]
 button('game2')
 assert status()[1]=='intro'
 t.get_by_text('推开院门',exact=True).click(timeout=6500)
 assert status()[0]
 pos=t.evaluate('test2.game()')
 assert status()[-1]
 assert t.evaluate('test2.home()')==pos
 assert not status()[-1]
 assert t.evaluate("JSON.parse(localStorage.getItem('changsha-zhuxi-P1')).pos")==pos
 assert not err,err[:2]
 print("PASS intro, region, four views, weather, comparison, walk, isolated save, game, readback and region exit",flush=True)
 b.close()
