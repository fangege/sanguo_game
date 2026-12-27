import {forks} from '../../src/byways.js'
import assert from 'node:assert/strict'
import {network} from '../../src/itineraries.js'
import {sites} from '../../src/life.js'
import {dist} from '../../src/walk.js'
import {rimDistance} from '../../src/marches.js'

export function inspectRoads(day,geo){
 const {stops,edges,route}=network(geo)
 let steps=0,walks=0
 const dry=p=>assert(!geo.afloat(...p)&&Number.isFinite(p[2]),'bad footpath '+p)
 for(const {a,b,boat} of edges){
  if(boat)continue
  for(const [from,to] of [[a.p,b.p],[b.p,a.p]]){
   let p=[...from,geo.floor(...from)]
   dry(p)
   const n=Math.ceil(dist(p,to)/.04)
   for(let i=0;i<n;i++){
    p=geo.move(p,(to[0]-from[0])/n,(to[1]-from[1])/n,false)
    dry(p);steps++
   }
   assert(dist(p,to)<.00001,'blocked '+from+' to '+to+' near '+p)
  }
 }
 for(const a of stops)for(const [i,b] of stops.entries()){
  if(a===b)continue
  const legs=route(a.p,i)
  assert(legs.length&&dist(legs[0].a,a.p)<.00001&&dist(legs.at(-1).b,b.p)<.00001,'unlinked '+sites[i][0])
  for(let j=1;j<legs.length;j++)assert(dist(legs[j-1].b,legs[j].a)<.00001)
  walks++
 }
 console.log('PASS',stops.length,'locations,',walks,'ordered routes,',steps,'two-way dry road steps,',edges.filter(e=>e.boat).length,'ferry links')
 // Use player input, no teleporting en route and no simulated crossing.
 day.restore();day.place(0);day.seek(600);day.s.paused=false;day.s.bearing=0
 const visited=new Set()
 for(const {a,b,boat} of route(day.s.player,45)){
  assert(!boat&&dist(day.s.player,a)<.0001)
  const n=Math.ceil(dist(a,b)/.09)
  for(let i=0;i<n;i++){
   day.walk(1/30,(b[0]-a[0])*30/(3.26*n),(b[1]-a[1])*30/(3.26*n),false)
   dry(day.s.player)
  }
  assert(dist(day.s.player,b)<.0001,'stalled '+day.s.player+' toward '+b)
  for(const [name,p] of sites)if(dist(p,b)<.001)visited.add(name)
 }
 for(const name of ['开福寺','新河泊湾','捞刀河村','捞刀河北岸'])assert(visited.has(name))
 const saved=day.save();day.restore();day.load(saved);assert(dist(day.s.player,sites[45][1])<.001)
 console.log('PASS continuous controls',Array.from(visited).join(' → '),'and northern save')
 // Cross the main channel without a ferry, away from buildings and bridges.
 let p=[480,315,geo.floor(480,315)],wet=false
 for(let i=0;i<1400;i++){p=geo.move(p,.1,0,false);wet||=geo.afloat(...p)}
 assert(wet&&!geo.afloat(...p)&&dist(p,[620,315])<.001)
 for(let i=0;i<1400;i++)p=geo.move(p,-.1,0,false)
 assert(!geo.afloat(...p)&&dist(p,[480,315])<.001)
 let count=0
 for(let x=3;x<1150;x+=3)for(let z=3;z<1078;z+=3){
  if(x>=419&&x<=935&&z>=408&&z<=705)continue
  if(x>=591&&x<=607&&z>=230&&z<=286)continue
  assert(rimDistance(x,z)>0)
  if(!Number.isFinite(geo.floor(x,z))){
   // The only new solids in formerly open country are the six stops.
   const f=forks.find(f=>dist(f.p,[x,z])<4)
   assert(f&&geo.blocked(x,z)&&Number.isFinite(geo.floor(...f.p)),[x,z].join(','))
  }
  count++
 }
 console.log('PASS open water round trip onto land and',count,'outer terrain probes')
 day.restore()
}
