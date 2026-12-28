import * as T from 'three'
import {precinct} from './precinct.js'
import {unit,sideDoor} from './grounds.js'

// No second camera, scene render or avatar. Everything lives below city.group.
export function districts(group,courts,uniforms,renderer){
 let live
 // Keep the same object in both distance bands. During roaming the walking
 // datum, rather than the city model's stepped base, defines the threshold.
 const gates=courts.places.flatMap(spot=>{
  const gate=group.getObjectByName('门楼 · '+spot.title.name)
  if(!gate)return []
  const at=new T.Vector3(0,0,12*unit).applyAxisAngle(new T.Vector3(0,1,0),spot.angle).add(spot.origin)
  return [{gate,far:gate.position.clone(),at}]
 })
 function walk(active){
  for(const {gate,far,at} of gates)gate.position.copy(active?at:far)
  renderer.shadowMap.needsUpdate=true
 }
 function remove(){
  if(!live)return
  live.node.removeFromParent()
  live.content.dispose()
  live=undefined
  uniforms.yard.value.set(0,0,0,0)
  renderer.shadowMap.needsUpdate=true
 }
 function update(focus){
  const spot=focus&&courts.places.find(a=>Math.hypot(focus[0]-a.x0,focus[1]-a.z0)<(live?.spot===a?28:24))
  if(spot===live?.spot)return
  remove()
  if(!spot)return
  const content=precinct(spot.title.id,spot),node=new T.Group()
  node.name=spot.title.name;node.position.copy(spot.origin);node.rotation.y=spot.angle;node.scale.setScalar(unit)
  content.scene.children.slice().forEach(o=>{
   if(o.isInstancedMesh||o.material?.map||o.isPointLight){
    if(o.isPointLight){o.intensity*=unit**o.decay;o.distance*=unit}
    node.add(o)
   }
  })
  group.add(node);live={node,content,spot}
  uniforms.yard.value.set(spot.origin.x,spot.origin.z,Math.cos(spot.angle),Math.sin(spot.angle))
  uniforms.burial.value=spot.plan.tomb?1:0
  renderer.shadowMap.needsUpdate=true
 }
 // Leave the opening clear in both directions. Shorten the boom in a wall
 // or under a lintel instead of lifting it through the roof.
 function obstruct(x,z,y){
  if(!live)return null
  const spot=live.spot,q=spot.local(x,z),a=Math.abs(q.x),b=q.z,h=(y-spot.origin.y)/unit
  if(a>8.6||b>16||b< -10.35)return null
  if(spot.plan.tomb){
   if(b>12.95)return false
   if(b< -7.76||a>(b>4.5?1.67:6)||h>5.95||h<(spot.height(b)-spot.origin.y)/unit+.13)return true
  }else{
   const temple=spot.title.id==='temple'
   if(temple&&b>12.48&&b<14.3&&(Math.abs(a-4.16)<.69||Math.abs(a-7.98)<.69)&&h<2.32)return true
   if(spot.title.id==='school'&&b>11.61&&b<13.68&&a>1.67&&a<4.05)return true
   if(b>11.32&&b<12.73&&(a>1.7||h>3.32)&&!(temple&&Math.abs(a-sideDoor)<1&&h<2.11))return true
   if(b< -9.45||a>7.38||b< -1.65&&h>4.82)return true
  }
  return spot.plan.barriers.some(o=>Math.abs(q.x-o.x)<o.w/2+.11&&Math.abs(q.z-o.z)<o.d/2+.11&&h<o.h+.32)
 }
 return {update,remove,obstruct,walk}
}
