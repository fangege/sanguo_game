 const hands={knife:['柴刀','砍树、除灌木'],axe:['斧头','快速伐木'],pick:['铁镐','采石'],hoe:['锄头','锄地'],pail:['水桶','浇水'],rod:['鱼竿','钓鱼']}
 const tools={hoe:['锄头',96],pail:['水桶',80]}
 const order=Object.keys(hands),owned=(s,k)=>order.includes(k)&&(!tools[k]||s.tool[k])
 function restore(s){
  s.tool??={}
  if(!Array.isArray(s.belt)||s.belt.length!==6||new Set(s.belt).size!==6||s.belt.some(k=>!order.includes(k)))s.belt=order.slice()
  if(!owned(s,s.hand))s.hand='knife'
  if(!s.used){
   s.used={}
   for(let id in nodes)(s.took[id]||[]).filter(t=>t>s.day).forEach((t,i)=>s.used[id+(nodes[id][0]-1-i)]=t)
  }
  s.watered??=[0,0,0]
  return foodState(s)
 }
 function point(id,j){
  if(id==='brush')return [[907.6,580],[910,577.38],[912.35,580.2]][j]
  let [x,d]=xy(id)
  if(id==='wood')return [x+[-1.28,0,1.3,-1.55,1.58,.2][j],d+[-1,-1.48,-1,.54,.61,1.45][j]]
  if(id==='field')return [928.75+j*2,590.48]
  if(id==='fish')return [926,577.95]
  return [x+(j-(nodes[id][0]-1)/2)*(id==='rock'?.64:1.04),d-.6]
 }
 const spent=(s,id,j)=>s.used?.[id+j]>s.day
 function targets(s,yaw=0){
  let best
  function add(id,j,p,tool,label,r=1.68){
   const d=dist(s.pos,p)
   if(d>r)return
   const dot=((p[0]-s.pos[0])*Math.sin(yaw)+(p[1]-s.pos[1])*Math.cos(yaw))/(d||1)
   const match=!tool||tool===s.hand
   const score=d-dot*.42+(match?0:3)
   if(!best||score<best.score)best={id,j,p,tool,label,ready:true,match,score}
  }
  for(const [id,tool] of Object.entries({wood:s.hand==='knife'?'knife':'axe',rock:'pick',log:null,wild:null,fruit:null,fish:'rod'})){
   if(dist(s.pos,xy(id))>4)continue
   for(let j=0;j<nodes[id][0];j++){
    let p=point(id,j)
    if(!spent(s,id,j))add(id,j,p,tool,({wood:'砍树',wild:'挖野菜',fruit:'摘冬果',log:'拾木料'})[id]||hands[tool][1],id==='fish'?2.35:1.68)
    else if(id==='wood'&&spent(s,'trunk',j))add('trunk',j,p,null,'拾木料')
   }
  }
  for(let j=0;j<3;j++){
   if(!spent(s,'brush',j))add('brush',j,point('brush',j),'knife','除灌木',1.22)
   if(s.plants[j])add('field',j,point('field',j),'hoe','锄地',1.82)
   else if(s.watered[j]!==s.day)add('water',j,point('field',j),'pail','浇水',1.82)
  }
  return best
 }
 function strike(s,yaw){
  const a=targets(s,yaw)
  check(a?.match,'靠近目标，选对工具')
  const {id,j}=a
  if(id==='field'){
   work(s,15,s.story.learn?2:4)
   return [--s.plants[j]?'清草一处 · 本畦余 '+s.plants[j]:'本畦已清好，可以浇水',a]
  }
  if(id==='water'){work(s,5,1);s.watered[j]=s.day;return ['已浇水',a]}
  const kind=({trunk:'log',brush:'wood'})[id]||id
  let [,mins,ep,amt]=nodes[kind]
  if(id==='wood'&&s.hand==='knife'){mins=25;ep=8}
  if(id==='brush'){mins=5;ep=2;amt=1}
  if(kind==='log'){mins=5;ep=1;if(id==='trunk')amt=1}
  work(s,mins,ep)
  give(s.bag,kind,amt,items[kind][4]?s.day+items[kind][4]-1:0)
  if(id==='trunk')delete s.used['trunk'+j]
  else{
   const until=s.day+(id==='fish'?1:2)
   s.used[id+j]=until
   ;(s.took[id]??=[]).push(until)
  }
  if(id==='wood')give(s.bag,'log',1)
  return [(id==='wood'?'木料 +1　':'')+items[kind][0]+' +'+amt,a]
 }
