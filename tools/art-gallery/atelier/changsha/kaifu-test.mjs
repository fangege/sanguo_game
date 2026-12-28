import assert from 'node:assert/strict'
import {kaifu} from '../../src/kaifu.js'
import {halls,destinations} from '../../src/kaifu-plan.js'
const {plan}=kaifu()
const width=281,seen=new Uint8Array(width*400),queue=[]
const key=(x,z)=>2*(x+47)+width*2*(z+96)
function visit(x,z){
 const k=key(x,z)
 if(seen[k])return
 if(plan.clear(x,z)){seen[k]=2;queue.push([x,z])}
 else seen[k]=1
}
visit(0,91)
for(const [x,z] of queue){
 visit(x+.5,z);visit(x-.5,z);visit(x,z+.5);visit(x,z-.5)
}
function check(name,x,z){assert.equal(seen[key(x,z)],2,name+' at '+x+','+z)}
for(const [name,x,z] of destinations)check(name,x,z)
for(const [name,x,z,w,d] of halls){
 check(name,x,z+d/2-2.5)
 for(let j=-2.5;j<=4;j+=.25)assert(plan.clear(x,z+d/2+j),name)
 if(!x&&name!=='紫微堂')for(const s of [-1,1])check(name,s*w/2,z-d/2+1.5)
}
for(const x of [0,-6.44,6.44])assert(plan.clear(x,75))
for(const z of [30,60]){
 assert(plan.clear(0,z))
 assert(!plan.clear(7,z))
}
const p={x:3.4,z:78,y:1.5}
const behind=plan.camera(p,{x:0,y:0,z:-1},7)
assert(behind>1&&behind<2.3)
plan.move(p,0,-12)
assert(p.z>75.9)
assert.equal(plan.camera({x:0,y:1.5,z:78},{x:0,y:0,z:-1},7),7)
console.log('Kaifu routes:',queue.length,'cells,',destinations.length,'destinations,',halls.length,'interiors')
