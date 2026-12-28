import assert from 'node:assert/strict'
import * as T from 'three'
import {districts} from '../../src/districts.js'
import {sideDoor,unit} from '../../src/grounds.js'
import {sites} from '../../src/life.js'

export function inspectLandmarkGates({group},day,geo){
 const yards=districts(group,day.courts,{yard:{value:new T.Vector4()},burial:{value:0}},{shadowMap:{}})
 const doors=group.children.filter(o=>o.name.startsWith('门楼 · '))
 assert.equal(doors.length,3)
 const original=doors.map(o=>o.position.clone())
 yards.walk(true)
 let triangles=0
 for(const [site,...signs] of [[4,'古開福寺','回頭','是岸'],[9,'岳麓書院','惟楚有材','於斯為盛'],[10,'古麓山寺']]){
  const [name,p]=sites[site],gate=group.getObjectByName('门楼 · '+name)
  assert(gate)
  const before=gate.position.clone()
  assert.equal(gate.rotation.y,site===4?0:Math.PI/2)
  for(const sign of signs)assert(gate.getObjectByName(sign),sign)
  gate.traverse(o=>{
   if(!o.isMesh)return
   triangles+=(o.geometry.index?.count??o.geometry.attributes.position.count)/3*(o.isInstancedMesh?o.count:1)
  })
  const bounds=new T.Box3().setFromObject(gate),size=bounds.getSize(new T.Vector3())
  assert(size.y>.19&&size.y<.62&&Math.max(size.x,size.z)>.45,name)
  // Test the actual meshes at eye level, including all four side doors.
  gate.updateWorldMatrix(true,true)
  for(const offset of site===9?[0]:[-1,0,1]){
   const u=offset*(site===4?6.48*.0304:5.71*.0234)
   const ray=new T.Raycaster(gate.localToWorld(new T.Vector3(u,.043,.09)),new T.Vector3(0,0,-1).applyQuaternion(gate.quaternion),0,.11)
   assert(ray.intersectObject(gate,true).length>0,name+' door '+offset)
  }
  yards.update(p)
  const spot=day.courts.places.find(o=>o.title.site===site)
  if(spot){
   const hit=(x,z,h)=>yards.obstruct(...spot.map(x,z),spot.origin.y+h*unit)
   assert.equal(hit(0,12,1.65),true)
   assert.equal(hit(0,12,4),true)
   assert.equal(hit(2.56,12,1.3),true)
   assert.equal(gate.position.y,spot.origin.y)
   if(site===4)for(const s of [-1,1]){
    for(const a of [4.16,7.98]){
     assert.equal(hit(s*a,13.54,1),true)
     assert.equal(geo.floor(...spot.map(s*a,13.54)),undefined)
    }
    assert.equal(hit(s*sideDoor,12,1.6),true)
    assert.equal(geo.floor(...spot.map(s*sideDoor,12)),undefined)
    for(let z=13;z<=15;z+=.25)assert(Math.abs(geo.floor(...spot.map(s*sideDoor,z))-spot.height(z))<1e-6)
   }
  }
  yards.remove()
  assert.equal(group.getObjectByName(gate.name),gate)
  assert(gate.position.equals(before))
 }
 assert(triangles>0&&triangles<75000,triangles)
 yards.walk(false)
 doors.forEach((o,i)=>assert(o.position.equals(original[i])))
 console.log('PASS three shared gate models / inscriptions / approach / culling',triangles,'triangles')
}
