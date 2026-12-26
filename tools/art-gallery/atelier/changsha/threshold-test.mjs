import {doors,findDoor,enter,floorPlan,validRoom} from '../../src/thresholds.js'
import {sites} from '../../src/life.js'
import assert from 'node:assert/strict'
export function inspectDoors(day){
 const original=day.save()
 for(const door of doors){
  const plan=floorPlan(door.id)
  day.place(door.site)
  const s=day.s,back=[...s.player]
  assert.equal(findDoor(s),door)
  assert(!findDoor({...s,follow:0}))
  assert(!findDoor({...s,ride:{}}))
  assert(!findDoor({...s,path:{}}))
  assert(!findDoor({...s,player:[s.player[0]+2,s.player[1]]}))
  enter(s);assert(validRoom(s))
  const a=s.room
  function go(x,z){
   const dx=x-a.x,dz=z-a.z,n=Math.ceil(Math.hypot(dx,dz)/.14)
   for(let i=0;i<n;i++)plan.move(a,1/20,dx/n/.145,dz/n/.145,false)
   assert(Math.hypot(a.x-x,a.z-z)<.001,door.name+' '+a.x+','+a.z)
  }
  if(plan.tomb){
   go(0,1.58);go(2.94,1.58);go(2.94,-5.52);go(0,-5.52)
   assert(plan.nearby(a).title.includes('北边箱'))
   go(-2.87,-5.52);go(-2.87,1.56);go(0,1.56)
  }else{
   if(door.id==='temple'){go(-1.35,.2);go(0,.2)}
   go(0,-6.14)
  }
  assert(plan.nearby(a))
  assert(validRoom(s))
  day.load(day.save())
  assert.deepEqual(day.s.player,back)
  assert.deepEqual(day.s.room,a)
  const invalid=JSON.parse(day.save())
  invalid.state.room.z=-100
  assert.throws(()=>day.load(JSON.stringify(invalid)))
  assert.equal(day.s.room.id,door.id)
  plan.move(a,1,0,-1,true)
  assert(plan.clear(a.x,a.z))
  assert(a.z>(plan.tomb?1:-7))
  delete day.s.room
  assert.equal(findDoor(day.s),door)
  console.log('PASS',sites[door.site][0],plan.notes.length,'markers / walking / collisions / save / return')
 }
 day.load(original)
}
