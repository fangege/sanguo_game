"""Upgrade only the verified V1.89.0 gameplay module."""
import hashlib,sys,json
from pathlib import Path
root=Path(__file__).parent
def read(n):return (root/(n+'.js')).read_text().rstrip()+'\n'
def upgrade(src):
    i=src.index('function Winter(){')
    j=src.index(')({scene:lm',i)
    s=src[i:j]
    if hashlib.sha256(s.encode()).hexdigest()!='15b87c2b25f961763890fe5028c568cfc4791a754d5799e025d03ccfe9ea665b':
        raise ValueError('Expected the V1.89.0 module')
    edits=[]
    def change(a,b):
        nonlocal s
        if s.count(a)!=1:raise ValueError((a[:100],s.count(a)))
        edits.append([a,b])
        s=s.replace(a,b)
    def before(a,b):change(a,b+a)
    def span(a,end,b):
        k=s.index(a)
        change(s[k:s.index(end,k)],b+'\n')
    before('const goods184=(()=>',read('catalog')+read('lots')+read('gear'))
    before('  function extra189(){',read('shapes'))
    change('if(extra189())','if(shopArt()||extra189())')
    before(' const tradeGoods=',read('market'))
    before('  init189(s)\n  return foodState', '  init192(s)\n')
    change("pick:['铁镐','采石']","pick:['普通镐','采石']")
    change("W.valid189(x)&&","W.valid189(x)&&W.valid192(x)&&")
    before("  case 'craft184':here('home')","""  case 'fit192':equip192(s,k,batch);msg=batch?'换上'+goodsName(batch):'换回随身用具';break
  case 'bid192':case 'clear192':case 'shop192':
   msg=trade192(s,op,k,n,batch,pay);break
""")
    change("  case 'lock':check(shop||home", "  case 'lock':check(shop||home||counter192(s)")
    change("case 'claim':here('city');","case 'claim':check(city||counter192(s)?.kind==='cloth','请到锦记布庄');")
    change(' return {cap189,canSow',' return {market192,stock192,marketTown,counter192,open192,bids192,supply192,goodsName,chosen,identity192,hasKit,valid192,saleQty,cap189,canSow')
    change("s.tool.pail?6:3","chosen(s,'pail')==='can2'?12:chosen(s,'pail')==='can1'||s.tool.pail&&!s.kits192?.some(k=>kitSlot(k)==='pail')?6:3")
    change("const row=s.farm.slice(j-j%4,j-j%4+4)","const runs=rows192(s,a),row=runs.flatMap(i=>s.farm.slice(i,i+4))")
    change("work(s,0,s.tool.hoe||s.story.learn?1:2)","work(s,0,chosen(s,'hoe')||s.tool.hoe&&!s.kits192?.some(k=>kitSlot(k)==='hoe')||s.story.learn?1:2)")
    change("return '翻好一垄 · 选种播种'","return '翻好 '+runs.length+' 垄 · 选种播种'")
    change("work(s,0,1);s.water189--","work(s,0,1);s.water189-=runs.length")
    change("return '浇好一垄 · 还可浇 '","return '浇好 '+runs.length+' 垄 · 还可浇 '")
    change("label='翻耕一垄'","label=chosen(s,'hoe')==='hoe2'?'翻耕整亩':'翻耕一垄'")
    change("label='浇水一垄'","label='浇水 '+rows192(s,{id,j}).length+' 垄'")
    change("label='收获 '+c.name","label=h==='knife'&&chosen(s,'knife')?(chosen(s,'knife')==='sc2'?'收获本亩':'收获本垄'):'收获 '+c.name")
    change("label='播种 '+seed189[h].name","label=(chosen(s,'seedbag')?'播一垄 ':'播种 ')+seed189[h].name")
    change("return [tend189(s,a),a]","return [multi192(s,a),a]")
    before("  if(id==='brush'){mins=", """  const useKit=chosen(s,s.hand),saw=id==='wood'&&useKit==='saw192'
  if(useKit&&['wood','rock','fish'].includes(id)&&s.hand!=='knife'){
   mins=kits192[useKit][3];ep=kits192[useKit][4]
  }
""")
    change("if(id==='wood')give(s.bag,'log',1)","if(id==='wood')give(s.bag,'log',saw?2:1)")
    change("id==='wood'?'木料 +1　'","id==='wood'?'木料 +'+(saw?2:1)+'　'")
    change("  case 'gear':check(Object.hasOwn(tools,k)&&!s.tool[k],'已有此物');pay(tools[k][1]);s.tool[k]=true;msg='买下'+tools[k][0];break","  case 'gear':throw Error('到东屯渡的田顺农具挑选')")
    before(" const crowd=['town'",read('scene'))
    before("  const duty=round189(s)","  shopTick(s,dt,clock)\n")
    before(" add(921,587.67,.56,'well')",""" for(const m of W.market192){
  for(let i=-1;i<=1;i++)for(let j=-1;j<=1;j++){
   const a=m.r*Math.PI/2
   add(m.x+i*.66*Math.cos(a)+j*.54*Math.sin(a),m.z-i*.66*Math.sin(a)+j*.54*Math.cos(a),.512,'store192',m.i)
  }
 }
""")
    before(' const load=new T.Group();bone',read('grip'))
    before("  if(s.palm)bag189.material","  grip192(s)\n")
    before("  const tip=tips[held],height", """  if(held==='axe'&&W.chosen(s,'axe')==='saw192'){
   const cycle=weight*Math.sin(5*Math.PI*u)
   aim(.09+cycle*.19,0,-.17);obj.position.z=.19*cycle
   return
  }
""")
    change("gear[held].position.y=-.054","gear[held].position.y=-.054;gear[held].position.z=0")
    change(" const len=baseLen+"," const len=baseLen*(id==='wood'&&s.hand==='axe'&&W.chosen(s,'axe')==='saw192'?1.45:id==='wood'&&s.hand==='axe'&&W.chosen(s,'axe')||id==='rock'&&W.chosen(s,'pick')?.81:1)+")
    change("if(Object.hasOwn(W.items,k))return '<i aria-hidden", "if(kits192[k]||packs192[k]||Object.hasOwn(W.items,k))return '<i aria-hidden")
    change("W.hand189(s)+s.belt+JSON.stringify(s.tool)+s.gift189","W.hand189(s)+s.belt+JSON.stringify(s.using192)+s.gift189+s.water189")
    change("s.water189+s.belt+s.gift189+JSON.stringify(s.tool)","s.water189+s.belt+s.gift189+JSON.stringify(s.using192)")
    change("+sprite(k)+'<small>'+(i+1)","+sprite(W.identity192(s,k))+'<small>'+(i+1)")
    change("$('swing').innerHTML=sprite(W.hand189(s))","$('swing').innerHTML=sprite(W.identity192(s,W.hand189(s)))")
    change("return sprite(k,'ci')","return sprite(W.identity192(state(),k),'ci')")
    change(" if(k==='hoe'&&!s.tool.hoe&&s.gift189)", """ const gear=W.chosen(s,k)
 if(gear)return W.goodsName(gear)+(k==='pail'?' '+s.water189+'/'+W.cap189(s):'')
 if(k==='hoe'&&s.gift189)""")
    change("(s.tool.pail?'水桶':'旧木桶')","'旧木桶'")
    change("return W.hands[s.hand][0]+' · '+a.label","return handLabel189(s.hand)+' · '+a.label")
    change("return W.hands[s.hand].join(' · ')+'　靠近目标'","return handLabel189(s.hand)+'　靠近目标'")
    change("if(!direct169())note(W.hands[k].join(' · '))","if(!direct169())note(handLabel189(k))")
    change("button('农事',':farm189')","button('工具',':kit192')+button('农事',':farm189')")
    change("sale=near('city')||near('town')||trade167.some(t=>near(t))","sale=false")
    change("soft('去集市',':walk-town')","soft('去种铺',':seed192')")
    before("function shop(addr){","const style192="+json.dumps((root/'style.css').read_text(),ensure_ascii=False)+"\n"+read('ui'))
    change('num(s.water189,6)','num(s.water189,12)')
    before("hot('农事',':farm189'),b('物候册'", "hot('商街',':district192 '+(W.marketTown(s)||'town')),")
    change("wood:s.hand==='knife'?", "wood:s.hand==='knife'&&!chosen(s,'knife')?")
    change("||id==='log'||id==='reap189')", "||id==='log'||id==='reap189'&&!(s.hand==='knife'&&W.chosen(s,'knife')))")
    change("cut=k==='brush'||", "cut=k==='brush'||k==='reap189'&&s.hand==='knife'&&W.chosen(s,'knife')||")
    span("function shop(addr){","function panel(id,keep=false){","function shop(addr){street192(addr|| (near('city')?'city':'town'))}")
    span(" case 'buy':case 'sell':{"," case 'inn':show(", " case 'buy':case 'sell':return street192(W.marketTown(s)||'town')")
    before("   if(action==='seek')","   if(dispatch192(action,k,n))return\n")
    before(" if(aim169()?.id==='fill189')"," if(W.counter192(s))return false\n")
    before(" if(direct169())return hint169(aim169())"," const booth=W.counter192(s)\n if(booth)return booth.title+' · '+(W.open192(s,booth)?booth.who:W.time(booth.open)+' 开市')\n")
    before(" if(direct169())return swing169()"," if(W.counter192(s))return openShop192()\n")
    change("if(q.plant)p.yaw=", "if(q.store192)p.yaw=q.store192.r*Math.PI/2+Math.PI;else if(q.plant)p.yaw=")
    change("note(q.plant?'找到'","note(q.store192?q.store192.title+' · 按 E 找掌柜':q.plant?'找到'")
    return (src[:i]+s+src[j:]).replace('V1.89.0','V1.92.0'),edits
if __name__=='__main__':
    source,dest=sys.argv[1:]
    html,edits=upgrade(Path(source).read_text())
    if dest=='--edits':print(json.dumps(edits,ensure_ascii=False))
    elif Path(source).resolve()!=Path(dest).resolve():Path(dest).write_text(html)
    else:raise ValueError('Choose a new file')
