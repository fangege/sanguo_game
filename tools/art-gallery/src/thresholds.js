// Portals use the public approach points, in the same survey grid as walking.
import {sites} from './life.js'
import {dist,limit} from './walk.js'
export const doors=[
 {id:'temple',site:4,name:'开福寺',zone:'大雄宝殿',intro:'循香炉旁的石径，登阶入殿'},
 {id:'school',site:9,name:'岳麓书院',zone:'讲堂',intro:'穿过枫庭，进讲堂看书案'},
 {id:'office',site:2,name:'衙门',zone:'巡抚署大堂',intro:'堂前有鸣冤鼓，堂内设公案'},
 {id:'tomb',site:14,name:'马王堆地宫',zone:'木椁室',intro:'沿墓道下行，绕行棺室看边箱'}
]
export const findDoor=s=>s.follow<0&&!s.ride&&!s.path&&doors.find(d=>dist(s.player,sites[d.site][1])<=1.65)
export function enter(s){
 const door=findDoor(s)
 if(!door)return
 s.room={id:door.id,x:door.id==='temple'?-1.35:0,z:7.6,yaw:Math.PI,bearing:0,pitch:door.id==='tomb'?.27:.082,zoom:5.25,phase:0}
 s.moving=false
}
export function floorPlan(id){
 const tomb=id==='tomb',barriers=[],notes=[]
 const block=(x,z,w,d,h=4)=>barriers.push({x,z,w,d,h})
 const note=(x,z,title,info)=>notes.push({x,z,title,info})
 if(tomb){
  block(0,-1.7,3.55,5.1,1.8)
  for(const s of [-1,1]){
   block(s*5.25,-1.7,1.86,8.35,1.2)
  }
  // The near chest is split in two for the passage.
  block(0,-6.93,8,1.18,1.05)
  for(const s of [-1,1])block(s*3,3.53,2,1.18,1.05)
  note(0,1.47,'彩绘漆棺','层层套棺安放于中央。沿两侧通道，可绕到北边箱。')
  note(-3.9,-1.7,'西边箱 · 漆器','黑漆与朱纹相间，杯、盘与食器分置于木格之内。')
  note(3.9,-1.7,'东边箱 · 陶器','陶罐成列，保留着汉代生活器用的形制。')
  note(0,-5.7,'北边箱 · 竹笥','中央棺室四周分设边箱。为便于步行，此处放宽了间距。')
 }else{
  for(const s of [-1,1]){
   block(s*8.92,2.1,2.4,18)
   block(s*6.66,-6.66,.35,7)
   for(const x of [2.28,6.52])block(s*x,-3.38,.44,.44)
   block(s*4.97,-3.38,3.2,.26)
   block(s*6,4.4,2.86,4.2,1.4)
   if(id==='school')for(const z of [-5.4,-7.35])block(3.6*s,z,3.7,1.45,1.5)
   if(id==='office'){block(3.42*s,1.65,1.28,1.38,2);block(1.76*s,-4.17,.54,.53,2.6)}
  }
  block(0,-8.25,4.56,2,3.7)
  if(id==='temple'){
   block(0,2.45,1.72,1.45,2)
   for(const s of [-1,1]){block(3.25*s,-1,.86,.86,2);block(s*3.55,-6.5,.9,.9,2)}
   note(0,3.46,'铜香炉','炉后是大雄宝殿。沿两侧绕行，拾级入殿。')
   note(0,-6.43,'大雄宝殿','殿中安奉金身坐像，两旁供灯长明。')
  }else if(id==='school'){
   note(-3.5,-4.65,'书案','左侧是学子的读书席，案上备有简册和笔砚。')
   note(0,-6.43,'讲堂','讲席居中，学子分坐两旁。抬头可见「学达性天」匾额。')
  }else{
   note(-3.42,2.12,'鸣冤鼓','鼓设于堂前，鼓面蒙皮，以铜钉固定。')
   note(0,-6.43,'公案','两侧列肃静与回避牌，公案上摆着签筒、案卷与印匣。')
  }
 }
 function clear(x,z,r=.29){
  if(tomb?(z>8.8||z< -7.43||Math.abs(x)>(z>4.4?1.53:5.96)):(z>9.6||z< -9.34||Math.abs(x)>(z< -2?6.28:7.25)))return false
  return !barriers.some(b=>Math.abs(x-b.x)<b.w/2+r&&Math.abs(z-b.z)<b.d/2+r)
 }
 const height=z=>tomb?limit((z-4.45)*.34,0,1.48):limit((-z-1.6)*.37,0,.62)
 function move(a,dt,x,z,run){
  const c=Math.cos(a.bearing),s=Math.sin(a.bearing),d=dt*(run?5.8:2.9)/Math.max(1,Math.hypot(x,z))
  const dx=(x*c+z*s)*d,dz=(z*c-x*s)*d,n=Math.ceil(Math.hypot(dx,dz)/.09)
  const ox=a.x,oz=a.z
  for(let i=0;i<n;i++){
   if(clear(a.x+dx/n,a.z))a.x+=dx/n
   if(clear(a.x,a.z+dz/n))a.z+=dz/n
  }
  const len=Math.hypot(a.x-ox,a.z-oz)
  a.moving=len>1e-5
  if(a.moving){a.yaw=Math.atan2(dx,dz);a.phase+=len*3.6}
 }
 return {id,tomb,barriers,notes,clear,height,move,
  nearby:a=>notes.find(n=>Math.hypot(n.x-a.x,n.z-a.z)<1.86)}
}
export function validRoom(s){
 const a=s.room
 return a==null||(!s.ride&&s.follow===-1&&findDoor(s)?.id===a.id&&typeof a.id==='string'&&
  [a.x,a.z,a.pitch,a.bearing,a.yaw,a.zoom,a.phase].every(Number.isFinite)&&a.zoom>=2.6&&a.zoom<=7.5&&a.pitch>=.04&&a.pitch<=.8&&floorPlan(a.id).clear(a.x,a.z))
}
