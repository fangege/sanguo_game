"""Apply to an authorized gallery.js or single-file offline HTML from V1.95.0."""
from pathlib import Path
import sys,json
here=Path(__file__).parent
def read(n):return (here/(n+'.js')).read_text()
s=Path(sys.argv[1]).read_text()
assert 'V1.95.0' in s
s=s.replace('V1.95.0','V1.96.0')
changes=[]
def edit(a,b):
 global s
 assert s.count(a)==1,(a[:70],s.count(a))
 s=s.replace(a,b)
 changes.append((a,b))
def before(a,b):edit(a,b+a)
def after(a,b):edit(a,a+b)
before(' function act(state,op,',read('story'))
after('return {tales195,','step196,titles196,valid196,byPen196,pen196,west196,water196,mill196,fodder196,')
after(' function init189(s){','\n  init196(s)')
after("give(s.bag,c.k,n,s.day+c.life-1)","\n  s.estate196.picked=true;if(j>=36)s.estate196.westPick=true")
before("  case 'find195':","  case 'estate196':msg=estateAct196(s,k,pay);break\n")
edit('W.valid195(x)&&','W.valid195(x)&&W.valid196(x)&&')
edit('if(!s.farm)return !s.gift189','if(!s.farm)return !s.gift189&&!s.estate196?.west')
edit('s.farm.length===36','s.farm.length===(s.estate196?.west?48:36)')
edit('const dry=s.farm.map','const dry=s.farm.slice(0,36).map')
edit('const place189=j=>[928.035','const place189=j=>j>=36?[841.566+.436*(j%4),553.28+.576*(Math.floor(j%12/4)-1)]:[928.035')
edit('for(const p of [[921,587.67],[926,577.95]])','for(const p of (s.estate196.west&&dist(s.pos,water196)<.71?[water196]:[[921,587.67],[926,577.95]]))')
edit('if(Math.abs(s.pos[0]-930.7)>4.4||Math.abs(s.pos[1]-590.56)>2.65)return','const west=s.estate196.west&&dist(s.pos,west196)<2.86\n  if(!west&&(Math.abs(s.pos[0]-930.7)>4.4||Math.abs(s.pos[1]-590.56)>2.65))return')
edit('for(let j=0;j<36;j++){','for(let j=west?36:0;j<(west?48:36);j++){')
edit('new T.inst(shape,fieldMat,36)','new T.inst(shape,fieldMat,48)')
edit('mat,36*6)','mat,48*6)')
after('frame189.visible=W.dist(s.pos,[930.7,590.56])<76','||!!s.estate196.west&&W.dist(s.pos,W.west196)<76')
before(' function showFarm189(s,a,u){',read('yard'))
after('shopTick(s,dt,clock);update195(s,dt,clock)',';yard196(s,clock)')
before(" add(921,587.67,.56,'well')"," add(...W.pen196,1.04,'pig196',0,.82)\n add(...W.water196,.2,'water196')\n")
before("   if(o.kind==='pond'&&b>", "   if(o.kind==='pig196'&&!state()?.estate196?.pen||o.kind==='water196'&&!state()?.estate196?.west)continue\n")
before('function progress(){',read('journal'))
after('function progress(){',"if(s.met)return goal196();")
edit("str=date()+W.time(s.t)+m+prompt+s.cash+goal+power","str=date()+W.time(s.t)+m+prompt+s.cash+goal+step+power")
before(" $('quest').innerHTML='<b>'+goal", " $('quest').dataset.op=s.met?':estate196':':book'\n")
after("style184.textContent=`","""
#zx .milestones{display:grid;grid-template-columns:repeat(6,1fr);gap:3px;margin:6px 0 12px}
#zx .milestones span{font-size:12px;background:#a577361a;text-align:center;padding:5px 0;color:#7a684e;border-radius:3px}
#zx .milestones .current{background:#985020;color:#fff4d8;font-weight:700}
#zx .milestones .done{background:#325846;color:#ffefc3}
#zx .estate196 small{line-height:1.55}
""")
after("function custom184(id){","""
 if(id==='estate196'){journal196();return true}
 if(id==='confirm196'){
  show('西田过户',say('东到沈家西院，西到东屯渡集。三百文当面点清，田契与田边水缸一并交割。')+tip('随身 '+s.cash+' 文　钱箱不动')+row(s.cash>=300?hot('付 300 文赎田','estate196 redeem'):goHome196(),soft('再想想',':estate196')))
  return true
 }
""".replace('goHome196()', "b('回家取钱',':walk-home')"))
before("   if(action==='trail195')", "   if(action==='west196'||action==='pen196')return go196(action==='west196')\n")
before("  if(['waterwheel','countrywork',","  if(op==='estate196')save('.before')\n")
before("  if(op==='job'){panel('manor');return}","  if(op==='estate196')return panel('estate196')\n")
after("function direct169(){","\n if(s.estate196.pen&&W.byPen196(s))return false")
before(" const site=nearby195();if(site)return enter195", " if(s.estate196.pen&&W.byPen196(s))return panel('estate196')\n")
before(" if(nearby195())return nearby195().title", " if(!trip&&s.estate196.pen&&W.byPen196(s))return '西墙猪圈'\n")
edit("row(hot('三亩田',':farm189')","row(hot('庄园主线',':estate196'),b(s.estate196.west?'四块田':'三块田',':farm189')")
edit("<b>三亩田</b>　已种 '+sprouts.length+' / 36 格","<b>'+(s.estate196.west?'四块田':'三块田')+'</b>　已种 '+sprouts.length+' / '+s.farm.length+' 格")
edit("三亩荒田',930","竹溪家田',930")
edit("水桶空了 · 井边或芦苇塘按 E","水桶空了 · 井边、塘边或西田水缸按 E")
edit("tip('旧田在集与田庄之间，今冬仍归沈家。')","tip(s.estate196.west?'西田已归自家。':'旧田在集与田庄之间，仍归沈家。')+row(hot('庄园主线',':estate196'))")
for a in ["case 'book':show('家书 · 冬日八事',","case 'manor':show('沈家田庄',","case 'family':show('旧物与家事',","case 'road':show('新桥 · 路口',"]:
 after(a,"row(hot(goal196()[0],':estate196'))+")
