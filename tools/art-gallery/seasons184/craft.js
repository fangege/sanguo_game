 // A job takes time up front. Ferments and drying racks mature at dawn.
 const crafts={},group184={
  orchard:['fruit','berry','mulberry','bayberry','peach','plum','pear','persimmon','grape','haw'],
  fungus:['springCap','summerCap','autumnCap','winterCap','ear'],
  shoots:['shoot','winterShoot'],
  greens184:['wild','shepherd','purslane','fern','toon']
 }
 const groupName={orchard:'任意野果',fungus:'任意山菌',shoots:'春笋或冬笋',greens184:'任意野菜'}
 function recipe(k,title,kind,parts,mins,ep,delay,qty,value,gain,size=10,life=0){
  if(!items[k])items[k]=[title,size,0,value,life]
  crafts[k]={kind,parts,mins,ep,delay,qty,value,gain}
  if(gain)dishes[k]=[title,gain,k]
 }
 recipe('mushRice','菌菇饭','灶房',{rice:1,fungus:2,wood:1},15,1,0,1,36,45)
 recipe('nutRice','板栗饭','灶房',{rice:1,chestnut:3,wood:1},15,1,0,1,31,45)
 recipe('shootRice','竹笋饭','灶房',{rice:1,shoots:1,wood:1},15,1,0,1,34,45)
 recipe('gardenRice','山蔬饭','灶房',{rice:1,greens184:2,wood:1},12,1,0,1,26,35)
 recipe('lotusSoup','莲藕汤','灶房',{lotus:2,wood:1},20,1,0,1,33,40)
 recipe('cake','桂花糕','灶房',{rice:1,osmanthus:3,wood:1},20,1,0,1,37,45)
 recipe('roastTea','炒茶','灶房',{teaLeaf:4,wood:1},20,2,0,1,44,0,50)
 recipe('brew','茶汤','灶房',{roastTea:1,wood:1},10,1,0,3,19,20)
 recipe('sweet','蜜饯','灶房',{orchard:4,honey:1,wood:1},20,2,0,2,34,30)
 recipe('dryFruit','果干','晾晒',{orchard:5},10,1,1,1,36,23,20)
 recipe('dryCap','干菇','晾晒',{fungus:4},10,1,1,1,44,0,50)
 recipe('fruitWine','果酒','酿制',{orchard:8,rice:1},20,2,3,1,78,0,20)
 recipe('flowerWine','桂花酒','酿制',{osmanthus:6,rice:2},20,2,3,1,82,0,20)
 recipe('wood','灶柴','手作',{branch:4},10,2,0,2,6,0)
 recipe('basket184','竹篮','手作',{bamboo:3},30,3,0,1,42,0,5)
 recipe('fence184','竹篱笆','手作',{bamboo:5},40,4,0,1,65,0,5)
 recipe('mat184','草席','手作',{reed:6},35,3,0,1,34,0,10)
 recipe('thatch','苫屋草','手作',{reed:4},15,2,0,1,18,0,10)
 function supplies(s,key){return [s.bag,s.store].flatMap(b=>b.filter(r=>(group184[key]||[key]).includes(r.k)).map(r=>({b,r}))).sort((a,b)=>(a.r.exp||Infinity)-(b.r.exp||Infinity))}
 function stock(s,key){return supplies(s,key).reduce((n,v)=>n+v.r.n,0)}
 function process184(s,k){
  check(Object.hasOwn(crafts,k),'没有这张方子')
  const {parts,mins,ep,delay,qty,kind}=crafts[k]
  if(delay)check(s.rack.filter(t=>crafts[t.k].kind===kind).length<3,kind+'位置已满，先收成品')
  for(const [key,n] of Object.entries(parts)){
   let left=n
   for(const {r,b} of supplies(s,key)){
    const m=Math.min(left,r.n)
    take(b,r.k,m);left-=m
    if(!left)break
   }
   check(!left,'还缺'+(groupName[key]||items[key][0])+' × '+left)
  }
  work(s,mins,ep)
  if(delay){
   s.rack.push({k,ready:s.day+delay})
   return items[k][0]+' · '+date184(s.day+delay)+'清晨可收'
  }
  give(s.bag,k,qty)
  return items[k][0]+' × '+qty+' 放进了背包'
 }
 const tradeGoods=[...new Set(['wood','rock','fish','log',...Object.keys(flora),...Object.keys(crafts)])]
 function stacks184(rows,defs=items,jar=false){
  const out=[],last=new Map()
  for(const {k,n,exp} of [...rows].sort((a,b)=>(a.exp||Infinity)-(b.exp||Infinity))){
   if(jar&&!['rice','letter'].includes(k))continue
   let left=n,slot=last.get(k),size=defs[k][1]
   while(left>0){
    if(!slot||slot.n===size){slot={k,n:0,index:null,exp,offset:0};out.push(slot);last.set(k,slot)}
    const q=Math.min(left,size-slot.n);slot.n+=q;left-=q
   }
  }
  return out
 }
 function slotCount(b){
  const sums=new Map()
  for(const r of b)sums.set(r.k,(sums.get(r.k)||0)+r.n)
  let n=0;for(const [k,v] of sums)n+=Math.ceil(v/items[k][1])
  return n
 }
