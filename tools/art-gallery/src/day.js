import {forks} from './byways.js'
import {aiwan,inGorge} from './gorge.js'
import {host,inRoom} from './lodgings.js'
import {tradeAt} from './fair.js'
import {field,accounts} from './harvest.js'
import {banks,byBank,sailing,skiff} from './county.js'
import {named,vicinity} from './villages.js'
import {grounds,unit,visitorRoutes} from './grounds.js'
import {rimDistance} from './marches.js'
import {simulation} from './simulation.js'
import {validRoom} from './thresholds.js'
import {dist,limit,gates,inDoor,line} from './walk.js'
import {sites,population,gateState,crossing,ticket,east,west,daily,grain,goods,bell} from './life.js'
export function calendar(geo){
 const people=population(geo),sim=simulation(people)
 const courts=grounds(geo)
 geo.connect(courts);visitorRoutes(people,courts)
 const start={day:1,t:529,follow:-1,player:[565.85,581.36],yaw:Math.PI,bearing:0,pitch:.42,zoom:.268,rate:2,paused:false,phase:0,ride:null,book:[],hold:{},stop:false}
 let s,poses
 function restore(state=start){
  s=structuredClone(state)
  s.farm??=accounts()
  const m=s.marker
  if(m&&(!Number.isInteger(m.id)||m.id< -1||m.id>=sites.length||!Array.isArray(m.p)||m.p.length!==2||!m.p.every(Number.isFinite)))delete s.marker
  // Pre-1.56 saved either a room or the old below-grade walking coordinates.
  if(!s.ride&&(s.room?.id==='tomb'||(!s.room&&Math.abs(s.player[0]-752)<2.9&&s.player[1]>=496&&s.player[1]<505.69&&s.player[2]<(geo.floor(...s.player)??Infinity)-.008))){
   const p=sites[14][1]
   s.player=[...p,geo.floor(...p)];delete s.room
   s.bearing=0;s.pitch=.35;s.zoom=.45;s.yaw=Math.PI
  }
  if(s.room){
   const a=s.room,g=courts.places.find(o=>o.title.id===a.id)
   s.player=[...g.map(a.x,a.z),g.height(a.z)]
   s.bearing=a.bearing+g.angle;s.yaw=a.yaw+g.angle;s.pitch=a.pitch;s.zoom=Math.max(.16,a.zoom*unit)
   delete s.room
  }
  // People saved in the old walk-through courtyard must not be trapped.
  const threshold=courts.at(s.player)
  if(!s.ride&&threshold?.place.portal&&threshold.z<=12.73){
   const {x0,z0,angle}=threshold.place
   s.player=[x0,z0,geo.floor(x0,z0)]
   s.bearing=angle;s.yaw=angle+Math.PI;s.zoom=.4;s.pitch=.13
  }
  if(rimDistance(...s.player)<=0&&!s.ride)s.player=start.player.slice()
  if(!s.ride){
   const f=forks.find(f=>dist(f.p,s.player)<7)
   if(f){
    const floor=geo.floor(...s.player)
    if(floor==null)s.player=[...f.p,geo.floor(...f.p)]
    else s.player[2]=floor
   }
  }
  if(!s.ride&&(inGorge(...s.player)||s.player[2]>.78||geo.relief.nearest(...s.player))){
   // An older save can now coincide with a column or a bridge rail.
   const y=geo.floor(...s.player)
   if(y!=null)s.player[2]=y
   else if(inGorge(...s.player)){
    const near=geo.hill.reduce((a,b)=>dist(a,s.player)<dist(b,s.player)?a:b)
    if(dist(near,s.player)<1)s.player=near.slice(0,3)
   }
  }
  s.player[2]??=geo.floor(...s.player)??geo.base(...s.player)+.0023
  s.moving=false;s.path=null;s.phase=0
  update()
 }
 function nearest(){
  const p=s.player
  return people.filter(o=>!poses[o.i].inside&&dist(poses[o.i].p,p)<1.9).sort((a,b)=>dist(p,poses[a.i].p)-dist(p,poses[b.i].p))[0]
 }
 function update(live=false){
  if(s.ride?.river){
   const {side,leave,land}=s.ride
   if(s.t>=land){
    const p=banks[1-side];s.player=[...p,geo.floor(...p)];s.ride=null
   }else{
    s.player=skiff(s.t,false);s.player[2]+=.0226;s.moving=false;s.yaw=side?-Math.PI/2:Math.PI/2
    s.action='浏阳河 · '+(side?'西行':'东行')+'　'+bell(land)+' 靠岸'
   }
  }else if(s.ride){
   const {side,leave,land,slot}=s.ride
   if(s.t>=land){
    const p=side?east:west
    s.player=[...p,geo.floor(...p)];s.ride=null
   }else{
    const r=crossing(geo,s.t,side,leave,slot)
    s.player=[...r.p];s.player[2]??=geo.floor(...s.player)
    s.action=r.activity;s.yaw=r.yaw??s.yaw;s.moving=r.walk??false
   }
  }
  poses=sim.compute(s,live)
  // Spread groups at the same stop. Boarding positions and moving paths are fixed.
  const groups=new Map()
  for(const [i,p] of poses.entries()){
   if(p.inside||p.walk||p.boat!=null||people[i].freight!=null||people[i].gate!=null)continue
   const k=p.p.slice(0,2).join('/')
   const n=groups.get(k)??0
   groups.set(k,n+1)
   if(!n)continue
   for(let j=0;j<20;j++){
    const a=2.4*(i+j),r=.31*Math.sqrt(n+j*.4)
    const x=p.p[0]+Math.cos(a)*r,z=p.p[1]+Math.sin(a)*r,y=geo.floor(x,z)
    if(y!=null&&!geo.afloat(x,z)&&Math.abs(y-geo.base(...p.p))<.055){p.p=[x,z,y];break}
   }
  }
  separate()
 }
 function separate(){
  if(s.ride||s.follow>=0)return
  for(const [i,p] of poses.entries()){
   if(p.inside||p.boat!=null||people[i].gate!=null||people[i].freight!=null||dist(p.p,s.player)>.43)continue
   const a=Math.atan2(p.p[1]-s.player[1],p.p[0]-s.player[0])
   for(const turn of [0,.9,-.9,1.8,-1.8,Math.PI]){
    const x=s.player[0]+Math.cos(a+turn)*.44,z=s.player[1]+Math.sin(a+turn)*.44
    const y=geo.floor(x,z,s.t<360||s.t>=1140)
    if(y!=null&&!geo.afloat(x,z)&&Math.abs(y-s.player[2])<.021){p.p=[x,z,y];break}
   }
  }
 }
 function advance(mins,live=false){
  for(const [i,g] of gates.entries())if(inDoor(s.player,g)&&s.t+mins>=1140&&(s.t<1140||s.hold[i]))s.hold[i]=(s.hold[i]||0)+Math.max(.00001,Math.min(mins,s.t+mins-1140))
  s.t+=mins
  while(s.t>=1440){
   s.t-=1440;s.day++;s.farm.receipts={};s.farm.purchases={};s.book=[];s.hold={};s.stop=false
  }
  update(live)
 }
 function seek(t){
  if(s.ride)return '过江途中，请先靠岸'
  s.t=t;s.book=s.book.filter(n=>n-4<=t);s.hold={};s.paused=true;
  const g=gates.find(g=>inDoor(s.player,g))
  if(g&&(t<360||t>=1140)){const p=g.offset(2);s.player=[...p,geo.floor(...p)]}
  update();return '已停在 '+bell(t)
 }
 function place(i){
  if(s.ride)return '请先完成渡江'
  const [name,p]=sites[i]
  s.follow=-1;s.player=[...p,geo.floor(...p)];s.path=null;s.moving=false
  s.bearing=[6,8,9,10,5].includes(i)?Math.PI/2:i===7?-Math.PI/2:0
  const court=courts.places.find(o=>o.title.site===i)
  if(court)s.bearing=court.angle
  s.yaw=s.bearing+Math.PI;s.pitch=court?.12:.42;s.zoom=court?.184:.268
  if(i===4||i===9||i===10){s.pitch=.13;s.zoom=i===9?.342:.54}
  if(i>=54){
   const {bearing}=forks[i-54]
   Object.assign(s,{bearing,pitch:.27,zoom:.44,yaw:bearing+Math.PI})
  }else if(i>=51){
   const [bearing,pitch,zoom]=[[1.58,.23,.41],[.08,.16,.399],[-1.72,.24,.32]][i-51]
   Object.assign(s,{bearing,pitch,zoom,yaw:bearing+Math.PI})
  }else if(i>=46){s.bearing=i===46?-1.98:-1.3;s.yaw=s.bearing+Math.PI;s.pitch=.27;s.zoom=.56}
  if(i===14){s.bearing=0;s.pitch=.33;s.zoom=.48;s.yaw=Math.PI}
  if(i===39){s.pitch=.41;s.zoom=.61;s.bearing=-.41}
  if(i>=41&&i<=43){s.pitch=.19;s.zoom=.216}
  const stop=named.find(v=>v.name===name)
  if(byBank(p)>=0){s.bearing=i===36?-1.31:1.31;s.pitch=.36;s.zoom=.56}
  if(stop){
   const [bearing,pitch,zoom]=stop.view||[-1.88,.59,.63]
   s.bearing=bearing;s.yaw=bearing+Math.PI;s.pitch=pitch;s.zoom=zoom
  }
  update()
  return name
 }
 function service(){return host(s,advance)||field(s)||tradeAt(s)}
 function act(){
  if(s.follow>=0){s.follow=-1;return '回到旅人'}
  if(s.ride){advance(s.ride.land-s.t);return '已靠岸'}
  const bank=byBank(s.player)
  if(bank>=0){
   const r=sailing(s.t,bank,s.stop)
   if(!r)return s.stop?'今日停航':'末班已过，明早再来'
   s.ride=r;s.path=null;s.paused=false;advance(r.leave-s.t)
   return '浏阳河 · '+bell(r.leave)+' 开船，十分钟靠岸'
  }
  const side=dist(s.player,east)<1.8?0:dist(s.player,west)<1.8?1:-1
  if(side>=0){
   const r=ticket(s.t,side,s.stop)
   if(!r)return s.stop?'今日停航，次日复航':'末班已过，可在渡口休息到明早'
   s.ride=r;if(r.slot===0)s.book.push(r.leave);s.paused=false;s.path=null
   advance(Math.max(0,r.leave-4-s.t))
   return bell(r.leave)+' 发船 · 已预留两段船位'
  }
  const job=service()
  if(job)return job.apply()
  const i=nearest()
  if(i){
   const a=poses[i.i].activity
   const quote=i.quote?i.quote:i.job==='肉贩'?'案上还剩'+goods(s.t).market+'份，饭庄拿走了'+goods(s.t).kitchen+'份。':i.gate!=null?'卯时开，戌时闭。请从门洞正中走。':i.kind==='漕运'?'今日已有'+grain(s.t).store+'袋入栈。':i.rider!=null?'去河西要在橘子洲换船，别误了末班。':'我正忙着'+a+'，晚些还要回家。'
   return i.name+' · '+quote
  }
  const v=vicinity(s.player)
  if(v)return v.note
  return '靠近居民交谈，或在文津、道岸搭船'
 }
 function walk(dt,x,z,run){
  if(s.follow>=0||s.ride)return
  const p=s.player
  s.moving=false
  if(x||z){
   s.path=null
   const d=dt*((courts.at(p)?.inside||inRoom(p,.22)) ? .39 : 1)*(run?6.5:3.26)/Math.max(1,Math.hypot(x,z)),c=Math.cos(s.bearing),v=Math.sin(s.bearing)
   const dx=d*(x*c+z*v),dz=d*(-x*v+z*c)
   const gate=gates.find(g=>inDoor(s.player,g))
   s.player=geo.move(p,dx,dz,gate?gateState(gate,s.t,s.player,s.hold)==='闭':s.t<360||s.t>=1140)
   s.yaw=Math.atan2(dx,dz)
  }else if(s.path){
   const view=s.path.garden?limit(1-dist(p,aiwan)/3.3,0,1):0
   s.travel=Math.min(s.path.length,s.travel+dt*(2.9-1.86*view))
   const q=s.path.at(s.travel/s.path.length)
   s.player=q.p.slice(0,3);s.yaw=q.yaw
   const turn=q.yaw+Math.PI
   const aim=turn-Math.atan2(Math.sin(turn),Math.cos(turn))*view
   s.bearing+=Math.atan2(Math.sin(aim-s.bearing),Math.cos(aim-s.bearing))*Math.min(1,dt*6)
   if(s.travel>=s.path.length)s.path=null
  }
  const len=dist(p,s.player)
  s.moving=len>.0001;s.phase+=len*13
  if(s.paused&&s.moving)update()
 }
 function trail(down,crest=false){
  if(s.ride)return '请先靠岸'
  const nodes=(crest?geo.ascent:geo.hill).map(p=>p.slice(0,3))
  if(down&&dist(s.player,geo.ascent.at(-1))<2)nodes.push(...geo.ascent.slice(1))
  if(down)nodes.reverse()
  if(!crest){
   // Continue from the current bend when the player stopped to explore.
   let start=0,near=.8
   for(let i=0;i<nodes.length-1;i++){
    const d=dist(s.player,nodes[i])
    if(d<near){near=d;start=i}
   }
   if(start&&dist(s.player,nodes.at(-1))>.82)nodes.splice(0,start)
   else if(!down&&dist(s.player,sites[9][1])<.7){
    const [x,z]=sites[9][1],[u,v]=nodes[0]
    for(let i=9;i>=0;i--){
     const a=x+(u-x)*i/10,b=z+(v-z)*i/10
     nodes.unshift([a,b,geo.floor(a,b)])
    }
   }
  }
  s.path=line(nodes);s.travel=0;s.player=nodes[0];s.follow=-1;s.bearing=down?Math.PI:0;s.zoom=crest?.261:.358;s.pitch=crest?.31:.297
  s.path.garden=!crest
  if(crest)return '麓山寺至岳麓山顶 · 推动方向可接管'
  return down?'下山 · 推动方向可接管':'清风峡 → 爱晚亭 → 半山观景台 → 麓山寺 · 推动方向可接管'
 }
 function save(){const {path,...rest}=s;return JSON.stringify({v:1,state:rest})}
 function load(txt){
  const data=JSON.parse(txt),a=data?.state
  if(data?.v!==1||!a||!Number.isFinite(a.t)||a.t<0||a.t>=1440||!Array.isArray(a.player)||a.player.length!==3||!a.player.every(Number.isFinite)||!Array.isArray(a.book)||!Number.isInteger(a.follow)||a.follow>=people.length||a.follow< -1)throw Error('存档不兼容')
  if(rimDistance(...a.player)<=0||!Number.isInteger(a.day)||a.day<1||
   ![a.zoom,a.pitch,a.bearing,a.yaw].every(Number.isFinite)||![.5,2,8,30,90].includes(a.rate)||
   (a.ride&&![0,1].includes(a.ride.side))||!a.hold||!validRoom(a))throw Error('存档坐标无效')
  if(a.ride?.river){
   const r=sailing(a.ride.leave,a.ride.side,a.stop)
   if(!r||a.ride.leave!==r.leave||a.ride.land!==r.land||a.t<r.leave||a.t>=r.land)throw Error('渡船班次无效')
  }
  restore(a)
 }
 restore()
 return {people,sim,courts,service,place,walk,act,trail,seek,save,load,restore,update,advance,nearest,get s(){return s},get poses(){return poses}}
}
