"""Apply guarded gameplay-only edits to the private V1.87.0 game."""
import sys,hashlib,json
from pathlib import Path
root=Path(__file__).parent
def part(file):return (root/(file+'.js')).read_text().rstrip()
def patch(source):
    i=source.index('function Winter(){')
    j=source.index(')({scene:lm',i)
    s=source[i:j]
    assert hashlib.sha256(s.encode()).hexdigest()=='976e2d928b7fbea9e6568eb715ca8fca141662151dea80b85447f3f7af77884c'
    edits=[]
    def edit(a,b):
        nonlocal s
        if s.count(a)!=1:raise ValueError((a[:100],s.count(a)))
        edits.append([a,b])
        s=s.replace(a,b)
    def span(a,b,v):
        k=s.index(a)
        edit(s[k:s.index(b,k)],v+'\n')
    def line(a,v):edit(s[s.index(a):].splitlines()[0],v)
    edit('// One source of shape and colour',part('crops')+'\n// One source of shape and colour')
    edit('  if(fruits[k]){',part('shapes')+'\n  if(extra189()){}else if(fruits[k]){')
    edit(' const forage=k=>',part('rules')+'\n const forage=k=>')
    edit(' function supplies(s,key)',part('kitchen')+'\n function supplies(s,key)')
    edit('...Object.keys(crafts)])]',"...Object.keys(crafts).filter(k=>items[k][3]>0),...Object.keys(crops189)])]")
    edit('  return foodState(s)','  init189(s)\n  return foodState(s)')
    edit('(!tools[k]||s.tool[k])','(!tools[k]||s.tool[k]||s.gift189)')
    edit("  const match=!tool||tool===s.hand","  const match=!tool||tool===hand189(s)")
    edit('  for(const {k,j,p} of local184(s)){','  const aim=farmAim189(s,yaw)\n  if(aim)return aim\n  for(const {k,j,p} of local184(s)){')
    span("   if(s.plants[j])add('field'",'  return best\n }\n function strike','  }')
    span("  if(id==='field'){\n   work(s,15","  if(forage(id)){\n   const def=","  if(a.farm)return [tend189(s,a),a]")
    edit('  s.days.push({day:s.day','  grow189(s)\n  s.days.push({day:s.day')
    edit("  cook(s);s.t=wake","  cook(s);s.t=wake;mother189(s)")
    edit("  mark(s)\n  if(!s.first","  init189(s);mother189(s)\n  mark(s)\n  if(!s.first")
    edit("case 'meet':if(k==='veg')", """case 'parcel189':here('home');check(!!s.parcel189,'已经领过');give(s.bag,s.parcel189,6);delete s.parcel189;msg='收好六份种子';break
  case 'meet':if(k==='veg')""")
    edit("s.met=true;cook(s);msg=s.me?", "s.met=true;init189(s);cook(s);msg=s.me?")
    edit("  if(key!=='rice'&&count(s.store,key)<n)key='rice'\n  if(key!=='rice')take(s.store,key,n)", """  const greens=key==='veg'&&s.store.filter(r=>group184.veg189.includes(r.k)).reduce((a,r)=>a+r.n,0)>=n
  if(greens){
   let needed=n
   for(const r of [...s.store])if(needed&&group184.veg189.includes(r.k)){
    const takeN=Math.min(needed,r.n);take(s.store,r.k,takeN);needed-=takeN
   }
  }else{
   if(key!=='rice'&&count(s.store,key)<n)key='rice'
   if(key!=='rice')take(s.store,key,n)
  }""")
    edit("  use(s,'rice',n);use(s,'wood',1)", "  use(s,'rice',n);use(s,'wood',1);s.ash189=(s.ash189||0)+1")
    edit("  work(s,mins,ep)\n  if(delay)", "  work(s,mins,ep)\n  if(parts.wood)s.ash189=(s.ash189||0)+parts.wood\n  if(delay)")
    edit("case 'craft184':here('home');msg=process184(s,k);break","""case 'craft184':here('home')
   if(k==='ash'){check(s.ash189>0,'生火做饭后可取草木灰');s.ash189--;give(s.bag,k,1);msg='草木灰 +1'}
   else msg=process184(s,k)
   break""")
    edit("s.tool.hoe&&s.tool.pail&&count(s.store,'seed')+count(s.bag,'seed')>=3","owned(s,'hoe')&&owned(s,'pail')&&(seedList.some(k=>stock(s,k)>=3)||s.farm.some(b=>b.crop))")
    edit("备齐锄、桶和至少三份菜种","备齐锄头、水桶和三份种子")
    line("  case 'plan':here('field')","")
    edit(' return {flora,areas,season',' return {cap189,canSow,hand189,ready189,wet189,stage189,valid189,cropList,seedList,place189,flora,areas,season')
    edit("function valid(x){return x?.rev===159&&","function valid(x){return x?.rev===159&&W.valid189(x)&&")
    edit('function hud(){','function fieldClock189(){return clock}\nfunction hud(){')
    edit("娘说，开春先种向阳的东畦。去三亩荒田排一排菜种吧。","娘说，先种向阳的东畦吧。打开背包，翻翻农事册。")
    edit("['rice','wood','free','letter','veg','egg','seed','grain'].includes(x)","['rice','wood','free','letter','veg','egg',...seedList,...group184.veg189].includes(x)")
    # Scene and controls
    scene=part('scene')
    if scene:
        span(' function rows(wet){',' const furrows=rows(false),damp=rows(true)',scene)
        edit(' const furrows=rows(false),damp=rows(true)','')
        span(' const fields=[0,1,2].map',' // staggered winter grove',' for(let q=0;q<504;q++)rand()')
        span('  fields.forEach((row,j)=>','  scatter184(s,a,u)','  showFarm189(s,focus,u)')
        edit('  ring.visible=!!focus?.match','  ring.visible=!focus?.farm&&!!focus?.match')
        edit('  let r=W.dist(mp,pt)',"""  const duty=round189(s)
  if(duty&&!z.feast)pt=duty.p
  let r=W.dist(mp,pt)""")
        edit("  others.forEach((p,i)=>{let [x,d]=W.xy(crowd[i])","  carry189(mom,duty,clock)\n  others.forEach((p,i)=>{let [x,d]=W.xy(crowd[i])")
    # Client
    if part('ui'):
        client189(edit,span,line)
    html=(source[:i]+s+source[j:]).replace('V1.87.0','V1.89.0')
    html=html.replace('window.startCounty=true;window.ZXgrove=true;', 'window.startCounty=false;window.ZXgrove=false;')
    return html,[[a,b] for a,b in edits if a!=b]
