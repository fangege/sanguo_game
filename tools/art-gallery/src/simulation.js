import {daily} from './life.js'
import {dist} from './walk.js'

// Use the same clock, routes and IDs for every tier. The second sample is only
// used within a walking leg. Never interpolate a boarding, stop or home change.
export function tier(d){
 return d<15?0:d<42?1:d<116?2:3
}
export function simulation(people){
 const cache=[],counts=[0,0,0,0]
 let reads=0,last=-1,rate
 function sample(o,t,s){reads++;return daily(o,t,s)}
 function compute(s,live=false){
  const t=s.t
  if(!live||t<last||t-last>3||rate!==s.rate)cache.length=0
  last=t;rate=s.rate
  const tracked=people[s.follow],watch=tracked&&sample(tracked,t,s),focus=watch?.p||s.player
  counts.fill(0);reads=tracked?1:0
  return people.map(o=>{
   let rec=cache[o.i]
   const old=rec?.pose
   const level=o===tracked||!old?0:tier(dist(focus,old.p))
   if(!rec||level<rec.level||t>=rec.end||level===0){
    const pose=o===tracked?watch:sample(o,t,s)
    const next=o===tracked?0:tier(dist(focus,pose.p))
    // Use real-time budgets, capped in game minutes at high clock rates.
    let span=Math.min([0,.36,1.3,2.4][next],[0,.12,.43,1.1][next]*s.rate)
    if(o.gate!=null||o.freight!=null||o.rider!=null||o.job==='渡工')span=Math.min(span,.12)
    let end=Math.min(t+span,1440)
    for(const ev of o.events)for(const edge of [ev.begin,ev.end])if(edge>t&&edge<end)end=edge
    const future=next>0&&next<3&&pose.walk&&end>t&&end<1440?sample(o,end,s):null
    rec=cache[o.i]={pose,level:next,t,end,to:future?.walk&&future.activity===pose.activity&&future.p.length===pose.p.length&&dist(pose.p,future.p)<3?future.p:null}
   }
   counts[rec.level]++
   const a=rec.pose
   if(rec.to&&t>rec.t){
    const f=(t-rec.t)/(rec.end-rec.t)
    return {...a,p:a.p.map((v,j)=>v+(rec.to[j]-v)*f)}
   }
   return {...a}
  })
 }
 return {compute,counts,get reads(){return reads}}
}
