import assert from 'node:assert/strict'
import {villages,lanes,vicinity} from '../../src/villages.js'
import {dist} from '../../src/walk.js'
import {daily} from '../../src/life.js'
export function inspectSettlements(d,geo){
 let ticks=0,steps=0
 const failed=[]
 for(const [i,v] of villages.entries()){
  d.place(i+25)
  assert.equal(vicinity(d.s.player),v)
  const people=d.people.filter(o=>o.village===v.name)
  assert.equal(people.length,4)
  for(const person of people){
   assert(daily(person,529).activity===person.events[1].activity)
   assert(daily(person,750).inside&&daily(person,1200).inside)
   const job=daily(person,529).p
   d.s.player=[...job];d.update()
   assert(d.act().includes(person.quote),person.job)
   for(let t=350;t<1150;t+=.25){
    const p=daily(person,t).p
    if(geo.floor(...p)==null){failed.push([person.job,t,p]);break}
    ticks++
   }
  }
  for(const ps of lanes.slice(i*2,i*2+2))for(const route of [ps,[...ps].reverse()]){
   let p=[...route[0],geo.floor(...route[0])]
   for(const end of route.slice(1)){
    const n=Math.ceil(dist(p,end)/.08),dx=(end[0]-p[0])/n,dz=(end[1]-p[1])/n
    for(let k=0;k<n;k++){p=geo.move(p,dx,dz,false);steps++}
    if(!(dist(p,end)<.01)){failed.push([v.name,p,end]);break}
   }
  }
 }
 d.restore()
 if(failed.length)console.log(JSON.stringify(failed))
 assert.equal(failed.length,0)
 console.log('PASS 12 households / conversations /',ticks,'route samples /',steps,'two-way lane steps')
}