def client189(edit,span,line):
    edit("show('山货加工',","show('农产与山货加工',")
    edit("   rows+=line(sprite(k)+W.items[k][0]","   rows+=line(sprite(k)+(k==='rice'?'碾米':W.items[k][0])")
    edit('function detail184(k){',part('ui')+'\nfunction detail184(k){')
    edit(" if(id==='almanac'){"," if(id==='farm189'||id==='seeds'){farmPanel189();return true}\n if(id==='almanac'){")
    edit(" if(op==='almanac'){season184", " if(farmDispatch189(op,k))return true\n if(op==='almanac'){season184")
    edit("  if(op==='plan')return panel('seeds')","  if(op==='parcel189')return panel('home')")
    line(" case 'seeds':show('春耕预排'",'')
    edit("row(b('物候册',':almanac'),b('访古记'", "row(hot('农事',':farm189'),b('物候册',':almanac'),b('访古记'")
    edit("row(soft('找娘',':mother'),soft('看书桌',':family'))", """row(hot('三亩田',':farm189'),soft('找娘',':mother'),soft('看书桌',':family'),s.parcel189?b('领取种子','parcel189'):'')+
 (!s.farm.some(b=>b.crop)?tip('娘备了旧锄头、旧木桶和六份种子。每天清早，娘会帮忙浇最多三格。'):tip('娘今天已浇 '+s.help189.length+' 格 · 成熟 '+s.farm.filter(W.ready189).length+' 格'))""")
    edit("button('物候册',':almanac')+button('行路',':map')", "button('农事',':farm189')+button('物候册',':almanac')+button('行路',':map')")
    edit("   if(fromBag&&(W.snacks[k]||W.dishes[k])){","""   if(fromBag&&(seed189[k]||fert189[k]))actions+=button('拿在手上',':palm189 '+k,'main')
   if(fromBag&&(W.snacks[k]||W.dishes[k])){""")
    edit("const label=k=>W.items[k]?.[0]||chestNames[k]", "const label=k=>W.items[k]?.[0]||(W.hands[k]?handLabel189(k):chestNames[k])")
    edit("head('春耕准备')","head('农具升级')")
    line(" line('菜种 · 8 文'", " line('铁锄每垄省 1 精力，大桶可浇 6 垄。')+")
    edit(" tip('收当季与往季山货、加工品 · 单价见物候册')+", " row(hot('买种子',':farm189'),b('农家肥 · 4 文','buy manure'))+tip('收四季山货、农产品和加工品')+")
    edit("hot('卖山货'+", "hot('卖山货与农产'+")
    edit("tip('家仓　米 '+W.rice(s)+'　柴 '+W.wood(s)+'　冬菜 '+st('veg')","tip('家仓　米 '+W.rice(s)+'　柴 '+W.wood(s)+'　叶菜 '+['veg','crop0','crop2','crop15','crop19'].reduce((n,k)=>n+st(k),0)")
    edit("每碗加冬菜 1","每碗加叶菜 1")
    edit("    const have=W.stock(s,item)", "    const have=item==='strawAsh'?s.ash189||0:W.stock(s,item)")
    edit("+'每份 '+W.price(s,k)+' 文'),ok?", "+(W.price(s,k)?'每份 '+W.price(s,k)+' 文':'家用')),ok?")
    edit("if(k!=='wood')chestTips[k]", "if(k!=='wood'&&W.price(s,k))chestTips[k]")
    edit(" let sig=s.hand+s.belt+JSON.stringify(s.tool)", " let sig=W.hand189(s)+s.belt+JSON.stringify(s.tool)+s.gift189")
    edit("str+=(s.t>=1380?W.wildPlace(s.pos):\"\")+s.hand+s.belt", "str+=(s.t>=1380?W.wildPlace(s.pos):\"\")+W.hand189(s)+s.water189+s.belt+s.gift189")
    edit("<span>'+W.hands[s.hand][0]+'</span></div>'","<span>'+handLabel189(W.hand189(s))+'</span></div>'")
    edit("aria-pressed=\"'+(s.hand===k)+'\" title=\"'+W.hands[k].join(' · ')+'\" class=\"'+(s.hand===k?", "aria-pressed=\"'+(W.hand189(s)===k)+'\" title=\"'+handLabel189(k)+'\" class=\"'+(W.hand189(s)===k?")
    edit(" $('swing').innerHTML=sprite(s.hand)", " $('swing').innerHTML=sprite(W.hand189(s))")
    edit("}else{s.hand=k;close();if(!direct169())","}else{delete s.palm;s.hand=k;close();if(!direct169())")
    edit("if(tool)actions=button(s.hand===k?", "if(tool)actions=button(W.hand189(s)===k?")
    edit(" if(!W.owned(s,k))return note('东屯渡集", " if(!s.met&&W.tools[k]&&!s.tool[k])return note('回老宅见娘，领取旧农具')\n if(!W.owned(s,k))return note('东屯渡集")
    line("  if(k==='field'&&!s.plants", """  if(s.palm)return W.items[s.palm][0]+' × '+num(s.palm)+' · 靠近田垄'
  if(k==='field')return '靠近田垄 · B 选种，长按 E 连续劳作'""")
    edit(" if(W.forage(a.id)&&a.match)", """ if(a.farm){
  if(a.id==='check189')return a.label
  if(!a.match)return '切换 '+(s.belt.indexOf(a.tool)+1)+' '+W.hands[a.tool][0]+' · '+a.label
  if(a.id==='water'&&!s.water189)return '水桶空了 · 井边或芦苇塘按 E'
  return 'E　'+a.label+(a.id==='sow189'?' × '+num(s.palm):a.id==='water'?' · 余 '+s.water189+' 垄':'')
 }
 if(W.forage(a.id)&&a.match)""")
    edit(" if(near('home')&&(!s.met||station()", " if(aim169()?.id==='fill189')return true\n if(near('home')&&(!s.met||station()")
    edit(" const load=new T.Group();bone('Pack')", """ const pouch189=gear.pouch189=new T.Group()
 bone('Palm1')?.add(pouch189);pouch189.visible=false
 const bag189=piece(pouch189,round,0,-.123,.034,.314,.324,.243,0xdba45e)
 piece(pouch189,new T.cylinder(.083,.098,.044,8),0,.016,.036,1,1,1,0x758337)
 const load=new T.Group();bone('Pack')""")
    edit("const pickup=work&&(W.forage(id)&&!ani.a.tool||id==='log')", "const pickup=work&&(W.forage(id)&&!ani.a.tool||id==='log'||id==='reap189')")
    edit("||s.rescue||z.ui.hidden?null:s.hand", "||s.rescue||z.ui.hidden?null:s.palm?'pouch189':s.hand\n  if(s.palm)bag189.material.color.setHex(seed189[s.palm]?.color||0x9c6a3c)")
    edit("tree=k==='wood',mine=k==='rock',dig=k==='field'","tree=k==='wood'||a.farm&&a.tool==='axe',mine=k==='rock'||a.farm&&a.tool==='pick',dig=k==='field'")
    edit("cut=k==='brush'||W.forage(k)", "cut=k==='brush'||a.farm&&a.tool==='knife'||W.forage(k)")
    edit("   const [x,d]=ani.a.p\n   for(let i=0;i<30", "   const [,d]=ani.a.p,x=place189(ani.a.j-ani.a.j%4)[0]+.654\n   for(let i=0;i<30")
    edit("const hard=k==='rock',chop=k==='wood',soil=k==='field',gather=W.forage(k)||id==='log'","const hard=k==='rock'||ani.a.farm&&ani.a.tool==='pick',chop=k==='wood'||ani.a.farm&&ani.a.tool==='axe',soil=k==='field'||k==='feed189',gather=W.forage(k)||id==='log'||k==='reap189'||k==='sow189'")
    edit("k==='fish'?[0x99d5ef", "(k==='fish'||k==='fill189')?[0x99d5ef")
    edit("  if(hold169&&hit.a)swing169(true)", """  if(hold169&&hit.a){
   if(hit.a.farm){
    const next=aim169(),span=['field','water'].includes(hit.a.id)?12:4
    if(hit.a.id==='fill189'||next?.id!==hit.a.id||Math.floor(hit.a.j/span)!==Math.floor(next.j/span))return stop169()
   }
   swing169(true)
  }""")
    edit(" if(busy){z.clear();me().player=", " if(busy){if(busy.a?.farm)clock+=dt;z.clear();me().player=")
    edit("if(a||s.hand==='pail')return", "if(a||s.palm||s.hand==='pail')return")
    edit(" const baseLen=!a?320:W.forage(id)", " const baseLen=!a?320:a.farm?({field:690,water:815,tidy189:710,fill189:670})[a.id]||467:W.forage(id)")
    edit("  if(active&&!view&&!e.repeat&&/^[1-6]$/", """  if(active&&!view&&e.key.toLowerCase()==='e'&&aim169()?.farm&&direct169()){
   e.stopImmediatePropagation();e.preventDefault()
   if(!e.repeat&&!hold169){hold169={key:true};swing169()}
   return
  }
  if(active&&!view&&!e.repeat&&/^[1-6]$/""")
    edit("function bind169(){", "function bind169(){\n window.addEventListener('keyup',e=>{if(e.key.toLowerCase()==='e'&&hold169?.key)stop169()},true)")
if __name__=='__main__':
    inp,out=sys.argv[1:]
    game,edits=patch(Path(inp).read_text())
    if out=='--edits':print(json.dumps(edits,ensure_ascii=False))
    elif Path(inp).resolve()!=Path(out).resolve():Path(out).write_text(game)
    else:raise ValueError('Choose a new file')
