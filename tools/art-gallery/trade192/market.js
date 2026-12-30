 // Keep the six belt positions stable. Each tool type can have several heads.
 const kitSlot=k=>kits192[k]?.[2]
 const kit=s=>s.using192||{}
 const chosen=(s,slot)=>kit(s)[slot]||''
 const identity192=(s,k)=>k===s.palm&&seed189[k]&&chosen(s,'seedbag')?'drill192':chosen(s,k)||k
 const hasKit=(s,k)=>s.kits192?.includes(k)
 function init192(s){
  if(s.stockDay192!==s.day||!s.bought192){s.stockDay192=s.day;s.bought192={}}
  if(!s.kits192){
   s.kits192=[];s.using192={}
   for(const [slot,key] of [['hoe','hoe1'],['pail','can1']])if(s.tool[slot]){
    s.kits192.push(key);s.using192[slot]=key
   }
  }
 }
 function valid192(s){
  if(!s)return false
  if(s.bought192!==undefined&&(!s.bought192||typeof s.bought192!=='object'||Array.isArray(s.bought192)||
   !Object.entries(s.bought192).every(([key,v])=>/^\d{1,2}_[A-Za-z0-9]+$/.test(key)&&Number.isInteger(v)&&v>=0&&v<=36)))return false
  if(s.kits192===undefined)return s.using192===undefined
  return Array.isArray(s.kits192)&&s.kits192.every(k=>typeof k==='string'&&Object.hasOwn(kits192,k))&&
   new Set(s.kits192).size===s.kits192.length&&!!s.using192&&typeof s.using192==='object'&&!Array.isArray(s.using192)&&
   Object.entries(s.using192).every(([slot,k])=>kitSlot(k)===slot&&hasKit(s,k))
 }
 function equip192(s,slot,key){
  check(order.includes(slot)||slot==='seedbag','没有这个工具位')
  if(key){
   check(hasKit(s,key)&&kitSlot(key)===slot,'尚未购入')
   s.using192[slot]=key
  }else delete s.using192[slot]
  if(slot==='pail')s.water189=Math.min(cap189(s),s.water189)
  if(slot!=='seedbag'&&owned(s,slot)){delete s.palm;s.hand=slot}
 }
 for(const [k,[name,cost,gain,life]] of Object.entries(bites192)){
  items[k]=[name,10,0,0,life];dishes[k]=[name,gain,k]
 }
 const goodsName=k=>kits192[k]?.[0]||(packs192[k]?'布包 · '+packs192[k][0]+' 格':items[k]?.[0])
 const open192=(s,m)=>s.t>=m.open&&s.t<m.close
 const bids192=(s,m,k)=>Math.floor(price(s,k)*(m.want.includes(k)?1.2:1))
 const supply192=(m,k)=>kits192[k]?.[1]||packs192[k]?.[1]||bites192[k]?.[1]||items[k][2]||
  ({egg:7,bowl:12,greens:19,eggs:23,soup:31,humus:6,ash:8})[k]||Math.ceil(items[k][3]*1.4)
 const market192=stores192.map(m=>{
  const [x,z,r]=lots192[m.i],dx=Math.sin(r*Math.PI/2),dz=Math.cos(r*Math.PI/2)
  const p=t=>[x+dx*t,z+dz*t]
  return {...m,x,z,r,desk:p(.86),stop:p(1.63),stock:m.stock.flatMap(k=>k==='*'?seedList:k),
   open:['inn','diner','noodle','fish'].includes(m.kind)?360:480,close:['inn','diner','noodle'].includes(m.kind)?1260:1080}
 })
 const stock192=(s,m,k)=>Math.max(0,(seed189[k]?36:bites192[k]?10:24)-(s.stockDay192===s.day?(s.bought192?.[m.i+'_'+k]||0):0))
 function counter192(s){
  let shop,range=1.28
  for(const m of market192){
   const d=dist(s.pos,m.desk)
   if(d<range){shop=m;range=d}
  }
  return shop
 }
 function marketTown(s){
  const desk=counter192(s)
  if(desk)return desk.town
  return ['town','city',...trade167].find(k=>near(s,k))
 }
 function trade192(s,op,k,n,idx,pay){
  const m=counter192(s)
  check(m&&m.i===idx,'先到柜台前')
  check(open192(s,m),'已打烊 · '+time(m.open)+' 开市')
  if(op==='bid192'){
   const fee=bids192(s,m,k)
   check(tradeGoods.includes(k)&&fee>0&&n<=saleQty(s,k),'可售数量不足，注意家用预留')
   take(s.bag,k,n);s.cash+=fee*n;s.sold=true
   if(k==='rock')s.stone=true
   return '交给'+m.who+' · '+goodsName(k)+' × '+n
  }
  if(op==='clear192'){
   let value=0
   for(const id of tradeGoods){
    const qty=saleQty(s,id)
    if(!qty)continue
    value+=qty*bids192(s,m,id);take(s.bag,id,qty)
    if(id==='rock')s.stone=true
   }
   check(value,'没有可卖的物品');s.cash+=value;s.sold=true
   return '卖出可售物品'
  }
  check(m.stock.includes(k),'本店没有这件货')
  const fee=supply192(m,k)
  check(fee>0&&Number.isSafeInteger(fee*n),'价格有误')
  if(kits192[k]){
   check(n===1&&!hasKit(s,k),'已有这件工具')
   pay(fee);s.kits192.push(k)
   const slot=kitSlot(k)
   if(slot==='pail'||slot==='hoe')s.tool[slot]=true
   equip192(s,slot,k)
   return goodsName(k)+' · 已装配'
  }
  if(packs192[k]){
   check(n===1&&!s.tailor&&s.cap===({16:10,24:16,32:24})[packs192[k][0]],'请按顺序扩包')
   pay(fee)
   if(s.cap===10)s.cap=16
   else s.tailor=(s.day-1)*1440+s.t+360
   return s.tailor?'已下单 · 六小时后来取包':'布包扩至 16 格'
  }
  check(n<=stock192(s,m,k),'今日余货不足')
  const key=m.i+'_'+k
  s.bought192[key]=(s.bought192[key]||0)+n
  pay(fee*n)
  const life=items[k][4]
  give(s.bag,k,n,life?s.day+life-1:0)
  if(k==='rice'||k==='veg')s.bought=true
  return goodsName(k)+' × '+n+' 已放入背包'
 }
 function rows192(s,a){
  const block=a.j-a.j%12,line=a.j-a.j%4
  let starts=[line]
  if(a.id==='field'&&chosen(s,'hoe')==='hoe2'||a.id==='reap189'&&chosen(s,'knife')==='sc2'&&hand189(s)==='knife')starts=[block,block+4,block+8]
  if(a.id==='water'&&chosen(s,'pail')==='can2'&&s.water189>1){
   const other=[line+4,line-4].find(i=>i>=block&&i<block+12&&s.farm.slice(i,i+4).some(b=>b.soil&&!b.wild&&!b.dead&&!ready189(b)&&!wet189(s,b)))
   if(other!=null)starts.push(other)
  }
  return starts
 }
 function multi192(s,a){
  const harvest=a.id==='reap189'&&hand189(s)==='knife'&&chosen(s,'knife')
  const sow=a.id==='sow189'&&chosen(s,'seedbag')
  if(!harvest&&!sow)return tend189(s,a)
  const indices=rows192(s,a).flatMap(i=>[i,i+1,i+2,i+3])
  let hits=0,produced=0
  for(const j of [a.j,...indices.filter(i=>i!==a.j)]){
   const b=s.farm[j]
   if(sow){
    if(!count(s.bag,s.palm))break
    if(!b.soil||b.wild||b.crop)continue
   }else if(!ready189(b))continue
   const crop=b.crop,prior=crop?count(s.bag,crop):0
   tend189(s,{...a,j});hits++
   if(crop)produced+=count(s.bag,crop)-prior
  }
  return sow?'播下 '+hits+' 格':'收获 '+hits+' 格 · 共 '+produced+' 份'
 }
