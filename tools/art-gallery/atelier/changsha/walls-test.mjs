import {inspectRoute} from './route-test.mjs'
import {readFileSync as read} from 'node:fs'
import assert from 'node:assert/strict'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {buildWalls,eras} from '../../src/linxiang.js'
import {streetField} from '../../src/paving.js'
import {cityAssets,visits} from '../../src/changsha.js'
// Geometry-only harness. The actual texture is checked by smoke.cjs with WebGL.
globalThis.document={createElement:()=>({getContext:()=>new Proxy({},{get:(target,k)=>target[k]||(()=>{})})})}
const [terrain,...parts]=await Promise.all(['SCENE-002',...cityAssets].map(async id=>{
 const raw=read('assets/'+id+'.glb')
 return (await new GLTFLoader().parseAsync(raw.buffer.slice(raw.byteOffset,raw.byteOffset+raw.length),'')).scene
}))
const canopy=terrain.getObjectByName('Canopy').geometry
const fringe=new T.BufferGeometry(),refs=[],ix=[]
for(let i=0;i<canopy.attributes.position.count;i+=12){
 const j=refs.length
 refs.push(i+1,i+1,i+1,i+1)
 ix.push(j,j+1,j+2,j,j+2,j+3)
}
fringe.setIndex(ix)
const old=[fringe.index,canopy.index]
const view=buildWalls(terrain,{mesh:{geometry:fringe},refs},parts)
const before=parts.slice(0,3).map(p=>p.children.map(c=>c.name))
assert.deepEqual(before.map(g=>g.length),[3,2,2])
for(const [i,era] of eras.entries()){
 view.select(1)
 const group=view.group.children[i],names=era.gates.flat().map(g=>g[1])
 assert.equal(view.group.children.filter(g=>g.visible).length,1)
 assert(group.visible)
 assert.deepEqual(names,['湘春门','新开门','小吴门','浏阳门','黄道门','德润门','驿步门','潮宗门','通货门'])
 let area=0
 for(let k=0;k<era.ring.length;k++){
  const [x,z]=era.ring[k], [u,v]=era.ring[(k+1)%era.ring.length]
  area+=x*v-u*z
 }
 for(const [family,part] of parts.slice(0,3).entries())for(const source of part.children){
  const child=group.children.find(c=>c.geometry===source.geometry)
  assert(child?.isInstancedMesh)
  if(family===0)assert.equal(child.count,names.length)
  if(family===2)assert.equal(child.count,era.towers.length)
  assert(child.instanceMatrix.array.every(Number.isFinite))
 }
 assert(canopy.index.count<old[1].count)
 assert.equal(fringe.index.count/6,canopy.index.count/60)
 const trees=new Set(Array.from(fringe.index.array,j=>Math.floor(refs[j]/12)))
 assert(canopy.index.array.every(j=>trees.has(Math.floor(j/12))))
 console.log('PASS',names.join('、'),(area/2*.02725*.0277).toFixed(2),'km²',group.children.map(c=>c.count))
}
view.select(0)
assert.equal(eras.length,1)
const city=view.district.group,stats=city.userData.stats
assert(city.visible)
for(const id of cityAssets.slice(3))assert(stats[id]>0,id)
assert.equal(stats['CS-012'],3)
assert(stats['CS-001']>180&&stats.Hall>=12)
assert.equal(visits.length,19)
assert.equal(cityAssets.length,69)
const items=cityAssets.slice(15)
assert.equal(items.length,54)
assert.equal(stats['CS-052'],2)
for(const number of [48,49,50,51,53,54])assert.equal(stats['CS-0'+number],undefined)
const instanceTotal=ids=>ids.reduce((n,id)=>n+stats[id],0)
console.log('new instances',instanceTotal(items),'all',instanceTotal(cityAssets.slice(3)))
for(const key of items){
 const o=city.getObjectByName(key),g=o.geometry
 g.computeBoundingBox()
 assert(!g.boundingBox.isEmpty()&&g.attributes.position.array.every(Number.isFinite),key)
 if(!['CS-023','CS-024','CS-025'].includes(key))continue
 for(let i=0;i<o.count;i++){
  const m=new T.Matrix4()
  o.getMatrixAt(i,m)
  const depths=[-.88,0,.88].map(s=>{
   const point=new T.Vector3(s*g.boundingBox.max.x,0,0).applyMatrix4(m)
   return -view.base(point.x/.08182+576,point.z/.08312+540)
  })
  assert(depths.every(v=>v>0),key+' above dry terrain')
  console.log(key,depths.map(v=>v.toFixed(3)))
 }
}
// The northern boatman stands forward of the canopy, on the passenger boat.
const last=name=>{
 const o=city.getObjectByName(name),m=new T.Matrix4()
 o.getMatrixAt(o.count-1,m)
 return m
}
const deck=new T.Vector3().setFromMatrixPosition(last('CS-021')).applyMatrix4(last('CS-024').invert())
assert(deck.x>2&&deck.x<3.36&&Math.abs(deck.z)<.47)
assert(Math.abs(deck.y-(.65+.493*(deck.x/3.82)**3))<.055)
console.log('PASS boatman on forward deck',deck.toArray())
const field=view.district.paving
assert(field.approaches.length>40)
for(const [x,z] of [[574,570],[574,574],[574,576.5],[581.46,570.94]])assert(field.clearance(x,z)<-.15)
console.log('thresholds',field.approaches.length)
const routes=[{ps:[[574,560],[574,580]],w:1.54},{ps:[[570,570],[590,570]],w:1.48},{ps:[[568,574],[574,574]],w:.56}]
const a=streetField(routes,[]),b=streetField(routes.reverse(),[])
assert(Buffer.from(a.map.image.data).equals(Buffer.from(b.map.image.data)))
for(let x=568.1;x<574.1;x+=.05)assert(a.clearance(x,574)<-.17)
a.map.dispose();b.map.dispose()
for(const obj of city.children)if(obj.isInstancedMesh)assert(obj.instanceMatrix.array.every(Number.isFinite))
for(const [name,x,z] of visits){if(!['湘江帆影','卸粮埠'].includes(name))assert(view.base(x,z)>0);console.log(name,Math.round(view.base(x,z)/.019+27))}
console.log(stats)
inspectRoute(view)
view.select(2)
assert(!view.group.children.some(g=>g.visible))
assert.equal(fringe.index,old[0]);assert.equal(canopy.index,old[1])
view.dispose()
console.log('PASS original landscape restored')
