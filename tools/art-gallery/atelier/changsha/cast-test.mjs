import {wardrobe,traveler} from '../../src/cast.js'
import * as T from 'three'
import assert from 'node:assert/strict'
export function inspectCast(all,root){
 const wardrobeTest=wardrobe(),tri=[0,0,0],jobs=new Set()
 const point=new T.Vector3(),v=new T.Vector3()
 const check=mesh=>{
  mesh.updateWorldMatrix(true,true)
  const g=mesh.geometry
  assert(g.index.array.every(j=>j<g.attributes.position.count))
  const sw=g.attributes.skinWeight
  for(let i=0;i<sw.count;i++)assert(Math.abs(sw.getX(i)+sw.getY(i)-1)<1e-6)
  const first=[]
  for(let i=0;i<sw.count;i+=11){
   mesh.getVertexPosition(i,point)
   assert(point.toArray().every(Number.isFinite))
   first.push(point.clone())
  }
  return first
 }
 function changed(mesh,pts){
  mesh.updateWorldMatrix(true,true)
  assert(pts.some((p,i)=>mesh.getVertexPosition(i*11,v).distanceTo(p)>.002),mesh.name+' has no movement')
 }
 const hero=traveler()
 assert.equal(hero.root.children.length,1)
 const before=check(hero.root.children[0])
 hero.pose(1.47,true)
 changed(hero.root.children[0],before)
 hero.dispose()
 for(const o of all){
  jobs.add(o.job)
  const a=wardrobeTest.person(o)
  if(o.job==='脚夫'&&o.freight!=null){
   assert.equal(a.pose(0,0,0,true,'负粮上岸').look.prop,'Sack')
   assert.equal(a.pose(0,0,0,true,'回船接粮').look.prop,null)
  }
  if(o.job==='渡工'){
   assert.equal(a.pose(0,0,0,false,'撑篙').look.prop,'Oar')
   assert.equal(a.pose(0,0,0,true,'收船归家').look.prop,null)
  }
  for(const lod of [2,0,1,0]){
   const {mesh}=a.pose(lod,.8,0,true)
   const start=check(mesh)
   assert.equal(a.root.children.length,1)
   const n=mesh.geometry.index.count/3
   tri[lod]=Math.max(tri[lod],n)
   assert(n<[21000,1700,800][lod],o.job+' tier '+lod+' has '+n)
   assert.equal(a.pose(lod,.8,1.63,true).mesh,mesh)
   changed(mesh,start)
  }
 }
 const counts={}
 root.traverse(o=>{if(o.isSkinnedMesh&&o.name!=='human')counts[o.name]=(counts[o.name]||0)+1})
 for(const kind of ['Buffalo','Dog','Rooster','Goose','Duck']){
  assert(counts[kind]>0,kind)
  const a=wardrobeTest.beast(kind)
  a.pose(.5,false);const standing=check(a.mesh)
  assert(a.mesh.geometry.index.count<3500*3)
  a.pose(1.2,true);changed(a.mesh,standing)
  for(let i=0;i<16;i++){
   a.pose(i*.132,true);a.mesh.updateWorldMatrix(true,true)
   let lowest=Infinity
   for(let j=0;j<a.mesh.geometry.attributes.position.count;j++){
    const p=a.mesh.getVertexPosition(j,v)
    lowest=Math.min(lowest,p.y)
   }
   assert(lowest>-.045&&lowest<.05,kind+' contact '+lowest)
  }
 }
 wardrobeTest.dispose()
 console.log('PASS cast',all.length,'residents',jobs.size,'jobs, max triangles',tri,counts)
}
