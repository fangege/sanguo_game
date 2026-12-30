const paper192=document.createElement('style')
paper192.textContent=style192
document.head.append(paper192)
let desk192=null,mode192='get',pick192='',qty192=1,tab192=-1,notice192='',which192='axe'
const towns192=[...new Set(W.market192.map(m=>m.town))]
const tint192=m=>'#'+m.paint.toString(16).padStart(6,'0')
const time192=m=>W.time(m.open)+' – '+W.time(m.close)
const wrap192=(inner)=>'<div class="book184 baz192">'+inner+'</div>'
const row192=(inner)=>'<div class="row192">'+inner+'</div>'
const good192=k=>W.goodsName(k)
const text192=(k)=>kits192[k]?.[5]||chestTips[k]||''
function avatar192(m){
 const i=m.i,h=tint192(m),woman=[1,4,6,8,10,11,15].includes(i),old=[0,5,9,13,16].includes(i),hair=old?'#594e41':'#292324',skin=['#e7a469','#f7c08d','#d89664'][i%3]
 return '<svg viewBox="0 0 160 148" aria-hidden="true"><circle cx="80" cy="73" r="68" fill="#ffda91"/><circle cx="80" cy="73" r="61" fill="none" stroke="#ad633f" stroke-width="2"/>'+
 '<path d="M17 139Q18 110 64 102H96Q142 110 143 139Z" fill="'+h+'" stroke="#422316" stroke-width="4"/><path d="M51 108L84 141M105 107L72 141" stroke="#ffe2a6" stroke-width="9"/>'+
 '<circle cx="80" cy="70" r="45" fill="'+hair+'"/><rect x="41" y="46" width="78" height="66" rx="'+(22+i%4*3)+'" fill="'+skin+'"/>'+
 (woman?'<circle cx="88" cy="28" r="20" fill="'+hair+'"/><path d="M38 81Q24 20 85 25Q130 24 122 73Q102 65 93 47Q64 68 38 65" fill="'+hair+'"/><circle cx="113" cy="37" r="9" fill="#bc4226"/><path d="M109 35L141 24" stroke="#ffefae" stroke-width="4"/>':
 '<path d="M36 58Q30 '+(4+i%4*5)+' 80 13Q132 12 124 58Z" fill="'+h+'"/><rect x="31" y="45" width="98" height="15" rx="6" fill="'+hair+'"/><rect x="71" y="45" width="18" height="14" rx="4" fill="#deb055"/>')+
 '<path d="M51 70l15 -2M94 68l15 2" fill="none" stroke="'+hair+'" stroke-width="4" stroke-linecap="round"/><g fill="#30201d"><circle cx="61" cy="80" r="4"/><circle cx="99" cy="80" r="4"/></g><path d="M70 95q10 8 20 0" fill="none" stroke="#873d2e" stroke-width="3"/>'+
 (old?'<path d="M52 93Q80 114 108 93Q103 127 78 132Q54 122 52 93" fill="'+hair+'"/>':'')+'</svg>'
}
function street192(town){
 stop169();view=town
 const local=hamlet167[town],city=town==='city'
 const nav=towns192.map(t=>(t===town?hot:soft)(name(t),':district192 '+t)).join('')
 const group=W.market192.filter(m=>m.town===town)
 const fronts=group.map(m=>{
  const open=W.open192(s,m),goods=m.stock.filter(k=>!['rice','wood','veg','bowl'].includes(k))
  return '<button class="front192" style="--hue:'+tint192(m)+'" data-op=":to192 '+m.i+'"><span class="seal192">'+m.sign+'</span><b>'+m.title+'</b>'+tip(m.who+' · '+(open?'营业中':'打烊'))+tip(time192(m))+
   '<span class="wares192">'+goods.slice(0,3).map(k=>sprite(k)).join('')+'</span>'+tip(goods.slice(0,3).map(good192).join(' · '))+
   '<span class="visit192">'+(W.counter192(s)===m?'找掌柜':W.dist(s.pos,m.stop)<26?'带我去':'先去'+name(town))+' ›</span></button>'
 }).join('')
 let service=''
 if(near(town)){
  if(local)service+=b(local[4]+' · 90 分 / 21 文','countrywork '+town)
  if(city)service+=b('客栈',':inn')+b('货栈',':locker')
  else if(local)service+=soft('东屯渡集',':walk-town')
  else service+=b('去沈家','go manor')+b('东埠客店',':walk-inn')+(s.story.post&&!s.story.parcel?hot('送车夫的信','pledge parcel'):'')
  service+=b('白饭 +20 · 12 文','meal')
  if(s.t>=480&&s.t<1080)service+=soft('两日米 · 24 文','basket rice 2')+soft('两日米菜 · 36 文','basket veg 2')
 }
 show(name(town)+' · 商街',wrap192('<div class="bar192">'+nav+'</div><div class="street192">'+fronts+'</div>'+row192(service+soft('回老宅',':walk-home')+soft('随身工具',':kit192'))+
  tip('点铺面沿路前往，到了柜台按 E 交易。异地先到集镇，再选店铺。')))
}
function lead192(i){
 const m=W.market192[i]
 if(W.counter192(s)===m)return openShop192()
 if(W.dist(s.pos,m.stop)>26)return walk(m.town)
 const route=routes.plan(s,m.town,m.stop)
 if(!route||W.dist(route.at(1).p,m.stop)>.43)return note('路上有阻挡，从街口再试')
 route.plant=null;route.store192=m
 cancelWalk();trip=me().path=route;me().travel=0;goalKey='';close()
 note('前往'+m.title+' · 按 E 停步')
}
function stats192(k){
 const a=kits192[k]
 if(!a)return ''
 const [title,cost,slot,mins,ep,desc]=a
 const base={axe:[15,6],pick:[20,7],rod:[35,6],hoe:[0,2],pail:[0,1],knife:[0,0],seedbag:[0,0]}[slot]
 const now=kits192[W.chosen(s,slot)]?.slice(3,5)||base
 const copy={axe:'砍树',pick:'采石',rod:'钓鱼'}[slot]
 const delta=(now[0]-mins)*5
 return (desc?'<p>'+desc+'</p>':'')+(copy?'<p>'+copy+'　'+now[0]+' → '+mins+' 分<br>精力　'+now[1]+' → '+ep+'</p>'+
   '<p class="save192">'+(delta>0?'每 5 次省 '+delta+' 分钟':delta<0?'每次多用 '+(-delta/5)+' 分钟':'与手中工具耗时相同')+'</p>':'<p class="save192">每次耗力 '+ep+' · 不额外扣时</p>')
}
function spin192(k){
 const canvas=$('turn192')
 if(!canvas)return
 let r=-.48,px,frame
 const paint=()=>goods184.render(k,r,268,canvas)
 canvas.onpointerdown=e=>{px=e.clientX;canvas.setPointerCapture(e.pointerId)}
 canvas.onpointermove=e=>{if(canvas.hasPointerCapture(e.pointerId)){r+=(e.clientX-px)*.024;px=e.clientX;cancelAnimationFrame(frame);frame=requestAnimationFrame(paint)}}
 paint()
}
const preview192=k=>'<canvas title="拖动旋转" aria-label="'+good192(k)+' 立体预览" id="turn192"></canvas><h3>'+good192(k)+'</h3>'
function kitPanel192(){
 stop169();view='kit192'
 const all=[...s.belt,'seedbag'],tab=slot=>slot==='seedbag'?'播种':W.hands[slot][0]
 const nav=all.map(slot=>(slot===which192?hot:soft)(tab(slot),':slot192 '+slot)).join('')
 const keys=s.kits192.filter(k=>kits192[k][2]===which192)
 const list=Object.keys(kits192).filter(k=>kits192[k][2]===which192)
 const gear=W.chosen(s,which192)
 if(!list.includes(pick192))pick192=gear||list[0]
 const grid=list.map(k=>b(sprite(k)+'<strong>'+good192(k)+'</strong><span>'+(k===gear?'已装配':keys.includes(k)?'已拥有':kits192[k][1]+' 文')+'</span>',':pick192 '+k,'tile192 '+(pick192===k?'sel192':''))).join('')
 const seller=W.market192.find(m=>m.stock.includes(pick192))
 const go=keys.includes(pick192)?hot(pick192===gear?'卸下升级':'换上',':fit192 '+(pick192===gear?'base':pick192)):hot('去'+seller.title,':to192 '+seller.i)
 show('随身工具',wrap192('<div class="bar192">'+nav+'</div><div class="stage192">当前 · '+(gear?good192(gear):which192==='seedbag'?'手播':handLabel189(which192))+'</div>'+
  '<div style="display:grid;grid-template-columns:58% 1fr;gap:12px"><div><div class="shelf192">'+grid+'</div><p>买下永久使用，同类工具共用一个腰带位置。播种器在拿种子时生效。</p>'+row192(soft('背包',':bag')+soft('商街',':district192 '+(W.marketTown(s)||'town')))+'</div>'+
  '<div class="choice192">'+preview192(pick192)+stats192(pick192)+tip(name(seller.town)+' · '+seller.title)+row192(go)+'</div></div>'))
 spin192(pick192)
}
function openShop192(){
 const m=W.counter192(s)
 if(!m)return
 desk192=m;mode192='get';qty192=1;pick192='';notice192=''
 tab192=m.kind==='seed'?W.season(s.day):-1
 display192()
}
function display192(){
 const m=desk192
 if(!m||m!==W.counter192(s)){close();return}
 stop169();view='shop192'
 const sell=mode192==='sell',open=W.open192(s,m)
 const price=k=>sell?W.bids192(s,m,k):W.supply192(m,k)
 const entries=sell?W.tradeGoods.filter(k=>num(k)):m.stock.filter(k=>tab192<0||!seed189[k]||W.canSow({...s,day:[15,43,71,99][tab192]},seed189[k]))
 if(!entries.includes(pick192)){pick192=entries[0]||'';qty192=1}
 const k=pick192,keeper='<div class="keeper192" style="--hue:'+tint192(m)+'">'+avatar192(m)+'<b>'+m.who+'</b>'+tip(time192(m))+
  '<p>'+(open?m.say:'今日打烊，开市后再来。')+'</p><p>高价收购<br>'+m.want.map(good192).join('、')+'</p></div>'
 const stock=key=>sell?W.saleQty(s,key):kits192[key]?+!W.hasKit(s,key):packs192[key]?+(!s.tailor&&s.cap===({16:10,24:16,32:24})[packs192[key][0]]):W.stock192(s,m,key)
 const grid=entries.map(key=>{
  const count=stock(key),have=kits192[key]&&W.hasKit(s,key)
  return b(sprite(key)+'<strong>'+good192(key)+'</strong><span>'+(have?'已拥有':price(key)+' 文')+'</span>'+(!have?'<em>'+(sell?'×':'余')+count+'</em>':''),':pick192 '+key,'tile192 '+(k===key?'sel192':''))
 }).join('')
 let tabs=(sell?soft:hot)('购买',':mode192 get')+(sell?hot:soft)('出售',':mode192 sell')
 if(!sell&&m.kind==='seed')tabs+=seasons184.map((t,i)=>(tab192===i?hot:soft)(t,':season192 '+i)).join('')
 const max=k?stock(k):0,fee=k?price(k):0
 qty192=Math.min(Math.max(1,qty192),max)||1
 const prev=$('shelf192')?.scrollTop||0
 let detail='<p>背包里没有可售的货物。</p>'
 if(k){
  const one=kits192[k]||packs192[k],amount=fee*qty192
  const hint=kits192[k]?stats192(k):packs192[k]?'<p>现有 '+s.cap+' 格 · '+(k==='pack16'?'当场取包':'付款后 6 小时取包')+'</p>':
   '<p>'+(sell&&m.want.includes(k)?'本店加价收购。':seed189[k]?months189(seed189[k])+'播种，'+seed189[k].days+' 天成熟。':W.dishes[k]?'食用恢复 '+W.dishes[k][1]+' 精力。':text192(k))+'</p>'+tip('包中 '+num(k)+' · 每格 '+W.items[k][1]+(W.items[k][4]?' · 保鲜 '+W.items[k][4]+' 天':''))
  const reason=!open?'打烊中':!max?(kits192[k]?'已拥有':packs192[k]?'按顺序扩包':sell?'家用预留':'今日售罄'):!sell&&s.cash<amount?'还差 '+(amount-s.cash)+' 文':''
  detail=preview192(k)+hint+(one?'':row192(soft('−',':qty192 -1')+'<strong>'+qty192+'</strong>'+soft('＋',':qty192 1')+soft('最大',':qty192 max')))+
   '<button class="pay192" data-op=":deal192" '+(reason?'disabled':'')+'>'+(reason||(sell?'卖出 · +':'买下 · ')+amount+' 文')+'</button>'
 }
 const value=W.tradeGoods.reduce((a,id)=>a+W.saleQty(s,id)*W.bids192(s,m,id),0)
 const buttons=sell?soft('家用预留 '+(s.lock?'开':'关'),':lock192')+(value&&open?hot('全卖 +'+value+' 文',':all192'):''):m.kind==='cloth'&&s.tailor?hot('取布包',':claim192'):''
 const msg=notice192||(open?(sell?'先卖临期货物，家用预留保护米、柴、冬菜。':'每日补货 · 点选商品，拖动右侧模型旋转。'):'打烊中 · '+W.time(m.open)+' 开市')
 show(m.title,wrap192('<div class="three192">'+keeper+'<div>'+row192(tabs)+'<div class="stage192">'+msg+'</div><div class="shelf192" id="shelf192">'+grid+'</div></div><div class="choice192">'+detail+'</div></div>'+
  '<div class="row192 foot192">'+soft('逛商街',':district192 '+m.town)+soft('工具',':kit192')+buttons+'<b class="end192">布包 '+W.slots(s.bag)+' / '+s.cap+'　'+money()+'</b></div>'),name(m.town)+'　'+W.time(s.t))
 $('shelf192').scrollTop=prev
 spin192(k)
}
function dispatch192(a,k,n){
 if(a==='district192'){street192(k);return true}
 if(a==='to192'||a==='seed192'){lead192(a==='to192'?+k:1);return true}
 if(a==='kit192'||a==='slot192'){
  if(k)which192=k
  pick192='';kitPanel192();return true
 }
 if(a==='fit192'){
  ;[s]=W.act(s,'fit192',which192,1,false,k==='base'?'':k)
  close();refresh();note(k==='base'?'换回原工具':'换上'+good192(k));return true
 }
 if(a==='pick192'&&view==='kit192'){pick192=k;kitPanel192();return true}
 if(view!=='shop192'||!desk192)return false
 notice192=''
 if(a==='pick192'){pick192=k;qty192=1}
 else if(a==='mode192'){mode192=k;pick192='';qty192=1}
 else if(a==='season192'){tab192=+k;pick192='';qty192=1}
 else if(a==='qty192'){
  const m=desk192,fee=W.supply192(m,pick192),sell=mode192==='sell'
  qty192=k==='max'?(sell?W.saleQty(s,pick192):Math.max(1,Math.min(W.stock192(s,m,pick192),Math.floor(s.cash/fee),W.items[pick192][1]*(s.cap-W.slots(s.bag))+((W.items[pick192][1]-num(pick192)%W.items[pick192][1])%W.items[pick192][1])))):qty192+(+k)
 }else if(['deal192','all192','lock192','claim192'].includes(a)){
  const op=({all192:'clear192',lock192:'lock',claim192:'claim'})[a]||(mode192==='sell'?'bid192':'shop192')
  try{
   const [next,msg]=W.act(s,op,pick192,a==='deal192'?qty192:1,false,desk192.i)
   save('.before');s=next;notice192=msg||'已更新';qty192=1;refresh()
  }catch(e){notice192=e.message}
 }else return false
 display192();return true
}
