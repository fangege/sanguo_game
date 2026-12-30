"""Upgrade a private V1.79.0 build. Do not commit the model bundle."""
from pathlib import Path
import hashlib,json,sys
root=Path(__file__).resolve().parent
def part(s):return (root/(s+'.js')).read_text().rstrip()
def patch(s):
    changes=[]
    def edit(a,b):
        nonlocal s
        if s.count(a)!=1:raise ValueError((a[:85],s.count(a)))
        changes.append([a,b])
        s=s.replace(a,b)
    def span(a,b,replacement):
        i=s.index(a);j=s.index(b,i)
        edit(s[i:j],replacement+'\n')
    assert hashlib.sha256(s[s.index('function Winter(){'):s.index(')({scene:lm')].encode()).hexdigest()=='cb37f038d4b82a64b572cb56fd65e0d0cfb376e8c8ac6d31fa9a76b3203bf225'
    def line(a,b):
        edit(s[s.index(a):].splitlines()[0],b)
    # Rules and persistent state
    line(' const items={',""" const items={rice:['大米',50,6],wood:['灶柴',10,8,6],veg:['冬菜',50,3,2,7],rock:['石料',5,0,8],fish:['鲜鱼',10,0,16,2],egg:['鸡蛋',30,7,6,7],seed:['春菜种',100,8],grain:['早稻种',100,10],log:['木料',5,10,7],rot:['堆肥料',50],free:['拾来的柴',20],letter:['代笔米',50]}""")
    span(' // Regional centres only.', ' function saleQty',part('forage'))
    edit('  return foodState(s)','''  s.rack??=[];s.locker??=[];s.compost??=0
  if(s.end&&s.day===15){s.end=false;s.winterCash184=s.cash;s.t=360;cook(s)}
  if(!s.seasons184){delete s.sky;delete s.tint;s.seasons184=true}
  return foodState(s)''')
    edit('slots=b=>b.reduce((a,x)=>a+Math.ceil(x.n/items[x.k][1]),0)','slots=slotCount')
    edit('const rows=index===null?[...b]:[b[index]]','const rows=index===null?[...b].sort((a,b)=>(a.exp||Infinity)-(b.exp||Infinity)):[b[index]]')
    edit('items[r[2]]=[r[0],8]','items[r[2]]=[r[0],10]')
    edit(' const dishKey=',part('craft')+'\n const dishKey=')
    edit("const amount=nodes[id][3]","const amount=nodes[id][3]")
    span(' function yieldLabel',' function point(id,j,s)',''' function yieldLabel(s,id,j=0){
  const n=forage(id)?amount(s,id,j):nodes[id][3]
  return name184(s,id)+' × '+n+' · '+(n*price(s,id))+' 文'
 }''')
    edit('  for(const [id,tool] of Object.entries({wood:s.hand===\'knife\'?\'knife\':\'axe\',rock:\'pick\',log:null,wild:null,fruit:null,fish:\'rod\'})){',"""  for(const {k,j,p} of local184(s)){
   const tool=k==='bamboo'&&s.hand==='knife'?'knife':flora[k].tool||null
   add(k,j,p,tool,name184(s,k),1.38)
  }
  for(const [id,tool] of Object.entries({wood:s.hand==='knife'?'knife':'axe',rock:'pick',log:null,fish:'rod'})){""")
    edit('  const kind=({trunk:',"""  if(forage(id)){
   const def=flora[id],amt=amount(s,id,j)
   work(s,def.minutes,def.power)
   give(s.bag,id,amt,items[id][4]?s.day+items[id][4]-1:0)
   const until=s.day+def.lo+Math.floor(roll(s,id,j,92)*(def.hi-def.lo+1))
   s.used[id+j]=until
   ;(s.took[id]??=[]).push(until)
   return [name184(s,id)+' +'+amt+' · 可卖 '+amt*price(s,id)+' 文',a]
  }
  const kind=({trunk:""")
    line('  if(forage(id))return [items[id]', '')
    edit(" function left(s,k){return nodes[k][0]"," function left(s,k){if(forage(k))return scatter(s)[k].filter((p,j)=>p&&!spent(s,k,j)).length;return nodes[k][0]")
    line(' function price(s,k)',""" function price(s,k){const v=k==='wild'&&season(s.day)===1?2:items[k][3]||0;return Math.floor(v*(s.hard&&tradeGoods.includes(k)&&k!=='fish'&&k!=='log'?.8:1))}""")
    edit('  if(s.day>14){s.end=true;return}',"""  // If spoilage splits a full stack, keep the overflow in the compost bin.
  for(const [b,cap] of [[s.store,s.size],[s.bag,s.cap],[s.locker,24]]){
   if(slots(b)>cap&&count(b,'rot')){const n=count(b,'rot');take(b,'rot',n);s.compost+=n}
  }
  for(const k of Object.keys(s.took))s.took[k]=s.took[k].filter(d=>d>s.day)
  s.days=s.days.slice(-112);s.log=s.log.slice(0,160)
  delete s.tint;delete s.sky
  if(s.day===15){s.winterCash184=s.cash;s.log.unshift('春回竹溪 · 娘将冬末家书放在了账本里。')}""")
    edit("  case 'coins':{","""  case 'craft184':here('home');msg=process184(s,k);break
  case 'collect184':{
   here('home')
   const j=Number(k),job=s.rack[j]
   check(Number.isInteger(j)&&job&&job.ready<=s.day,'还没做好')
   give(s.bag,job.k,crafts[job.k].qty);s.rack.splice(j,1)
   msg='收好'+items[job.k][0];break
  }
  case 'compost184':here('home');check(s.compost>0,'暂无堆肥');{
   const n=Math.min(s.compost,50);give(s.bag,'rot',n);s.compost-=n;msg='堆肥料 +'+n;break
  }
  case 'coins':{""")
    edit("   take(s.bag,'fruit',1,undefined,batch)\n   {const gain=Math.min(5,100-s.power);s.power+=gain;msg='野果 · 精力 +'+gain}", """   k=k||'fruit';check(Object.hasOwn(snacks,k),'请先加工');take(s.bag,k,1)
   {const gain=Math.min(snacks[k],100-s.power);s.power+=gain;msg=items[k][0]+' · 精力 +'+gain}""")
    edit("check(slots(s.store)<=s.size,", "check(slots(s.store)<=Math.max(s.size,slots(state.store)),")
    edit("if(msg)s.log.unshift((s.end?'立春':'冬'+(14+s.day))", "if(msg)s.log.unshift(date184(s.day,true)")
    edit("s.log.unshift('冬'+(14+s.day)","s.log.unshift(date184(s.day,true)")
    edit(' return {phase,ease,bindGround',' return {flora,areas,season,date184,skyDay,rainAfter,name184,current,amount,scatter,local184,snacks,crafts,groupName,stock,tradeGoods,stacks184,phase,ease,bindGround')
    edit('fruit:[plots.fruit.length,15,4,3],wild:[plots.wild.length,10,2,2]', 'fruit:[plots.fruit.length,2,0,3],wild:[plots.wild.length,5,1,2]')
    edit("op==='coins'||n<1000","op==='coins'||n<1000||n<=100000&&['put','take','stash','retrieve','sell'].includes(op)")
    edit('b.sort((a,b)=>(a.exp||999)-(b.exp||999))','b.sort((a,b)=>(a.exp||Infinity)-(b.exp||Infinity))')
    edit("if(W.forage(k)&&!W.nearby(s,k).length)", "if(W.forage(k)&&!W.current(s,k))return '打开背包里的物候册，查找当季山货'\n  if(W.forage(k)&&!W.nearby(s,k).length)")
    edit("东屯渡集往西行两小时", "往西走两小时到东屯渡集")
    edit("　明日石料 ", "　石料 ")
    edit("文、野果 '+W.price(s,'fruit')+' 文","文")
    edit("路边找落果和野菜，按 E 拾取，去东屯渡集卖钱。","按 B 翻物候册，找当季山货。走近按 E，带到东屯渡集卖钱。")

    edit("const score=d-dot*.42+(match?0:3)", "const score=d-dot*.42+(match?0:forage(id)?.59:3)")
    # Shorten the sightline when a tree stands between player and camera.
    edit(" let time=0,active\n function pose", " let time=0,active,clearance184=1\n function pose")
    edit("  smoke.count=chips.count=0",'''  if(!inside&&!z.feast&&!showing&&!me().ride&&!z.portrait){
   const c=z.camera,focus=grid(...p,.56),dx=(c.position.x-focus.x)/T.scaleX,dz=(c.position.z-focus.z)/T.scaleZ
   const length=Math.hypot(dx,dz)
   let stop=1
   if(length>.45&&length<10)for(let i=.32;i<length+.12;i+=.12){
    const h=solid177.hit(p[0]+dx*i/length,p[1]+dz*i/length,.115)
    if(h?.kind==='tree'||h?.kind==='wood'){
     stop=Math.max(.09,(i-.18)/length)
     break
    }
   }
   clearance184=Math.min(stop,clearance184+Math.min(.12,dt*1.8))
   if(clearance184<1){
    c.position.lerp(focus,1-clearance184)
    c.position.y+=.14*(1-clearance184)
    focus.y-=.02*(1-clearance184)
    c.lookAt(focus)
   }
  }else clearance184=1
  smoke.count=chips.count=0''')
    # Presentation
    line('  const [x,d]=s.pos,yr=s.tint', '  const [x,d]=s.pos,yr=s.tint??W.season(s.day),climate=s.sky??W.skyDay(s.day)')
    edit("date=()=>s.end?'立春':'冬月'+(s.day+14)+'日'",'date=()=>W.date184(s.day)')
    edit('x.day<=15','x.day<=1000000&&(!x.winterCash184||Number.isSafeInteger(x.winterCash184))')
    edit("[x.bag,x.store].every", """(!x.rack||Array.isArray(x.rack)&&x.rack.length<=6&&x.rack.every(t=>t&&Object.hasOwn(W.crafts,t.k)&&Number.isSafeInteger(t.ready)))&&[x.bag,x.store,x.locker||[]].every""")
    edit("Object.hasOwn(W.items,y.k)&&y.n>0&&Number.isInteger(y.n)","Object.hasOwn(W.items,y.k)&&y.n>0&&y.n<=100000&&Number.isInteger(y.n)&&(!y.exp||Number.isSafeInteger(y.exp))")
    edit("x.end?'查看家书':'继续 · 冬月'+(14+x.day)+'日'","'继续 · '+W.date184(x.day,true)")
    edit("['待春来','守好米缸与柴垛，冬廿八夜读家书']","['四季山货','翻开物候册，看看当季物产']")
    edit('第一年冬十五至廿八','冬月十五归家 · 每季 28 天')
    edit("s.days.slice().reverse().map(d=>line('冬'+(d.day+14)+'日　'", "s.days.slice(-28).reverse().map(d=>line(W.date184(d.day,true)+'　'")
    edit("冬廿八夜结算。","四季均可继续完成。")
    edit("row(b('访古记',':stories'))+tip", "row(b('物候册',':almanac'),b('访古记',':stories'),s.day>=15?b('冬末家书',':letter184'):'')+tip")
    edit(" case 'end':show('春回竹溪'", " case 'letter184':show('冬末家书',say('「开春了。山上出了新笋，回家记得留两根煮饭。」')+tip('冬月廿八夜 · '+(s.winterCash184??s.days.find(d=>d.day===14)?.cash??'—')+' 文随身')+row(b('翻看账本',':ledger'),b('回家书',':book')));break\n case 'end':show('春回竹溪'")
    edit('冬月\'+(14+s.day)+\'日　','\'+W.date184(s.day)+\'　')
    edit("' · 冬月'+(exp+14)+'日到期'", "' · 最早'+W.date184(exp)+'到期'")
    edit("' · 冬月'+(14+exp)+'日到期'", "' · 最早'+W.date184(exp)+'到期'")
    span('function chestStacks(', 'function makeChest(', 'function chestStacks(rows,items,jar=false){return W.stacks184(rows,items,jar)}')
    edit("if(fromBag&&(k==='fruit'||W.dishes[k]))","if(fromBag&&(W.snacks[k]||W.dishes[k]))")
    edit("k==='fruit'?5:W.dishes[k][1]","W.snacks[k]||W.dishes[k][1]")
    edit("k==='fruit'?'snack':'eat '+k","W.snacks[k]?'snack '+k:'eat '+k")
    edit("actions+=button('吃 +'+gain,W.snacks[k]?'snack '+k:'eat '+k,'main')", "actions+=gain?button('吃 +'+gain,W.snacks[k]?'snack '+k:'eat '+k,'main'):''")
    edit("return run('snack',slots[pick].index)", "return run('snack '+key)")
    edit("if(W.forage(a.id))return 'E　'+W.yieldLabel(s,a.id)", "if(W.forage(a.id)&&a.match)return (a.tool?W.hands[a.tool][0]:'E')+'　'+W.yieldLabel(s,a.id,a.j)+' · '+W.flora[a.id].minutes+'分'")
    edit("dig=k==='field',cut=k==='brush'", "dig=k==='field'||a.tool==='hoe',cut=k==='brush'||W.forage(k)&&!!a.tool&&!dig")
    edit("const pickup=work&&(W.forage(id)||id==='log')","const pickup=work&&(W.forage(id)&&!ani.a.tool||id==='log')")
    edit("const baseLen=!a?320:","const baseLen=!a?320:W.forage(id)&&a.tool?690:")
    span("   if(W.forage(id)){\n    const berry=", "   if(id==='wood'){\n    const stump", """   if(W.forage(id)){
    if(j<2)for(let n=0;n<(id==='fruit'?54:16);n++)rand()
    continue
   }""")
    span('   if(W.forage(id)){\n    g.visible=',"   if(id==='rock'){\n    const crack", '')
    edit('function makeYard(T,z,W){',part('models')+'\nfunction makeYard(T,z,W){')
    edit(' const props=[]', ' const props=[]\n const scatter184=sceneGoods184(T,z,W,v)')
    edit('  props.forEach(({g,id,j,branch,timber})=>{','  scatter184(s,a,u)\n  props.forEach(({g,id,j,branch,timber})=>{')
    span('for(let [id,plots] of Object.entries(W.plots))','app.append(farmStyle)',"""for(let i=0;i<24;i++){
 const mark=document.createElement('span')
 mark.className='glint171';mark.hidden=true
 $('zx').insertBefore(mark,$('status'));gleams.push(mark)
}""")
    span(' for(const el of gleams){','  if(d>10||',""" const visible184=W.local184(s)
 for(const [i,el] of gleams.entries()){
  if(!visible184[i]){el.hidden=true;continue}
  const {k,j,p}=visible184[i],d=W.dist(s.pos,p)""")
    edit("function sprite(k,cls=''){", """function sprite(k,cls=''){
 if(Object.hasOwn(W.items,k))return '<i aria-hidden="true" class="sprite '+cls+'" style="background-image:url('+goods184.icon(k)+')!important;background-size:contain!important;background-position:center!important;background-repeat:no-repeat!important"></i>'""")
    edit("for(let [k,r] of Object.entries(W.dishes))",part('ui')+"\nfor(let [k,r] of Object.entries(W.dishes))")
    edit(" if(custom(id))return"," if(custom184(id)||custom(id))return")
    edit("if(action==='seek')return seekPlant(k)","if(action==='seek')return seekPlant(k)\n   if(dispatch184(action,k,n))return")
    edit("if(op==='job'){panel('manor');return}","if(op==='job'){panel('manor');return}\n  if(['craft184','collect184','compost184'].includes(op))return panel('crafts',true)")
    edit("button('行路',':map')+quick","button('物候册',':almanac')+button('行路',':map')+quick")
    edit("soft('灶房食单',':kitchen')","soft('灶房食单',':kitchen'),hot('加工'+(s.rack.some(t=>t.ready<=s.day)?' · 可收':''),':crafts')")
    edit("b('回饭桌',':home'),soft('家仓',':bag')","b('回饭桌',':home'),soft('家仓',':bag'),b('山货加工',':crafts')")
    edit("line(a[0]+' · '+price+' 文'","line(sprite(k)+a[0]+' · '+price+' 文'")
    line(" tip('野果 '+W.price(s,'fruit')", """ tip('收当季与往季山货、加工品 · 单价见物候册')+""")
    span('function marketTrail(){','\n}',"""function marketTrail(){
 return row(hot('四季物候册',':almanac'),b('去东屯渡集',':walk-town'))+tip('当季山货 · 靠近按 E，带工具的物品需先换装备')""")
    edit("return note('就在脚边 · 按 E 采集')","return note(hint169(aim169()))")
    edit("if(route.length>.8){","route.plant=p\n  if(route.length>.8){")
    edit('四时仅供赏景，农事与物价仍按冬月计算。','预览仅改变画面，采集按照实际季节和每日天气结算。翌日自动恢复。')
    edit('恢复冬月与每日天气','恢复当季与每日天气')
    return s.replace('V1.79.0','V1.84.0'),[[a,b] for a,b in changes if a!=b]
if __name__=='__main__':
    src,dst=sys.argv[1:]
    result,changes=patch(Path(src).read_bytes().decode())
    if dst=='--edits':print(json.dumps(changes,ensure_ascii=False))
    else:
        if Path(src).resolve()==Path(dst).resolve():raise ValueError('Provide a different output path')
        Path(dst).write_bytes(result.encode())
