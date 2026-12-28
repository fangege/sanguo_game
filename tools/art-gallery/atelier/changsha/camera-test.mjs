import assert from 'node:assert/strict'
import * as T from 'three'
import {followCamera} from '../../src/roadview.js'
import {loc,gates,stepX,stepZ} from '../../src/walk.js'
import {eras} from '../../src/linxiang.js'

export function inspectCamera(district,geo){
 const walls=district.ramparts
 walls.updateMatrixWorld(true)
 const solve=followCamera(walls,geo,{obstruct:()=>null})
 const v=new T.Vector3(),eye=new T.Vector3(),ray=new T.Raycaster()
 const focus=(x,z)=>loc([x,z,geo.floor(x,z)+.034])
 let poses=0,slopes=0,short=0
 function check(x,z,yaw,pitch,d,options={},hill=false){
  const target=focus(x,z)
  v.set(Math.sin(yaw)*Math.cos(pitch),Math.sin(pitch),Math.cos(yaw)*Math.cos(pitch))
  const r=solve(target,v,d,options),label=[x,z,yaw,pitch,r].join(',')
  assert(r>0&&r<=d+.00001&&Math.abs(v.length()-1)<.00001,label)
  if(r<.04)short++
  if(!hill){
   ray.set(target,v);ray.far=r+.002
   const hits=ray.intersectObjects(walls.children,false)
   assert(!hits.length,'wall '+hits[0]?.object.name+' '+label)
   poses++
  }else slopes++
  // Four corners of the near plane at a 20:9 landscape aspect.
  const right=new T.Vector3(v.z,0,-v.x).normalize()
  const up=new T.Vector3().crossVectors(v,right)
  const h=.002*Math.tan(47*Math.PI/360)
  for(const a of [-1,1])for(const b of [-1,1]){
   const corner=eye.copy(target).addScaledVector(v,r-.002).addScaledVector(right,h*20/9*a).addScaledVector(up,h*b)
   assert(corner.y>geo.base(corner.x/stepX+576,corner.z/stepZ+540),'edge '+label)
   if(!hill){
    ray.far=corner.distanceTo(target)
    ray.set(target,corner.sub(target).normalize())
    assert(!ray.intersectObjects(walls.children,false).length,'wall edge '+label)
   }
  }
  const n=Math.ceil(r/.002)
  for(let i=1;i<=n;i++){
   eye.copy(target).addScaledVector(v,r*i/n)
   assert(eye.y>geo.base(eye.x/stepX+576,eye.z/stepZ+540)+.004,'ground '+label)
  }
  return r
 }
 for(const i of eras[0].towers){
  const [a,b]=eras[0].ring[i]
  for(let j=0;j<12;j++){
   const yaw=j*Math.PI/6,x=a-2.12*Math.sin(yaw),z=b-2.12*Math.cos(yaw)
   if(geo.floor(x,z)==null)continue
   for(const angle of [-.4,0,.4])check(x,z,yaw+angle,.11,.44)
  }
 }
 for(const g of gates){
  const [x,z]=g.offset(-2.2),yaw=Math.atan2(-g.v,g.u)
  const door={...loc(g.p),u:g.u,v:g.v,top:geo.base(...g.p)+.13}
  const open=check(x,z,yaw,.06,.32)
  const shut=check(x,z,yaw,.06,.32,{closed:[door]})
  assert(shut<open,'gate '+g.name+' '+[open,shut])
  for(const offset of [-1.6,1.6])check(...g.offset(-1.85,offset),yaw,.14,.56)
 }
 for(const p of [[608,510],[604,510],[559,572.57],[565,508],[567,506]]){
  for(let k=0;k<32;k++)check(...p,k*Math.PI/16,.17,.46,{dt:1/30})
 }
 for(const [x,z] of [[393,634],...geo.hill.filter((_,i)=>!(i%23))]){
  if(geo.floor(x,z)==null)continue
  for(let k=0;k<12;k++)check(x,z,k*Math.PI/6,.055,.83,{},true)
 }
 assert.equal(short,0)
 const recovery=followCamera(new T.Group(),{base:()=>0,blocked:(x,z)=>z>541.1},{obstruct:()=>null})
 const down=new T.Vector3(0,.1,1).normalize()
 const frame=()=>recovery(new T.Vector3(0,.036,0),down.clone(),.48,{dt:1/60})
 const near=frame()
 down.negate();down.y*=-1
 let prev=frame()
 assert(prev>near&&prev<.48)
 for(let i=0;i<38;i++){
  const r=frame();assert(r>=prev-.00001);prev=r
 }
 assert(prev>.479)
 console.log('PASS camera collision, gate doors and recovery',{poses,slopes,short})
}
