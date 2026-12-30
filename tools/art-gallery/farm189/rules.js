 const cropList=Object.values(crops189),seedList=Object.keys(seed189)
 for(const c of cropList){
  items[c.seed]=[c.name+'种',100,c.cost]
  items[c.k]=[c.name,[8,12].includes(c.i)?10:c.form==='rice'?100:50,0,c.value,c.life]
  if([4,6,8].includes(c.i))snacks[c.k]=[0,0,0,0,6,0,4,0,12][c.i]
 }
 for(const [k,title] of Object.entries(fert189))items[k]=[title,50,k==='manure'?4:0]
 items.strawAsh=['灶灰',50]
 const canSow=(s,c)=>c.months.includes(String(season(s.day)))
 const ready189=b=>b.crop&&!b.dead&&b.age>=b.days
 const wet189=(s,b)=>skyDay(s.day)===2||b.wet>=s.day
 const hand189=s=>s.palm||s.hand
 function stage189(b){
  if(b.dead)return 5
  if(!b.age)return 0
  if(ready189(b))return 4
  return Math.min(3,1+Math.floor((b.age-1)*3/Math.max(1,b.days-1)))
 }
 function init189(s){
  if(!s.farm){
   s.farm=Array.from({length:36},(_,j)=>{
    const n=Math.floor(j/12),old=s.plants?.[n]??4,touched=old<4
    const soil=touched&&j%4>=old
    const wild=soil?'':touched?'weed':n===2&&j%12===6?'tree':n>0&&[1,8].includes(j%12)?'stone':(j%12===1||n>0&&j%3===0)?'weed':''
    return {wild,soil,wet:s.watered?.[n]||0}
   })
   s.water189=0;s.help189=[];s.visit189=-1
  }
  if(s.met&&!s.gift189){
   s.gift189=true
   const c=cropList[season(s.day)*5]
   if(slots([...s.bag,{k:c.seed,n:6}])<=s.cap)give(s.bag,c.seed,6)
   else if(slots([...s.store,{k:c.seed,n:6}])<=s.size)give(s.store,c.seed,6)
   else s.parcel189=c.seed
   s.log.unshift('娘留了旧锄头、旧木桶和六份'+c.name+'种。')
  }
  if(s.palm&&(!Object.hasOwn(seed189,s.palm)&&!Object.hasOwn(fert189,s.palm)||!count(s.bag,s.palm)))delete s.palm
 }
 function valid189(s){
  const num=(x,max)=>Number.isInteger(x)&&x>=0&&x<=max
  if(s.route189!=null&&(!Array.isArray(s.route189)||s.route189.length>36||!s.route189.every(i=>num(i,35))))return false
  if(!Number.isSafeInteger(s.ash189??0)||(s.ash189??0)<0)return false
  if(s.bonus189!=null&&(typeof s.bonus189!=='object'||Array.isArray(s.bonus189)||!Object.entries(s.bonus189).every(([k,v])=>Object.hasOwn(crops189,k)&&num(v,99))))return false
  if(!s.farm)return !s.gift189
  return Array.isArray(s.farm)&&s.farm.length===36&&s.farm.every(b=>b&&['','tree','stone','weed'].includes(b.wild)&&typeof b.soil==='boolean'&&num(b.wet,1000001)&&(b.dead===undefined||typeof b.dead==='boolean')&&(!b.fert||Object.hasOwn(fert189,b.fert))&&(!b.crop||b.soil&&!b.wild&&Object.hasOwn(crops189,b.crop)&&num(b.age,12)&&num(b.days,12)&&b.days>0))&&num(s.water189,6)&&Array.isArray(s.help189)&&s.help189.length<=3&&s.help189.length===new Set(s.help189).size&&s.help189.every(i=>num(i,35))&&(!s.parcel189||Object.hasOwn(seed189,s.parcel189))
 }
 // Mother makes one morning round. Plan once, then skip any player-watered beds.
 function mother189(s,time=s.t){
  if(!s.met||skyDay(s.day)===2||time<365||s.visit189===s.day)return
  if(!s.route189){
   s.route189=s.farm.map((b,i)=>i).filter(i=>{
    const b=s.farm[i]
    return b.crop&&!b.dead&&!ready189(b)&&!wet189(s,b)
   }).sort((i,j)=>{
    const a=s.farm[i],b=s.farm[j]
    return (a.days-a.age)-(b.days-b.age)||i-j
   })
  }
  const plan=s.route189
  while(s.help189.length<3&&plan.length&&time>=381+5*s.help189.length){
   const j=plan.shift(),b=s.farm[j]
   if(!b?.crop||b.dead||ready189(b)||wet189(s,b))continue
   b.wet=s.day;s.help189.push(j)
  }
  if(!plan.length||s.help189.length===3)s.visit189=s.day
 }
 function grow189(s){
  mother189(s,1560)
  const next=season(s.day+1)
  let wilt=0,ripe=0
  for(const b of s.farm){
   if(!b.crop||b.dead)continue
   if(!crops189[b.crop].months.includes(String(next))){b.dead=true;wilt++;continue}
   if(!ready189(b)&&wet189(s,b)){b.age++;if(ready189(b))ripe++}
  }
  if(wilt||ripe)s.log.unshift(date184(s.day+1)+' · 成熟 '+ripe+' 格，枯萎 '+wilt+' 格')
  s.help189=[];delete s.route189
 }
 const cap189=s=>s.tool.pail?6:3
 function phase189(b){
  const phase=stage189(b)
  return phase===3?({rice:'抽穗',leaf:'长成',allium:'抽薹',root:'膨大'})[crops189[b.crop].form]||'开花':stages189[phase]
 }
 function farmAim189(s,yaw){
  const h=hand189(s)
  if(h==='pail'){
   for(const p of [[921,587.67],[926,577.95]])if(dist(s.pos,p)<1.38)return {id:'fill189',j:0,p,tool:'pail',label:'打水',farm:true,ready:true,match:true}
  }
  if(Math.abs(s.pos[0]-930.7)>4.4||Math.abs(s.pos[1]-590.56)>2.65)return
  let best
  const tool={weed:'knife',stone:'pick',tree:'axe'}
  for(let j=0;j<36;j++){
   const b=s.farm[j],p=place189(j),d=dist(s.pos,p)
   if(d>1.16)continue
   const dx=p[0]-s.pos[0],dz=p[1]-s.pos[1],front=dx*Math.sin(yaw)+dz*Math.cos(yaw)
   if(front<-.34&&d>.38)continue
   let id='check189',need='',label=''
   const c=crops189[b.crop]
   if(b.wild||b.dead){
    id='tidy189';need=b.dead?'knife':tool[b.wild]
    label=b.dead?'清除枯株':({weed:'除草',stone:'清石',tree:'伐树'})[b.wild]
   }else if(!b.soil){id='field';need='hoe';label='翻耕一垄'}
   else if(ready189(b)){id='reap189';label='收获 '+c.name}
   else if(!c&&Object.hasOwn(seed189,h)){id='sow189';label='播种 '+seed189[h].name}
   else if(!c&&!b.fert&&Object.hasOwn(fert189,h)){id='feed189';label='施用'+fert189[h]}
   else if(!wet189(s,b)&&h==='pail'){id='water';need='pail';label='浇水一垄'}
   else label=c?c.name+' · '+phase189(b)+' '+b.age+'/'+b.days+' · '+(wet189(s,b)?'已浇':'缺水'):'已翻耕 · 背包选种'
   const match=(!need||need===h)&&id!=='check189'
   const error=Math.hypot(dx-.47*Math.sin(yaw),dz-.47*Math.cos(yaw))
   const score=error+(match?0:id==='check189'?.68:.36)
   if(!best||score<best.score)best={id,j,p,tool:need,label,ready:match,match,score,farm:true}
  }
  return best
 }
 function tend189(s,a){
  const {id,j}=a,b=s.farm[j],h=hand189(s)
  const row=s.farm.slice(j-j%4,j-j%4+4)
  if(id==='fill189'){s.water189=cap189(s);return '打满了水 · 可浇 '+s.water189+' 垄'}
  if(id==='tidy189'){
   const k=b.wild
   work(s,0,k==='tree'?6:k==='stone'?7:2)
   if(k==='tree'){give(s.bag,'wood',1);give(s.bag,'log',1)}
   else give(s.bag,k==='stone'?'rock':'rot',1)
   b.wild='';delete b.dead;delete b.crop;delete b.fert
   return '田地清好了'
  }
  if(id==='field'){
   work(s,0,s.tool.hoe||s.story.learn?1:2)
   for(const r of row)if(!r.wild&&!r.crop)r.soil=true
   return '翻好一垄 · 选种播种'
  }
  if(id==='water'){
   check(s.water189>0,'水桶空了 · 去院里井边或芦苇塘打水')
   work(s,0,1);s.water189--
   for(const r of row)if(r.soil&&!r.dead&&!ready189(r))r.wet=s.day
   return '浇好一垄 · 还可浇 '+s.water189+' 垄'
  }
  if(id==='feed189'){
   work(s,0,1);take(s.bag,h,1);b.fert=h
   return '已施'+fert189[h]
  }
  if(id==='sow189'){
   const c=seed189[h],days=c.days-Number(b.fert==='ash')
   check(canSow(s,c),'不当季 · 请换种子')
   for(let n=1;n<=days;n++)check(c.months.includes(String(season(s.day+n))),'换季前来不及收获 · 种子已留下')
   take(s.bag,h,1)
   Object.assign(b,{crop:c.k,age:0,days})
   return c.name+' · 最早'+date184(s.day+days)+'收获'
  }
  check(id==='reap189'&&ready189(b),'还没成熟')
  const c=crops189[b.crop]
  const bonus=b.fert==='manure'?30:b.fert==='humus'?20:0
  s.bonus189??={}
  const points=(s.bonus189[c.k]||0)+bonus*c.qty
  const n=c.qty+Math.floor(points/100);s.bonus189[c.k]=points%100
  give(s.bag,c.k,n,s.day+c.life-1)
  if(c.again){b.age=b.days-c.again;b.wet=0}
  else{delete b.crop;delete b.fert;b.soil=true}
  return c.name+' +'+n+' · 可卖 '+n*price(s,c.k)+' 文'
 }
