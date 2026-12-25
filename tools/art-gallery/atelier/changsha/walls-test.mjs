import {readFileSync as read} from 'node:fs'
import assert from 'node:assert/strict'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {buildWalls,eras} from '../../src/linxiang.js'
const [terrain,...parts]=await Promise.all(['SCENE-002','CITY-001','CITY-002','CITY-003'].map(async id=>{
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
const before=parts.map(p=>p.children.map(c=>c.name))
assert.deepEqual(before.map(g=>g.length),[3,2,2])
for(const [i,era] of eras.entries()){
 view.select(i)
 const group=view.group.children[i],names=era.gates.flat().map(g=>g[1])
 assert.equal(view.group.children.filter(g=>g.visible).length,1)
 assert(group.visible)
 assert.deepEqual(names,i?['湘春门','新开门','小吴门','浏阳门','正南门','德润门','临湘门','草场门','通货门']:['北','东','南','西'])
 let area=0
 for(let k=0;k<era.ring.length;k++){
  const [x,z]=era.ring[k], [u,v]=era.ring[(k+1)%era.ring.length]
  area+=x*v-u*z
 }
 for(const [family,part] of parts.entries())for(const source of part.children){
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
view.select(2)
assert(!view.group.children.some(g=>g.visible))
assert.equal(fringe.index,old[0]);assert.equal(canopy.index,old[1])
view.dispose()
console.log('PASS original landscape restored')
