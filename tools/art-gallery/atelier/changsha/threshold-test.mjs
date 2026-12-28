import {inspectFoundations} from './foundation-test.mjs'
import {doors,findDoor,enter} from '../../src/thresholds.js'
import {dist} from '../../src/walk.js'
import {rimDistance} from '../../src/marches.js'
import assert from 'node:assert/strict'
export function inspectDoors(day,geo){
 const save=day.save()
 for(const door of doors){
  day.place(door.site)
  const place=day.courts.places.find(o=>o.title===door)
  inspectFoundations(place,geo)
  const back=day.s.player.slice()
  assert.equal(findDoor(day.s),door)
  if(place.portal){
   for(let j=0;j<24;j++)day.walk(.08,0,-1,true)
   const here=place.local(...day.s.player)
   assert(here.z>12.73&&here.z<13.1,door.name)
   assert.equal(findDoor(day.s),door)
   enter(day.s);day.load(day.save())
   assert(!day.s.room&&dist(day.s.player,back)<.001)
   for(const z of [12,7,-5]){
    day.s.player=[...place.map(0,z),place.height(z)]
    day.load(day.save())
    assert(dist(day.s.player,back)<.001)
   }
   console.log('PASS',door.name,'closed threshold and old saves restored outside')
   continue
  }
  const checkpoints=[]
  function go(x,z){
   const dest=place.map(x,z)
   const pos=day.s.player,p=geo.move(pos,dest[0]-pos[0],dest[1]-pos[1],true)
   assert(dist(p,dest)<.001,door.name+' '+[x,z]+': '+JSON.stringify([place.local(...p),p,dest]))
   assert(Math.abs(p[2]-place.height(z))<.00005)
   day.s.player=p;checkpoints.push([x,z])
  }
  go(0,15);go(0,12.2)
  assert(day.courts.at(day.s.player).inside)
  go(0,7.9)
  go(0,-6.14)
  assert(place.plan.nearby(place.local(...day.s.player)))
  const expected=day.s.player.slice()
  day.load(day.save());assert.deepEqual(day.s.player,expected)
  const blocked=geo.move(expected,-Math.sin(place.angle)*4,-Math.cos(place.angle)*4,false)
  assert(dist(expected,blocked)<.8)
  for(const [x,z] of checkpoints.slice(0,-1).reverse())go(x,z)
  assert(dist(day.s.player,back)<.001)
  enter(day.s)
  const migrated=place.map(day.s.room.x,day.s.room.z)
  day.load(day.save());assert(!day.s.room);assert(dist(day.s.player,migrated)<.001)
  console.log('PASS',door.name,'continuous walking both ways / collision / saves and 1.32 migration')
 }
 day.place(14)
 const approach=day.s.player.slice()
 assert(!findDoor(day.s))
 day.s.room={id:'tomb',x:0,z:1}
 day.load(day.save())
 assert(!day.s.room);assert.deepEqual(day.s.player,approach)
 day.s.player=[752,501,approach[2]-.09]
 day.load(day.save());assert.deepEqual(day.s.player,approach)
 const near=[752,505.6,geo.floor(752,505.6)]
 assert(Number.isFinite(near[2]))
 day.s.player=near.slice()
 day.load(day.save());assert.deepEqual(day.s.player,near)
 console.log('PASS 马王堆 old room, buried positions and nearby surface save')
 let tests=0
 for(const [x,z,u,v,dx,dz] of [[0,0,1152,0,0,1],[1152,0,1152,1080,-1,0],[1152,1080,0,1080,0,-1],[0,1080,0,0,1,0]]){
  let walks=0
  for(let i=0;i<=200;i++){
   const a=x+(u-x)*i/200,b=z+(v-z)*i/200
   assert.equal(geo.floor(a,b),undefined);tests++
   const start=[a+4*dx,b+4*dz],h=geo.floor(...start)
   if(h==null)continue
   const p=geo.move([...start,h],-6*dx,-6*dz,false)
   assert(rimDistance(...p)>0);walks++
  }
  assert(walks>0)
 }
 console.log('PASS',tests,'boundary samples and four outward movement sweeps')
 day.load(save)
}
