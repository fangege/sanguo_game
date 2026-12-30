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
 p=b.new_page(viewport=dict(width=920,height=540))
 errors=[]
 def err(a):errors.append(str(a));print(str(a)[:1100],flush=True)
 p.on('pageerror',err);p.on('console',lambda e:err(e.text) if e.type=='error' else None)
 p.set_default_timeout(300000)
 p.goto(f.as_uri());p.wait_for_function('window.ready===true')
 def ev(s):return p.evaluate('a=>window.test(a)',s)
 def out(s):print(ev(s),flush=True)
 assert ev("""z.render.setPixelRatio(.38);startGame(W.act(W.fresh(),'meet')[0],true);doIt(':farm189');
 view==='farm189'&&s.farm.length===36&&s.farm.every((b,j)=>!solid177.hit(...W.place189(j)))""")
 assert ev("""(()=>{
 let rows=0
 for(const c of W.cropList){
  doIt(':month189 '+c.month);doIt(':var189 '+c.i)
  if($('paper').querySelectorAll('.phases189 img').length===5&&$('paper').innerText.includes(c.name+'种'))rows++
 }
 return rows})()""")==20
 out("'PASS all 20 guide cards and 36 positions'")
 def action(kind,cond):
  assert ev("aim169()?.id")==kind,ev('aim169()')
  p.keyboard.press('e')
  p.wait_for_function("window.test('!busy')")
  assert ev(cond),ev("[s.hand,s.palm,s.pos,s.farm[0],$('note').innerText,view]")
  print('PASS',kind,flush=True)
 pos="s.pos=[928.035,589.984-.47];land();me().yaw=0;"
 ev("close();"+pos+"select169('hoe',false)")
 action('field','s.farm[0].soil&&s.power===98')
 ev("""panel('bag');$('paper').querySelector('[data-ch^=":palm189"]').click()""")
 action('sow189',"s.farm[0].crop==='crop15'&&num('sow15')===5")
 ev("s.pos=[921.7,587.67];land();select169('pail',false)")
 action('fill189','s.water189===3')
 ev(pos+"true")
 action('water','s.water189===2&&s.farm[0].wet===s.day')
 assert ev("""s.pos=W.xy('home');[s]=W.act(s,'sleep');[s]=W.act(s,'wait',null,21);sync();refresh();
 s.help189.length===1&&read().farm[0].wet===2""")
 ev(pos+"s.farm[0].age=7;sync();select169('knife',false);me().yaw=0")
 action('reap189',"num('crop15')===2&&!s.farm[0].crop")
 assert ev("""s.pos=W.xy('town');s.t=600;land();doIt(':farm189');doIt('buy sow16');doIt('bulk');num('sow16')===1&&s.cash===40""")
 out("'PASS watering round, reload, seed shop, sales'")
 b.close()
 assert not errors,errors
