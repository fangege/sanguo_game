import assert from 'node:assert/strict'
import {dist} from '../../src/walk.js'
import {creek,aiwan,outings,water} from '../../src/gorge.js'
import {sites} from '../../src/life.js'

export function inspectGorge(day,geo){
 const save=day.save(),hill=geo.hill
 let last=0
 for(const [i,[name,p]] of outings.entries()){
  assert.deepEqual(sites[51+i],[name,p])
  const index=hill.findIndex(q=>dist(p,q)<.00001)
  assert(index>last);last=index
  day.place(51+i)
  const old=JSON.parse(day.save())
  old.state.player[2]-=.35
  day.load(JSON.stringify(old))
  assert.equal(day.s.player[2],geo.floor(...p))
  for(const down of [true,false]){
   day.place(51+i);day.trail(down)
   assert(dist(day.s.player,p)<.01)
   day.walk(.1,0,0,false);day.walk(.02,1,0,false)
   assert(!day.s.path)
  }
 }
 assert(geo.base(...creek)<water(creek[1])&&geo.floor(...creek)>water(creek[1])+.04)
 assert(geo.blocked(creek[0],creek[1]+.53))
 const a=[...aiwan,geo.floor(...aiwan)],inside=geo.move(a,0,-1.27,false)
 assert(Math.abs(inside[1]-616.93)<.001&&Math.abs(inside[2]-.853)<.004)
 assert(dist(geo.move(inside,0,1.27,false),a)<.001)
 assert(geo.blocked(450.65+.068/.08182,616.93+.068/.08312))
 day.place(9);day.trail(false)
 assert(dist(day.s.player,sites[9][1])<.01)
 let n=0
 for(let j=0;j<3500&&day.s.path;j++){
  day.walk(1/40,0,0,false)
  const p=day.s.player
  assert(Math.abs(geo.floor(...p)-p[2])<.008,'floating on approach '+p)
  if(n<3&&dist(outings[n][1],p)<.06)n++
 }
 assert(n===3&&!day.s.path&&dist(day.s.player,sites[10][1])<.01)
 for(const o of day.people.filter(o=>o.job==='麓山香客')){
  const path=o.events.find(e=>e.activity==='拾级上山')
  const seen=new Set()
  for(let t=path.begin;t<path.end;t+=.04){
   const p=path.at(t).p
   outings.forEach(([,q],k)=>{if(dist(p,q)<.07)seen.add(k)})
  }
  assert.equal(seen.size,3)
 }
 day.load(save)
 console.log('PASS bridge, pavilion, rest, saves, auto from academy, resume, manual control and pilgrims')
}
