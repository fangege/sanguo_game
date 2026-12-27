import {byways} from './byways.js'
import {ridgeways} from './ridgeways.js'
import {links,streets} from './links.js'
import {roads,banks} from './county.js'
import {legs} from './ferry.js'
import {dist} from './walk.js'
import {sites,east,west} from './life.js'
import {villages} from './villages.js'

// Vertices shared by the road centre lines. Only two explicitly identified
// edges permit a boat transfer. Nearby parallel roads never snap together.
export function network(geo){
 const nodes=new Map(),edges=[]
 function vertex(p){
  const key=p.slice(0,2).map(x=>x.toFixed(5)).join(',')
  if(!nodes.has(key))nodes.set(key,{p:p.slice(0,2),links:[]})
  return nodes.get(key)
 }
 const stops=sites.map(([,p])=>vertex(p))
 function road(line,boat=false){
  let a
  for(const p of line){
   const b=stops.find(o=>dist(o.p,p)<.001)||vertex(p)
   if(a&&a!==b){
    const len=dist(a.p,b.p)
    a.links.push({next:b,len,boat});b.links.push({next:a,len,boat})
    edges.push({a,b,boat})
   }
   a=b
  }
 }
 for(const ps of [...links,...streets,...roads,legs[1],legs[2],geo.hill,...ridgeways,...byways])road(ps)
 for(const [i,v] of villages.entries())road([[v.x,v.z],sites[25+i][1]])
 road([east,west],true);road(banks,true)

 // Work back from the selected destination once. Re-project the player
 // onto the nearest segment on opening the map, even halfway up the pass.
 let tree
 function route(p,id){
  const goal=stops[id]
  if(!goal)return []
  if(tree?.goal!==goal)tree={goal,cost:new Map([[goal,0]]),via:new Map(),queue:new Set([goal])}
  const {cost,via,queue}=tree
  while(queue.size){
   let u
   for(const v of queue)if(!u||cost.get(v)<cost.get(u))u=v
   queue.delete(u)
   for(const {next,len,boat} of u.links){
    const d=cost.get(u)+len
    if(d>=(cost.get(next)??Infinity))continue
    cost.set(next,d);via.set(next,{next:u,boat});queue.add(next)
   }
  }
  let best=Infinity,start,q
  for(const {a,b,boat} of edges){
   if(boat)continue
   const x=b.p[0]-a.p[0],z=b.p[1]-a.p[1]
   const f=Math.min(1,Math.max(0,((p[0]-a.p[0])*x+(p[1]-a.p[1])*z)/(x*x+z*z)))
   const here=[a.p[0]+x*f,a.p[1]+z*f],d=dist(p,here)
   if(d>=best)continue
   best=d;q=here;start=cost.get(a)+dist(a.p,q)<cost.get(b)+dist(b.p,q)?a:b
  }
  const itinerary=[{a:q,b:start.p,boat:false}]
  for(let u=start;u!==goal;){
   const step=via.get(u)
   if(!step)return []
   itinerary.push({a:u.p,b:step.next.p,boat:step.boat})
   u=step.next
  }
  return itinerary
 }
 return {edges,stops,route}
}

// Use the next visible bend, not the straight bearing through the hillside.
// The connector from an off-road position must first get back to the path.
export function nextStep(p,steps){
 if(!steps.length)return
 let q=steps[0].a
 if(dist(p,q)>.76)return q
 let remaining=.93
 for(const {a,b,boat} of steps){
  const n=dist(a,b)
  if(boat)return dist(p,a)<1.2?b:a
  if(n<.00001)continue
  if(remaining<n)return a.map((v,i)=>v+(b[i]-v)*remaining/n)
  remaining-=n
  q=b
 }
 return q
}
