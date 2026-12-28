import * as T from 'three'
import {kaifu} from './kaifu.js'
import {campus} from './yuelu.js'

// Source coordinates are the same gate datums used in the three walkable
// exhibits. Only the model sitting at the threshold is included in the city.
const entries=new Map([
 ['岳麓书院',{stage:8,z:31,sill:1.26,width:.029,depth:.019,height:.031}],
 ['麓山寺',{stage:9,z:64,sill:0,width:.0234,depth:.014,height:.022}],
 ['开福寺',{stage:10,z:75,sill:0,width:.0304,depth:.026,height:.0248}]
])
export function cityGate(name){
 const entry=entries.get(name)
 if(!entry)return null
 const {stage,z,sill,width,depth,height}=entry
 const node=new T.Group(),gate=kaifu(stage===10?null:campus(stage),true)
 node.name='门楼 · '+name
 gate.scale.set(width,height,depth)
 gate.position.set(0,-sill*height,-z*depth)
 node.add(gate)
 // Short plinths under the stone figures continue into the graded roadside.
 const stone=new T.MeshLambertMaterial({color:0x716d62})
 function plinth(x,y,v,w,h,d){
  const m=new T.Mesh(new T.BoxGeometry(w,h,d),stone)
  m.position.set(x,y-h/2,z+v)
  m.receiveShadow=true;gate.add(m)
 }
 for(const s of [-1,1]){
  if(stage===10){
   for(const a of [4.38,8.4])plinth(s*a,0,1.9,.86,1.9,1.18)
   for(const a of [3.42,8.86])plinth(s*a,0,0,a<5?2.97:1.84,1.55,1.35)
  }else if(stage===9){
   plinth(s*10.52,0,2.74,2.03,4.9,3.03)
  }else plinth(s*3.34,sill,2.31,.59,1.72,.58)
 }
 return node
}
