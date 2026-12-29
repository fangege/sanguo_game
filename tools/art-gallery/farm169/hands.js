 const hands={palm:['徒手','采摘'],knife:['柴刀','砍枝'],axe:['斧头','伐木'],pick:['铁镐','采石'],saw:['木锯','锯木'],hoe:['锄头','锄地'],pail:['田桶','打水'],rod:['鱼竿','垂钓']}
 const order=Object.keys(hands),owned=(s,k)=>order.includes(k)&&(!tools[k]||s.tool[k])
 function restore(s){
  if(!Array.isArray(s.belt)||s.belt.length!==8||new Set(s.belt).size!==8||s.belt.some(k=>!order.includes(k)))s.belt=order.slice()
  if(!owned(s,s.hand))s.hand='palm'
  if(!s.used){
   s.used={}
   for(let id in nodes)(s.took[id]||[]).filter(t=>t>s.day).forEach((t,i)=>s.used[id+(nodes[id][0]-1-i)]=t)
  }
  return s
 }
 function point(id,j){
  let [x,d]=xy(id)
  if(id==='wood')return [x+[-1.28,0,1.3,-1.55,1.58,.2][j],d+[-1,-1.48,-1,.54,.61,1.45][j]]
  if(id==='field')return [928.75+j*2,590.48]
  if(id==='fish')return [926,577.95]
  return [x+(j-(nodes[id][0]-1)/2)*(id==='rock'?.64:1.04),d-.6]
 }
 const spent=(s,id,j)=>s.used?.[id+j]>s.day
 function targets(s,yaw=0){
  const out=[]
  function add(id,j,p,tool,label,ready=true,r=1.68){
   const d=dist(s.pos,p)
   if(d>r)return
   const dot=((p[0]-s.pos[0])*Math.sin(yaw)+(p[1]-s.pos[1])*Math.cos(yaw))/(d||1)
   const match=tool===s.hand
   out.push({id,j,p,tool,label,ready,match,score:d-dot*.42+(ready?0:6)+(match?0:3)})
  }
  for(const [id,tool] of Object.entries({wood:'axe',rock:'pick',log:'saw',wild:'palm',fruit:'palm',fish:'rod'})){
   if(dist(s.pos,xy(id))>4)continue
   for(let j=0;j<nodes[id][0];j++){
    let p=point(id,j),gone=spent(s,id,j)
    if(id==='wood'){
     if(gone){if(spent(s,'trunk',j))add('trunk',j,p,'saw','锯倒木');continue}
     if(!spent(s,'twig',j))add('twig',j,p,'knife','砍枯枝')
    }
    if(!gone)add(id,j,p,tool,({wild:'挖野菜',fruit:'摘冬果'})[id]||hands[tool][1],true,id==='fish'?2.35:1.68)
   }
  }
  for(let j=0;j<3;j++)if(s.plants[j])add('field',j,point('field',j),'hoe','锄地 · '+s.plants[j],true,1.82)
  add('well',0,[921,587.67],'pail','打水',s.story?.water!==s.day,1.25)
  return out.sort((a,b)=>a.score-b.score)[0]
 }
 function strike(s,yaw,force){
  const a=targets(s,yaw)
  check(a&&a.match&&a.ready,'请靠近可用的目标')
  const {id,j}=a,kind=({trunk:'log',twig:'wood',field:'clear',well:'water'})[id]||id
  if(id==='field'){work(s,15,s.story.learn?2:4,force);s.plants[j]--;return ['清草一处 · 本畦余 '+s.plants[j],a]}
  if(id==='well'){spend(s,10);s.power+=Math.min(4,Math.max(0,100-s.power));s.story.water=s.day;return ['井水洗面，精神一振',a]}
  let [,mins,ep,amt]=nodes[kind]
  if(id==='twig'){mins=10;ep=3;amt=1}
  if(id==='trunk')amt=1
  work(s,mins,ep,force,kind)
  give(s.bag,kind,amt,items[kind][4]?s.day+items[kind][4]-1:0)
  if(id==='trunk')delete s.used['trunk'+j]
  else{
   const until=s.day+(id==='fish'?1:2)
   s.used[id+j]=until
   if(id==='wood')s.used['trunk'+j]=until
   ;(s.took[id]??=[]).push(until)
  }
  return [items[kind][0]+' +'+amt+'　·　精力 −'+s.lastCost,a]
 }
