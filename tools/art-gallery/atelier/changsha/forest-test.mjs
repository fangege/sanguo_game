import assert from 'node:assert/strict'
import * as T from 'three'
import {forestPages} from '../../src/stream.js'
import {stepX,stepZ} from '../../src/walk.js'

export function checkForest(terrain,canopy,fringe,refs,district){
 const original=canopy.index,outline=fringe.index
 const forest=forestPages(terrain,{mesh:{geometry:fringe},refs},district,{time:{value:0},storm:{value:0},grain:{value:null}})
 const leaves=district.group.getObjectByName('Leaves')
 assert(district.trees.length>100&&district.crowns.size<leaves.count)
 assert.equal(district.trees.length,district.group.getObjectByName('Stone').userData.trunks.size)
 const rootAt=i=>[canopy.attributes.position.getX(i)/stepX+576,canopy.attributes.position.getZ(i)/stepZ+540]
 const ids=new Set(Array.from(original.array,i=>Math.floor(i/12)*12))
 const address=(x,z)=>Math.round(x*1e3)+','+Math.round(z*1e3)
 const terraces=new Map(district.trees.map(t=>[address(t.x,t.z),t.y]))
 const recorded=new Map(),layers=new Set(),species=new Set()
 let max=0,clear=Infinity,min=Infinity,checks=0
 function inspect(focus){
  forest.update(focus)
  const root=district.group.getObjectByName('长沙府 · 林下')
  assert.equal(canopy.drawRange.count,0)
  assert.equal(fringe.drawRange.count,0)
  const core=new Map(),extra=[],mat=new T.Matrix4(),v=new T.Vector3(),c=new T.Color()
  let triangles=0
  for(const mesh of root.children){
   if(!mesh.visible)continue
   triangles+=mesh.count*(mesh.geometry.index?.count??mesh.geometry.attributes.position.count)/3
   if(mesh.name==='林下草'){
    mesh.geometry.computeBoundingBox()
    assert(mesh.geometry.boundingBox.max.y<.012)
    assert(mesh.count<=1100)
    continue
   }
   const {position,woodPart}=mesh.geometry.attributes
   const {layer,species:kind}=mesh.userData
   let bottom=Infinity
   for(let j=0;j<position.count;j++)if(woodPart.getX(j)>.5)bottom=Math.min(bottom,position.getY(j))
   if(mesh.count){layers.add(layer);species.add(kind)}
   if(layer)assert(mesh.geometry.attributes.pivot&&!mesh.castShadow)
   else assert(mesh.castShadow&&mesh.frustumCulled&&bottom<1&&position.getY(0)<0)
   for(let i=0;i<mesh.count;i++){
    mesh.getMatrixAt(i,mat);v.setFromMatrixPosition(mat);mesh.getColorAt(i,c)
    const x=v.x/stepX+576,z=v.z/stepZ+540,key=address(x,z)
    const signature=[kind,...mat.elements,...c.toArray()].join(',')
    if(layer){extra.push([key,signature]);continue}
    assert(Math.abs((terraces.get(key)??district.base(x,z))-v.y)<.004,'ground '+[x,z])
    assert(!core.has(key),'double trunk '+key)
    if(recorded.has(key)){
     assert.equal(signature,recorded.get(key),'size, tint or species changed at '+key)
     checks++
    }
    recorded.set(key,signature)
    core.set(key,signature)
    clear=Math.min(clear,bottom*mat.elements[5])
   }
  }
  for(const [key,value] of extra)assert.equal(core.get(key),value,'detail registration '+key)
  assert(core.size);min=Math.min(min,core.size);max=Math.max(max,triangles)
  for(const id of ids){
   const [x,z]=rootAt(id),d=Math.hypot(x-focus[0],z-focus[1])
   if(d<170)assert(core.has(address(x,z)),'missing rooted stand '+[x,z])
  }
  return core
 }
 for(const focus of [[946.52,674.64],[775.5,405.6],[636.8,580.6],[565.8,581.36],[425,604],[435,612],[352,622],[384,736],[732,36],[884,897],[598,337],...district.trees.filter(t=>t.pine).map(t=>[t.x,t.z])])inspect(focus)
 const [x,z]=rootAt([...ids].find(i=>{const [u,v]=rootAt(i);return u>880&&u<970&&v>595&&v<690}))
 const key=address(x,z)
 for(const d of [135,78,56,52,48,30,19,16,12,4,12,16,19,48,52,56,78,135]){
  assert(inspect([x,z+d]).has(key))
 }
 assert(layers.size===3&&species.size===2&&checks>0)
 assert(clear>.076,'low branches '+clear)
 forest.update()
 assert.equal(canopy.index,original);assert.equal(fringe.index,outline)
 assert.equal(canopy.drawRange.count,Infinity);assert.equal(fringe.drawRange.count,Infinity)
 forest.dispose()
 assert(!district.group.getObjectByName('长沙府 · 林下'))
 console.log('PASS forest, terrain roots, clear branches, distant trees and restored indices', {stands:ids.size,trees:district.trees.length,clear,min,max,checks})
}
