import assert from 'node:assert/strict'
import * as T from 'three'
import {scholar} from '../../src/scholar.js'
import {clips,sampleScholar,actions} from '../../src/scholar-motion.js'
const p=new T.Vector3(),v=new T.Vector3(),q=new T.Vector3()
for(let tier=0;tier<3;tier++){
 const h=scholar(tier),g=h.mesh.geometry,attrs=g.attributes,b=h.bones
 assert.equal(h.mesh.skeleton.bones.length,33)
 assert(g.index.array.every(i=>i<attrs.position.count))
 for(const a of Object.values(attrs))assert(a.array.every(Number.isFinite))
 for(let i=0;i<attrs.position.count;i++)assert(Math.abs(attrs.skinWeight.getX(i)+attrs.skinWeight.getY(i)-1)<1e-6)
 let low=Infinity,high=-Infinity
 for(const [i,c] of clips.entries()){
  let start,arc=0,peak=0
  for(let n=0;n<=48;n++){
   sampleScholar(h,i,n/48);h.root.updateMatrixWorld(true)
   for(const node of h.mesh.skeleton.bones)assert(node.matrixWorld.elements.every(Number.isFinite))
   const pose=h.mesh.skeleton.bones.flatMap(j=>j.matrixWorld.toArray())
   if(!n)start=pose
   if(n===48)assert(pose.every((v,k)=>Math.abs(v-start[k])<1e-5),c.name+' loop')
   b.Blade.localToWorld(p.set(0,.121,.919))
   b['Palm-1'].localToWorld(v.set(0,-.062,.005))
   if(i>=4)assert(Math.abs(v.distanceTo(p)-Math.hypot(.121,.919))<1e-5,'detached grip')
   if(!n)q.copy(p)
   arc=Math.max(arc,q.distanceTo(p))
   peak=Math.max(peak,b.Root.position.y)
   for(let j=0;j<attrs.position.count;j+=9){
    h.mesh.getVertexPosition(j,p)
    assert(p.toArray().every(Number.isFinite))
    low=Math.min(low,p.y);high=Math.max(high,p.y)
   }
  }
  if(i===3)assert(peak>.54)
  if(i===5)assert(arc>1)
 }
 console.log('LOD',tier,'triangles',g.index.count/3,'min/max y',low,high)
 assert(low>-.035&&high<3)
 h.dispose()
}
const controller=actions()
controller.start('jump');controller.start('cut');assert(!controller.a.armed)
for(let i=0;i<60;i++)controller.advance(1/60,false,false)
assert(!controller.busy)
controller.start('cut')
for(let i=0;i<60;i++)controller.advance(1/60,true,true)
assert(controller.a.draw===1&&!controller.a.cut&&controller.a.run)
controller.reset()
assert(!controller.busy&&!controller.a.armed)
console.log('PASS 6 loops, grip, clearance, interrupt and recovery')