after("""'<div class="row192 foot192">'+""","(m===W.mill196&&W.step196(s)===6?hot('核对木牌',':estate196'):'')+")
edit("水桶空了 · 去院里井边或芦苇塘打水","水桶空了 · 井边、塘边或西田水缸可打水")
after("const visible184=W.local184(s)","""
 for(const [id,p] of [['west',W.west196],['pen',W.pen196]]){
  const el=$(id+'196pin')
  if(!el)continue
  const r=W.dist(s.pos,p)
  if(!s.estate196[id]||me().ride||r>15||r<1.7){el.hidden=true;continue}
  const a=T.vec([...p,(z.f.floor(...p)??z.f.base(...p))+(id==='pen'?.141:.08)]).project(z.camera)
  el.hidden=a.z>1||a.z<0||Math.abs(a.x)>.92||Math.abs(a.y)>.82
  if(!el.hidden){el.style.left=(a.x+1)*50+'%';el.style.top=(1-a.y)*50+'%'}
 }
""")
before(" bind169()\n $('zx').onclick",""" for(const [id,t] of [['pen','西墙猪圈'],['west','自家西田']]){
  const el=document.createElement('span')
  el.id=id+'196pin';el.className='pin';el.textContent=t;el.hidden=true;$('pins').append(el)
 }
""")
edit("b(sale?'回铺子':'去田边',sale?':use':':walk-field')","b(sale?'回铺子':'去家田',sale?':use':':walk-field')+(s.estate196.west?b('去西田',':west196'):'')")
Path(sys.argv[2]).write_text(s)
if len(sys.argv)>3:Path(sys.argv[3]).write_text(json.dumps(changes,ensure_ascii=False,separators=(',',':')))
