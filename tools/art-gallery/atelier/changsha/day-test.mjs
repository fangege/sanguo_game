import {inspectRidges} from './ridge-test.mjs'
import {inspectRoute} from './route-test.mjs'
import {readFileSync as read} from 'node:fs'
import assert from 'node:assert/strict'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {buildWalls,eras} from '../../src/linxiang.js'
import {streetField} from '../../src/paving.js'
import {cityAssets,visits} from '../../src/changsha.js'
// Geometry-only harness. The actual texture is checked by smoke.cjs with WebGL.
globalThis.document={createElement:()=>({getContext:()=>new Proxy({},{get:(target,k)=>target[k]||(()=>{})})})}
const [terrain,...parts]=await Promise.all(['SCENE-002',...cityAssets].map(async id=>{
 const raw=read('assets/'+id+'.glb')
 return (await new GLTFLoader().parseAsync(raw.buffer.slice(raw.byteOffset,raw.byteOffset+raw.length),'')).scene
}))
const canopy=terrain.getObjectByName('Canopy').geometry
const fringe=new T.BufferGeometry(),refs=[],ix=[]
for(let i=0;i<canopy.attributes.position.count;i+=12){
 const j=refs.length
 refs.push(i+1,i+1,i+1,i+1)
 ix.push(j,j+1,j+2,j,j+2,j+3)
}
fringe.setIndex(ix)
const old=[fringe.index,canopy.index]
const view=buildWalls(terrain,{mesh:{geometry:fringe},refs},parts)
view.select(0)
import {geography,gates,dist,wall} from '../../src/walk.js'
import {daily,goods,grain,ticket,gateState,sites,east,west} from '../../src/life.js'
import {calendar} from '../../src/day.js'
import {checkForest} from './forest-test.mjs'
checkForest(terrain,canopy,fringe,refs,view.district)
const geo=geography(view.district),d=calendar(geo),all=d.people
import {checkExhibits} from "./exhibits.mjs"
checkExhibits(all)
import {inspectDoors} from './threshold-test.mjs'
inspectDoors(d,geo)
import {inspectLandmarkGates} from "./landmark-gates-test.mjs"
inspectLandmarkGates(view.district,d,geo)
import {inspectSettlements} from './settlements-test.mjs'
inspectSettlements(d,geo)
import {inspectCounty,inspectFarm,inspectTrade,inspectRooms} from './county-test.mjs'
inspectCounty(d,geo)
inspectFarm(d,geo)
inspectTrade(d,geo)
inspectRooms(d,geo)
import {inspectMap} from './atlas-test.mjs'
inspectMap(d,view.district.land)
inspectRidges(d,geo)
import {inspectGorge} from './gorge-test.mjs'
inspectGorge(d,geo)
import {inspectRoads} from './roads-test.mjs'
inspectRoads(d,geo)
import {inspectBanks} from './bankways-test.mjs'
inspectBanks(geo)
import {inspectByways} from './byways-test.mjs'
inspectByways(d,geo,view.district)
import {inspectCamera} from './camera-test.mjs'
inspectCamera(view.district,geo)
d.restore()
for(const [job,id] of [['书院学子','school'],['开福香客','temple']]){
 const visitors=all.filter(o=>o.job===job)
 assert.equal(visitors.length,5)
 for(const o of visitors){
  const a=d.courts.at(d.poses[o.i].p)
  assert(a?.inside&&a.place.title.id===id,job+' / '+o.i)
 }
}
console.log('PASS five pupils and five pilgrims inside at 08:49')
assert.equal(all.length,140)
for(const field of ['id','name','bed'])assert.equal(new Set(all.map(o=>o[field])).size,140,field)
for(const o of all)assert(o.home&&o.house&&o.events.length)
for(const [name,p] of sites)assert(Number.isFinite(geo.floor(...p)),name)
console.log('PASS 140 names, beds and identities, all fast travel sites')
const stairs=geo.hill
let grade=0
for(let i=1;i<stairs.length;i++){
 const a=stairs[i-1],b=stairs[i]
 grade=Math.max(grade,Math.abs(b[2]-a[2])/dist(a,b)/.08182)
 assert(b[2]>=geo.base(b[0],b[1]),'buried step '+i)
}
console.log('grade',grade)
assert(grade<=.52)
for(let loop=0;loop<20;loop++){
 const path=loop%2?stairs.slice().reverse():stairs
 let p=path[0].slice(0,3)
 for(let i=1;i<path.length;i++){
  const q=path[i]
  p=geo.move(p,q[0]-p[0],q[1]-p[1],false)
  assert(dist(q,p)<.01,'stairs blocked at '+i+' '+JSON.stringify([p,q]))
 }
}
console.log('PASS 20 walks up/down using movement collision')
for(let i=0;i<sites.length;i++)d.place(i)
for(const g of gates){
 assert(!wall(...g.p,false));assert(wall(...g.p,true))
 assert.equal(gateState(g,1140,g.p),'待清道')
}
d.restore();d.s.player=[...gates[0].p,geo.base(...gates[0].p)];d.seek(1139);d.advance(10)
assert.equal(d.poses.filter(o=>o.activity==='清道落闩').length,2)
d.place(0);d.advance(5);assert(!d.poses.some(o=>o.activity==='清道落闩'))
assert.equal(ticket(1047,0),null);assert.equal(ticket(395,0,true),null)
for(const [i,t,a,b] of [[6,385,east,west],[7,985,west,east]]){
 d.restore();d.place(i);d.seek(t);d.act()
 assert(d.s.ride);assert.equal(d.s.ride.slot,0)
 d.advance(8);assert.equal(d.poses[7].activity,'满员 · 等下一班')
 const save=d.save(),p=d.s.player;d.advance(9);d.load(save);assert.deepEqual(d.s.player,p)
 assert.equal(d.poses.filter(p=>p.boat!=null&&p.slot!=null).length,7)
 d.advance(35);assert(!d.s.ride);assert(dist(d.s.player,b)<.01)
}
console.log('PASS gate safety, no entry after closing, two directions / full ferry, mid-crossing restore')
const clocks=[{}, {book:[390,990]}, {stop:true}]
let count=0,maxSeats=0
console.time('seven days')
for(let day=0;day<7;day++){
 const options=clocks[day%3]
 for(let t=0;t<1440;t++){
  const g=grain(t),q=goods(t)
  assert.equal(g.boat+g.quay+g.carry+g.store,24)
  assert.equal(q.kitchen+q.market+q.cart,12)
  const taken=new Set()
  for(const o of all){
   const a=daily(o,t,options)
   assert(a.p.every(Number.isFinite)&&a.activity,'invalid '+o.i+' at '+t)
   if(t>=1320)assert(a.inside,'not home '+o.i+' at '+t)
   if(o.gate!=null&&t>=360&&t<1140)assert(dist(a.p,gates[o.gate].p)<2.2)
   if(a.slot!=null){
    const k=a.boat+'-'+a.slot
    assert(!taken.has(k));taken.add(k)
   }
   count++
  }
  maxSeats=Math.max(maxSeats,taken.size)
  assert(taken.size<=8)
 }
}
console.timeEnd('seven days')
for(const [i,g] of gates.entries())assert.equal(all.filter(o=>o.gate===i).length,2)
assert.equal(grain(720).store,24)
console.log('PASS',count,'person-minutes',maxSeats,'seats, 24 sacks, 12 meat portions, 9 pairs of guards and all home by 22:00')
// Exercise the stateful clock separately from the minute-by-minute schedule.
// Include transitions that jump over several triggers in the same frame.
d.restore()
let mornings=0
for(let minutes=0;minutes<10080;minutes+=5){
 const {t,day}=d.s
 if(t>1319)assert(d.poses.every(p=>p.inside))
 if(t>=359&&t<364)mornings++
 if(t>689&&t<704)assert.equal(grain(t).store,24)
 if(t>929&&t<934){
  const before=d.poses.map(o=>[o.p,o.activity]),saved=d.save()
  d.load(saved);assert.deepEqual(before,d.poses.map(o=>[o.p,o.activity]))
 }
 d.advance(5)
}
assert.equal(mornings,7);assert.equal(d.s.day,8);assert.equal(d.s.t,529)
d.place(0);const init=d.s.player;d.walk(.08,0,-1,false)
assert(dist(d.s.player,init)>.1)
d.seek(345);d.s.stop=true;d.advance(58);assert(d.poses.slice(0,8).every(o=>o.inside))
d.advance(1440-403+350);assert.equal(d.s.stop,false)
d.place(6);d.seek(1046);d.act();d.advance(31);assert(dist(d.s.player,west)<.01)
d.place(7);d.seek(1047);d.act();assert.equal(d.s.ride,null)
console.log('PASS continuous 7-day clock, movement, persisted states, resumption and last crossing')
d.restore()
let reads=0,steps=0
for(let i=0;i<420;i++){
 d.advance(2/30,true)
 reads+=d.sim.reads;steps+=140
 assert.equal(d.sim.counts.reduce((a,b)=>a+b),140)
 for(const o of all){
  const pose=d.poses[o.i],expected=daily(o,d.s.t,d.s)
  assert(pose.p.every(Number.isFinite))
  if(dist(expected.p,d.s.player)<10&&expected.walk)assert(dist(expected.p,pose.p)<.6,'near sample late')
 }
}
console.log('PASS live tier simulation',reads,'/',steps,'route evaluations',d.sim.counts)
assert(reads<steps*.85)
d.seek(1320);assert(d.poses.every(v=>v.inside))
d.restore()
import {hamlet} from '../../src/hamlet.js'
const meshes=view.district.group.children.filter(o=>o.isInstancedMesh)
const before=meshes.map(o=>[o.count,o.instanceMatrix.array.slice(),o.visible])
const triangles=()=>meshes.reduce((n,m)=>n+(m.visible?m.count*(m.geometry.index?.count??m.geometry.attributes.position.count)/3:0),0)
const original=triangles(),actors=hamlet(view.district,geo,all)
actors.show(true)
import {inspectCast} from './cast-test.mjs'
inspectCast(all,actors.root)
d.restore()
const check=()=>{
 const focus=d.s.follow<0?d.s.player:d.poses[d.s.follow].p
 const target=actors.render(d.s.t,d.s,d.poses,focus,0)
 actors.uncover(target,target.clone().add(new T.Vector3(0,.15,.25)))
 actors.root.traverse(m=>{
  if(m.isInstancedMesh){
   assert(m.count<=m.instanceMatrix.count,'instance pool exhausted')
   assert(m.instanceMatrix.array.subarray(0,m.count*16).every(Number.isFinite),'invalid pose')
  }
 })
}
check()
const cells=Array.from(actors.chunks.tiles.values())
const near=cells.filter(o=>o.level===2),far=cells.filter(o=>o.level===1)
console.log('Taiping near/far/total',near.length,far.length,cells.length)
assert(near.length&&far.length&&cells.some(o=>o.level===0))
const remote=near.flatMap(o=>o.children)
assert(remote.length>0)
d.place(12);check()
assert(remote.every(m=>m.parent===null),'old cells not retired')
d.place(0);check()
console.log('PASS district swaps and distant models')
assert(triangles()<original)
for(let i=0;i<sites.length;i++){d.place(i);check()}
for(const [i,t] of [[0,394],[7,402],[5,493],[9,540],[22,615],[28,630],[52,1200]]){d.s.follow=i;d.seek(t);check()}
// Check the posed hide, horns and muzzle, not just the pivot distance.
d.s.follow=30
let clearance=Infinity
for(const time of [405,415,421,432,493,576,637,690,899,1020,1085]){
 d.seek(time)
 if(d.poses[30].inside)continue
 check()
 actors.root.updateMatrixWorld(true)
 const cow=actors.root.getObjectByName('Buffalo')
 const herder=actors.root.getObjectByName(all[30].id)
 const p=new T.Vector3()
 for(let j=0;j<cow.geometry.attributes.position.count;j++){
  cow.getVertexPosition(j,p).applyMatrix4(cow.matrixWorld)
  clearance=Math.min(clearance,Math.hypot(p.x-herder.position.x,p.z-herder.position.z))
 }
}
assert(Number.isFinite(clearance)&&clearance>.011,'herder clearance '+clearance)
console.log('PASS herder minimum horizontal clearance to buffalo',clearance)
actors.show(false)
for(const [i,o] of meshes.entries()){
 assert.equal(o.count,before[i][0])
 assert.deepEqual(o.instanceMatrix.array,before[i][1])
 assert.equal(o.visible,before[i][2])
}
console.log('PASS geometry and transforms at all viewpoints / original instances restored')
actors.dispose()
view.dispose()
