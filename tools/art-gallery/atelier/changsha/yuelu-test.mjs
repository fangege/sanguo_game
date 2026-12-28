import assert from 'node:assert/strict'
import {kaifu} from '../../src/kaifu.js'
import {campus} from '../../src/yuelu.js'
let failures=0
for(const stage of [8,9]){
 const site=campus(stage),{plan,root,apply}=kaifu(site)
 const queue=[],seen=new Set(),visited=new Set()
 const key=(x,z)=>Math.round((x+63)*2)+256*Math.round((z+81)*2)
 function visit(x,z){
  const k=key(x,z)
  if(seen.has(k))return
  seen.add(k)
  if(plan.clear(x,z)){visited.add(k);queue.push([x,z])}
 }
 visit(0,78)
 for(const [x,z] of queue)for(const d of [-.5,.5]){visit(x+d,z);visit(x,z+d)}
 for(const [name,x,z] of [...site.guide,...plan.rooms]){
  if(!visited.has(key(x,z))||!plan.clear(x,z)){
   console.error('Unreachable',name,x,z,plan.blocks.filter(o=>o.solid&&Math.abs(o.x-x)<o.a+.32&&Math.abs(o.z-z)<o.b+.32))
   failures++
  }
 }
 assert(plan.water(7,stage===8?-34:51))
 assert(!plan.water(0,stage===8?-34:51))
 assert(plan.clear(0,64))
 assert(plan.camera({x:3,y:1.48,z:69},{x:0,y:0,z:-1},12)<5)
 const p={x:3,z:69};plan.move(p,0,-12);assert(p.z>64)
 apply({roof:'#408290'});apply({})
 root.traverse(o=>{
  if(o.isInstancedMesh)assert(o.instanceMatrix.array.every(Number.isFinite))
  if(o.isMesh)assert(o.geometry.attributes.position.array.every(Number.isFinite))
 })
 console.log(site.name,queue.length,'cells',site.guide.length,'destinations',plan.rooms.length,'interiors')
}
assert.equal(failures,0)
