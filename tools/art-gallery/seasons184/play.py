from playwright.sync_api import sync_playwright
import sys,os,tempfile
from pathlib import Path
source=Path(sys.argv[1]).read_text()
anchor="if(cityView||location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')"
assert source.count(anchor)==1
hook="""window.test=code=>eval(code);panel('intro');window.ready=true"""
with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
 f=Path(tmp)/'test.html';f.write_text(source.replace(anchor,hook))
 b=pw.chromium.launch(executable_path=os.getenv("CHROME"),args=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
 p=b.new_page(viewport=dict(width=1200,height=720))
 errors=[]
 def err(a):errors.append(str(a));print(str(a)[:1100],flush=True)
 p.on('pageerror',err);p.on('console',lambda e:err(e.text) if e.type=='error' else None)
 p.set_default_timeout(170000)
 p.goto(f.as_uri());p.wait_for_function('window.ready===true')
 def ev(s):return p.evaluate('a=>window.test(a)',s)
 def out(s):print(ev(s),flush=True)
 assert ev("""startGame({...W.fresh(),seed174:184,met:true},true);
  panel('bag');$('paper').querySelector('[data-ch=":almanac"]').click();
  doIt(':detail184 winterCap');view""")=='almanac'
 p.screenshot(path=sys.argv[1]+'.png')
 assert ev("""letIcons184: {doIt(':season184 4')}
 [document.querySelectorAll('.plants184 button').length,new Set(Object.keys(W.items).map(k=>goods184.icon(k))).size]""")==[70,70]
 print('70 guides and distinct icons',flush=True)
 assert ev("""doIt(':season184 2');doIt(':detail184 chestnut')
 constBefore: {const first=$('specimen184').querySelector('canvas').toDataURL()
 doIt(':turn184');first!==$('specimen184').querySelector('canvas').toDataURL()}""")
 p.set_viewport_size(dict(width=844,height=390))
 assert ev("doIt(':season184 3');$('paper').scrollWidth<=$('paper').clientWidth+1")
 out("""(()=>{
  let seen=new Set(),spots=0,counts=[]
  for(const day of [1,5,15,43,71,99]){
   const state={...s,day},r=W.scatter(state)
   counts.push(r.all.length)
   for(const {k,p,j} of r.all){
    if(!W.current(state,k)||z.f.afloat(...p)||solid177.hit(...p))throw Error('blocked '+k)
    const player={...state,pos:p,tool:{hoe:true},hand:W.flora[k].tool||'pick'}
    if(W.targets(player)?.id!==k||!W.count(W.act(player,'strike',0)[0].bag,k))throw Error('aim '+k+' '+j)
    seen.add(k);spots++
   }
  }
  if(seen.size!==37)throw Error('missing species')
  return {species:seen.size,spots,counts}
 })()""")
 assert ev("doIt(':seek wild');trip?.to")== 'wild'
 assert ev("""cancelWalk();s.pos=W.scatter(s).winterCap[0].slice();land();sync();
  env.tick(s,.04);art.tick(s,.04,env);doIt(':use');busy?.id""")=='winterCap'
 p.wait_for_function("window.test('!busy')")
 assert ev("W.count(s.bag,'winterCap')")>=1
 assert ev("""s.pos=W.xy('home');land();s.bag.push({k:'ear',n:1,exp:2});panel('home')
  doIt(':crafts');doIt('craft184 mushRice');view==='crafts'&&W.count(s.bag,'mushRice')===1""")
 assert ev("""s.bag.push({k:'fruit',n:5,exp:2});doIt(':kind184 1');doIt('craft184 dryFruit')
  save();valid(read())&&read().rack[0].ready===2""")
 assert ev("""s=W.act(read(),'sleep')[0];doIt('collect184 0');W.count(s.bag,'dryFruit')""")==1
 assert ev("""s.pos=W.xy('town');s.t=610;land();panel('sell');doIt('sell dryFruit 1')
  s.cash===66&&!W.count(s.bag,'dryFruit')""")
 assert ev("""constOld: {const old={...W.fresh(),day:15,end:true,met:true,savings:341}
  delete old.rack;delete old.seasons184
  startGame(old,true);save();const loaded=read()
  !loaded.end&&loaded.t===360&&loaded.savings===341&&date()==='春月1日'}""")
 assert ev("s.day=127;save();read().day===127")
 print('PASS turntable, small screen, route, pickup, cooking, drying, sale and save migration',flush=True)
 b.close()
 assert not errors
