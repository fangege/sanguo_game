import assert from 'node:assert/strict'
import {blocked,clear,move,station,top,spawn,level,roof} from '../../src/mawangdui-path.js'
const p={x:0,z:spawn}
move(p,0,0)
assert(Math.abs(p.y-level(spawn))<1e-7)
let samples=0
function go(x,z,name){
 const a=p.x,b=p.z,n=Math.ceil(Math.hypot(x-a,z-b)/.027)
 for(let j=0;j<n;j++){
  const last=p.y
  move(p,(x-a)/n,(z-b)/n)
  assert(Math.abs(p.y-last)<.02)
  assert(clear(p.x,p.z))
  assert(!blocked(p.x,p.y+1.36,p.z))
  assert(blocked(p.x,roof(p.z),p.z))
  assert(blocked(p.x,p.y-.1,p.z))
  assert(p.y<6)
  samples++
 }
 assert(Math.hypot(p.x-x,p.z-z)<1e-5)
 assert.equal(station(p.x,p.z)[0],name)
}
go(0,-4.3,'北边箱')
for(const d of [-1,1]){
 const a=d===1?'东边箱':'西边箱',b=d===1?'西边箱':'东边箱'
 go(3.3*d,-4.3,a);go(3.3*d,0,a)
 go(3.3*d,4.24,a);go(0,4.24,'南边箱')
 go(-3.3*d,4.24,b);go(-3.3*d,0,b)
 go(-3.3*d,-4.3,b);go(0,-4.3,'北边箱')
}
move(p,0,24);assert(p.z<=-3.7)
go(0,-12,'盗洞')
move(p,12,0);assert(p.x<1.06)
go(0,spawn,'盗洞')
assert(Math.abs(p.y-level(spawn))<1e-7)
move(p,0,-50);assert(p.z>=top+.51&&p.y<6)
assert(blocked(2,5,-9));assert(blocked(0,2.36,0))
console.log('PASS slope, complete perimeter both ways, no surface access, collision and camera',samples)
