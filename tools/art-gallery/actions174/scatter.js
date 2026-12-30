 // Plot IDs keep the old cooldowns. Only the seed is persisted.
 const outcrops=[]
 function reserveRock(x,d,r){outcrops.push([x,d,r]);cache=null}
 let terrain,cache
 function bindGround(f){terrain=f;cache=null}
 function scatter(s){
  if(cache?.day===s.day&&cache.seed===s.seed174)return cache
  const out={day:s.day,seed:s.seed174},avoid=[xy('wood')]
  let seed=(s.seed174^Math.imul(s.day,0x9e3779b9))>>>0
  function random(){
   seed=(Math.imul(seed,1664525)+1013904223)>>>0
   return seed/4294967296
  }
  for(const k of ['wood','rock','log','brush']){
   for(let i=0;i<(k==='brush'?3:nodes[k][0]);i++)avoid.push(point(k,i))
  }
  function dry(x,d){
   if(Math.abs(x-923)<3.3&&Math.abs(d-586)<2.6||Math.hypot(x-926,d-576)<2.65||
     x>927&&x<935&&d>589&&d<593)return false
   if(x>903&&x<943&&d>565&&d<608&&outcrops.some(([a,b,r])=>Math.hypot(x-a,d-b)<r))return false
   if(!terrain)return true
   const h=terrain.floor(x,d)
   if(h==null||terrain.afloat(x,d))return false
   for(let [dx,dz] of [[0,.36],[0,-.36],[.36,0],[-.36,0]]){
    const y=terrain.floor(x+dx,d+dz)
    if(y==null||Math.abs(y-h)>.012||terrain.afloat(x+dx,d+dz))return false
   }
   return true
  }
  for(const k of ['fruit','wild'])out[k]=plots[k].map(([x,d],j)=>{
   // Scatter along both verges of the village road. Wider patches off the trail.
   const path=j>=2&&j<=(k==='wild'?6:5)
   for(let n=0;n<128;n++){
    const a=random()*6.283185,r=.4+Math.sqrt(random())*(n>64?7:path?2.35:4.5)
    let dx=Math.cos(a)*r,dz=Math.sin(a)*r
    if(path&&n<48)dz=dx*.41+Math.sin(a)*.92
    const p=[x+dx,d+dz]
    if(zone(p[0])!==zone(x)||avoid.some(q=>dist(q,p)<1.28)||!dry(...p))continue
    avoid.push(p)
    return p
   }
   // The original sites are dry. Use the nearest dry adjacent cell if crowded.
   for(let n=0;n<256;n++){
    const a=n*2.4,r=Math.sqrt(n)*.17,p=[x+Math.cos(a)*r,d+Math.sin(a)*r]
    if(dry(...p)&&avoid.every(q=>dist(q,p)>.83)){avoid.push(p);return p}
   }
   return [x,d]
  })
  return cache=out
 }
