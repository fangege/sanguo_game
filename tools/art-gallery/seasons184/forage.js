 // The prologue starts on winter 15. A year lasts four 28-day seasons.
 const seasons=['春','夏','秋','冬'],season=d=>Math.floor((d+97)%112/28)
 const date184=(d,year=false)=>(year?'第'+(1+Math.floor((d+97)/112))+'年 ':'')+seasons[season(d)]+'月'+((d+97)%28+1)+'日'
 function skyDay(d){
  const w=[0,1,0,2,0,1,3,0,1,2,0,3,1,0][(d-1)%14]
  return w===3&&season(d)!==3?2:w
 }
 const rainAfter=d=>d>1&&skyDay(d-1)===2
 const areas={
  H:['竹溪田埂',[[914,591],[930,587]]],P:['新桥村道',[[896,580],[878,573],[860,566],[847,559]]],
  F:['向阳果林',[[936,581],[933,578]]],W:['西坡柴林',[[910,580],[906,586]]],
  L:['芦苇塘',[[926,578.9],[922.6,576]]],C:['陈家渡',[[840,544],[848,539]]],
  M:['岳麓山道',[[445,624],[441,619],[452,625]]],B:['山间竹林',[[464,630],[460,632]]],
  V:['清风峡',[[454,619],[450,617],[446,618]]],T:['东南茶岭',[[917,803],[918,814],[901,793]]],
  G:['云坡牧场',[[682,145],[674,149],[686,136]]],S:['松间猎棚',[[419,689],[425,691],[427,686]]],
  D:['深山老林',[[402,652],[410,663],[438,683]]],R:['湘江水岸',[[554,630],[510,630],[554,572],[588,415]]],
  E:['鹅湖水乡',[[911,702],[930,700],[919,688]]],A:['开福寺外',[[580,458],[591,452]]]
 }
 // Season(s), habitat, yield, market price, stack, shelf life, minutes,
 // stamina, minimum/maximum days to regrow, held tool, edible energy.
 const flora={},plots={},snacks={}
 function plant(k,title,months,area,min,max,value,stack,days,minutes,power,lo,hi,tool='',food=0){
  items[k]=[title,stack,0,value,days]
  if(food)snacks[k]=food
  const fungi=['springCap','summerCap','autumnCap','winterCap','ear'].includes(k)
  flora[k]={months,area,min,max,minutes,power,lo,hi,tool,food,fungi}
  const seeds=plots[k]=[]
  // The short walk from home yields one patch per local species.
  // The two roadside stops reward travelling to market.
  let homePatch=false
  for(const code of area){
   const anchors=areas[code][1]
   if('HFWL'.includes(code)){
    if(!homePatch)seeds.push(anchors[0])
    homePatch=true
   }else if(code==='P')seeds.push(anchors[0],anchors[2])
   else seeds.push(...anchors)
  }
  if(fungi)seeds.push(...seeds.slice())
 }
 plant('wild','野菜','13','HPG',2,4,3,50,3,5,1,1,1)
 plant('fruit','冬野果','3','FP',2,4,4,50,3,2,0,1,2,'',5)
 plant('shepherd','荠菜','0','HP',3,5,2,50,3,5,1,1,1)
 plant('purslane','马齿苋','0','PC',3,5,2,50,3,5,1,1,1)
 plant('fern','蕨菜','0','WMV',2,4,4,50,3,5,1,1,1)
 plant('shoot','春笋','0','BT',1,2,8,20,4,10,3,3,5,'hoe')
 plant('toon','香椿芽','0','HMA',2,3,5,50,3,5,1,1,2)
 plant('springCap','春菇','0','WVD',2,4,5,50,3,5,1,1,2)
 plant('berry','野草莓','0','FGP',3,6,3,50,3,2,0,1,2,'',4)
 plant('teaLeaf','嫩茶叶','0','T',2,4,6,100,4,8,2,1,2)
 plant('ear','木耳','03','WVS',2,3,6,50,4,5,1,1,2)
 plant('mulberry','桑葚','1','FC',4,8,2,50,3,2,0,1,2,'',3)
 plant('bayberry','杨梅','1','FM',3,6,3,50,3,2,0,1,2,'',4)
 plant('peach','野桃','1','FM',2,4,5,50,4,2,0,1,2,'',6)
 plant('plum','野李子','1','FP',3,5,4,50,4,2,0,1,2,'',5)
 plant('pod','莲蓬','1','LE',1,3,7,20,4,5,1,1,2)
 plant('caltrop','菱角','1','ER',3,5,4,50,5,5,1,1,2)
 plant('summerCap','夏菇','1','WVM',2,4,5,50,3,5,1,1,2)
 plant('honey','蜂蜜','1','GD',1,1,28,20,0,8,2,5,7,'',12)
 plant('chestnut','板栗','2','WMS',4,8,3,100,12,3,1,2,3)
 plant('persimmon','野柿子','2','FH',2,4,5,50,5,2,0,1,2,'',6)
 plant('pear','野梨','2','FP',2,4,5,50,5,2,0,1,2,'',6)
 plant('grape','野葡萄','2','FM',2,4,5,50,3,2,0,1,2,'',6)
 plant('haw','山楂','2','MP',4,6,3,100,6,2,0,1,2,'',4)
 plant('pineNut','松子','2','SD',3,6,5,100,14,3,1,2,3)
 plant('autumnCap','秋菇','2','WVD',2,4,6,50,3,5,1,1,2)
 plant('yam','野山药','23','MDS',1,2,12,20,8,15,4,3,5,'hoe')
 plant('osmanthus','桂花','2','HA',3,5,4,100,4,5,1,1,2)
 plant('lotus','莲藕','2','EL',1,3,8,20,5,15,4,3,5,'hoe')
 plant('winterShoot','冬笋','3','BT',1,2,12,20,5,10,3,3,5,'hoe')
 plant('winterCap','冬菇','3','WVS',1,3,8,50,3,5,1,1,2)
 plant('reed','芦苇','3','LER',3,6,2,50,0,5,2,1,1,'knife')
 plant('cone','松果','3','SD',3,5,2,100,0,3,1,2,3)
 plant('branch','枯枝','3','WPG',2,4,2,20,0,3,1,1,1)
 plant('bamboo','竹材','0123','BT',1,2,8,10,0,10,3,3,5,'axe')
 plant('herb','山草药','0123','VD',1,2,16,50,7,8,2,5,7)
 plant('clam','河蚌','0123','RE',1,2,8,20,2,5,1,2,3)
 const forage=k=>Object.hasOwn(flora,k)
 function current(s,k){return forage(k)&&flora[k].months.includes(String(season(s.day)))}
 function name184(s,k){return k==='wild'&&season(s.day)===3?'冬野菜':items[k][0]}
 function amount(s,k,j){
  const a=flora[k],summer=k==='wild'&&season(s.day)===1
  const min=k==='ear'&&season(s.day)===3?1:a.min
  return min+Number(summer)+Math.floor(roll(s,k,j,27)*(a.max-min+1))
 }
 function roll(s,k,j,salt){
  let v=(s.seed174^Math.imul(s.day,2654435761)^Math.imul(j+13,73856093)^salt)>>>0
  for(const c of k)v=Math.imul(v^c.charCodeAt(0),16777619)
  v=Math.imul(v^(v>>>16),0x7feb352d);v=Math.imul(v^(v>>>15),0x846ca68b)
  return ((v^(v>>>16))>>>0)/4294967296
 }
 const outcrops=[]
 let terrain,cache
 function reserveRock(x,z,r){outcrops.push([x,z,r]);cache=null}
 function bindGround(f){terrain=f;cache=null}
 function scatter(s){
  if(cache?.day===s.day&&cache.seed===s.seed174)return cache
  const out={day:s.day,seed:s.seed174,all:[],buckets:new Map()},avoid=[]
  for(const k of ['wood','rock','log','brush','fish'])for(let j=0;j<(k==='brush'?3:nodes[k][0]);j++)avoid.push(point(k,j))
  function dry(x,d){
   if(Math.abs(x-923)<4&&Math.abs(d-586)<4||Math.hypot(x-926,d-576)<2.7||x>927&&x<935&&d>589&&d<593||room167([x,d]))return false
   if(Math.abs(x-923)<26&&Math.abs(d-587)<26&&outcrops.some(([a,b,r])=>(x-a)**2+(d-b)**2<r*r))return false
   if(!terrain)return true
   const h=terrain.floor(x,d)
   if(h==null||terrain.afloat(x,d)||terrain.solid177?.(x,d,.14))return false
   for(const [a,b] of [[0,.32],[0,-.32],[.32,0],[-.32,0]]){
    const y=terrain.floor(x+a,d+b)
    if(y==null||Math.abs(y-h)>.012||terrain.afloat(x+a,d+b))return false
   }
   return true
  }
  for(const [k,list] of Object.entries(plots)){
   out[k]=[]
   if(!current(s,k))continue
   const n=flora[k].fungi?list.length/2:list.length
   for(let j=0;j<n+(flora[k].fungi&&rainAfter(s.day)?Math.round(.8*n):0);j++){
    const anchor=list[j]
    const habitat='HFWL'.split('').find(c=>areas[c][1][0]===anchor)
    const candidates=habitat?[...flora[k].area].filter(c=>'HFWL'.includes(c)).flatMap(c=>areas[c][1]):[anchor]
    let [x,d]=candidates[Math.floor(roll(s,k,j,61)*candidates.length)],seed=roll(s,k,j,123)*4294967296
    const random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
    for(let t=0;t<90;t++){
     const a=random()*6.283185,r=.55+Math.sqrt(random())*(t<40?2.9:6.6)
     const p=[x+Math.cos(a)*r,d+Math.sin(a)*r]
     if(zone(p[0])!==zone(x)||avoid.some(q=>(q[0]-p[0])**2+(q[1]-p[1])**2<1.44)||!dry(...p))continue
     avoid.push(p);out[k][j]=p
     const id=(Math.floor(p[0]/8)*2048+Math.floor(p[1]/8)),rec={k,j,p}
     if(!out.buckets.has(id))out.buckets.set(id,[])
     out.buckets.get(id).push(rec);out.all.push(rec);break
    }
   }
  }
  return cache=out
 }
 function local184(s){
  const rows=[],a=Math.floor(s.pos[0]/8),b=Math.floor(s.pos[1]/8),bins=scatter(s).buckets
  for(let x=a-1;x<=a+1;x++)for(let z=b-1;z<=b+1;z++){
   const part=bins.get(x*2048+z)
   if(part)for(const r of part)if(!spent(s,r.k,r.j))rows.push(r)
  }
  return rows
 }
 function nearby(s,k,reach=32){
  if(!forage(k))return []
  return scatter(s)[k].filter((p,j)=>p&&!spent(s,k,j)&&zone(p[0])===zone(s.pos[0])&&dist(s.pos,p)<=reach).sort((a,b)=>dist(s.pos,a)-dist(s.pos,b))
 }
