import {villages} from './villages.js'
import {tradeAt} from './fair.js'
// Same reference point for the structural frame, furniture, door approach
// and player hull. Local +Z points outward, even for the south row.
export const rooms=[
 {x:677,z:569,name:'农舍',town:'东郊集',f:1},
 {x:683,z:569,name:'杂货铺',town:'东郊集',f:1},
 {x:689,z:569,name:'客栈',town:'东郊集',f:1},
 ...villages.filter(v=>v.shed).map(v=>({x:v.x+v.flip*2.02,z:v.z+4.59,name:'农舍',town:v.name,f:-1}))
]
const plan={
 农舍:[[113,-.92,-.53,.39,.29,.45],[118,.99,-.67,.35,.33,.24],[121,1,.46,.38,.26,.25],[115,-1,.49,.32,.32,.19]],
 杂货铺:[[116,-.83,-1,.46,.47,.21],[117,.75,-1,.45,.5,.21],[122,0,-.52,.47,.65,.25],[121,1.05,.41,.42,.27,.25],[98,-1,.35,.39,.28,.28]],
 客栈:[[113,-.92,-.53,.39,.29,.45],[119,-.76,-1.05,.39,.47,.15],[114,.95,-.46,.46,.4,.27],[115,.94,.13,.36,.38,.21],[118,1,.84,.34,.31,.23]]
}
export const entrances=rooms.slice(0,3).map(r=>[r.town+' · '+r.name,[r.x,r.z+2.35]])
export function inRoom([x,z],extra=0){
 return rooms.find(r=>Math.abs(x-r.x)<1.52&&Math.abs(z-r.z)<1.26+extra)
}
export function collide(obstacle){
 for(const {x,z,f,name} of rooms){
  for(const a of [-1,1]){
   obstacle(x+a*1.52,z,.13,1.42,0)
   obstacle(x+a*1.02,z+1.26*f,.62,.135,0)
  }
  obstacle(x,z-1.26*f,1.62,.13,0)
  for(const [,u,v,,w,d] of plan[name])obstacle(x+f*u,z+f*v,w+.09,d+.08,0)
 }
}
export function buildRooms({base,box,trade}){
 for(const {x,z,f,name} of rooms){
  const y=base(x,z),timber=0x5c3321,brick=0x6a6865,white=0xe6d6ad
  const b=(u,v,h,w,d,t,c)=>box(x+u*f,z+v*f,y+h*.082,w,t,d,c)
  b(0,0,.019,3.15,2.64,.038,brick)
  for(let i=0;i<16;i++)b(i*.187-.7*2,0,.044,.18,2.49,.018,i%3===0?0x9d6943:0x98603c)
  b(0,-1.26,.78,3.11,.1,1.56,white)
  for(const s of [-1,1]){
   b(s*1.52,0,.78,.1,2.6,1.56,white)
   b(s*1.02,1.26,.78,1.04,.1,1.56,white)
   for(const a of [-1,1]){
    b(s*1.52,a*1.26,.805,.14,.16,1.61,timber)
    b(s*1.52,a*1.26,.1,.2,.2,.2,brick)
    b(s*.495,a>0?1.26:-1.22,.796,.11,.14,1.592,timber)
   }
   for(const t of [.18,1.37,1.56]){
    b(s*1.52,0,t,.15,2.74,.092,timber)
    if(t>.18)b(0,s*1.26,t,3.26,.16,.092,timber)
   }
   b(1.02*s,1.26,.78,.784,.17,.74,0x38211a)
   b(1.02*s,1.26,.78,.704,.18,.65,0xe5b873)
   for(let j=-2;j<=2;j++)b(1.02*s+j*.127,1.26,.78,.023,.206,.65,timber)
   for(let j=-1;j<=1;j++)b(1.02*s,1.26,.78+j*.156,.776,.206,.028,timber)
   b(.75*s,1.56,1.4,.046,.048,.42,timber)
   b(.75*s,1.56,1.13,.185,.186,.265,0xb33119)
   for(const t of [.98,1.28])b(.75*s,1.56,t,.159,.16,.041,0xe5b44e)
   for(let k=0;k<16;k++){
    const v=s*(k+.5)*.11,h=2.19-.047*k+.0011*k*k
    b(0,v,h,3.72,.133,.085,[0x46474a,0x535553,0x3e4444][k%3])
    b(s*1.5,v*.69,1.55+(h-1.55)*.5,.1,.11,h-1.55,timber)
    if(k%2===0)b(0,v,h+.04,3.81,.033,.044,0x73716a)
   }
  }
  b(0,0,2.267,3.99,.148,.137,0x35383b)
  for(const [id,u,v,scale] of plan[name])trade(id,x+f*u,z+f*v,(f<0?Math.PI:0)+(id===113?Math.PI/2:0),scale,y+.0044)
  trade(120,x+.95*f,z-.47*f,0,.38,y+(name==='客栈'?.035:name==='农舍'?.028:.005))
 }
}
export function host(s,advance){
 const r=inRoom(s.player)
 if(!r)return
 if(r.name==='杂货铺')return tradeAt(s,true)
 const bed=r.name==='客栈'
 return {title:r.town+' · '+r.name,label:bed?'住店':'歇脚',hint:bed?'住一晚 4 文 · 明早六时起身':'歇一小时 · 原门返回',apply(){
  if(!bed){advance(60);return '喝过一碗茶，休息了一小时'}
  if(s.farm.money<4)return '住店需 4 文，钱不够'
  s.farm.money-=4;advance(1800-s.t);return '天亮了 · 住宿花去 4 文'
 }}
}
