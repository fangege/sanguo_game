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
 let max=0,clear=Infinity,min=Infinity
 for(const focus of [[946.52,674.64],[775.5,405.6],[636.8,580.6],[565.8,581.36],[425,604],[435,612],[352,622],[384,736],[732,36],[884,897],[598,337],...district.trees.filter(t=>t.pine).map(t=>[t.x,t.z])]){
  forest.update(focus)
  const root=district.group.getObjectByName('长沙府 · 林下')
  let count=0
  const mat=new T.Matrix4(),v=new T.Vector3()
  for(const mesh of root.children){
   if(mesh.name==='林下草'){
    mesh.geometry.computeBoundingBox()
    assert(mesh.geometry.boundingBox.max.y<.012)
    assert(mesh.count<=1100)
    continue
   }
   const {position,woodPart}=mesh.geometry.attributes
   let bottom=Infinity
   for(let j=0;j<position.count;j++)if(woodPart.getX(j)>.5)bottom=Math.min(bottom,position.getY(j))
   for(let i=0;i<mesh.count;i++){
    mesh.getMatrixAt(i,mat);v.setFromMatrixPosition(mat)
    const x=v.x/stepX+576,z=v.z/stepZ+540
    const terrace=district.trees.find(t=>Math.hypot(t.x-x,t.z-z)<.001)
    assert(Math.abs((terrace?.y??district.base(x,z))-v.y)<.004,'ground '+[x,z])
    clear=Math.min(clear,bottom*mat.elements[5])
    count++
   }
  }
  assert(count>0);min=Math.min(min,count)
  max=Math.max(max,root.children.reduce((sum,m)=>sum+m.count*(m.geometry.index?.count??m.geometry.attributes.position.count)/3,0))
  const visible=new Set(),edge=new Set()
  for(let i=0;i<canopy.drawRange.count;i+=3)visible.add(Math.floor(canopy.index.array[i]/12)*12)
  for(let i=0;i<fringe.drawRange.count;i+=3)edge.add(Math.floor(refs[fringe.index.array[i]]/12)*12)
  for(const id of ids){
   const [x,z]=rootAt(id),d=Math.hypot(x-focus[0],z-focus[1])
   if(d<48)assert(!visible.has(id)&&!edge.has(id),'double canopy')
   if(d>56&&d<160)assert(visible.has(id),'missing distant stand')
  }
 }
 assert(clear>.076,'low branches '+clear)
 forest.update()
 assert.equal(canopy.index,original);assert.equal(fringe.index,outline)
 assert.equal(canopy.drawRange.count,Infinity);assert.equal(fringe.drawRange.count,Infinity)
 forest.dispose()
 assert(!district.group.getObjectByName('长沙府 · 林下'))
 console.log('PASS forest, terrain roots, clear branches, distant trees and restored indices', {stands:ids.size,trees:district.trees.length,clear,min,max})
}
