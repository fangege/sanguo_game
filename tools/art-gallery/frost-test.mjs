import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {Box3,Vector3} from 'three'
import {finish} from './src/finish.js'
import {makePalette} from './src/palette.js'
const src=readFileSync('assets/HERO-401.glb')
async function load(){
 const {scene,animations}=await new GLTFLoader().parseAsync(src.buffer.slice(src.byteOffset,src.byteOffset+src.length),'')
 assert.equal(animations.length,0)
 scene.updateMatrixWorld()
 return scene
}
const o=await load()
const hoof=new Map()
let tris=0,verts=0
o.traverse(n=>{
 if(!n.isMesh)return
 const g=n.geometry
 assert(g.attributes.position.array.every(Number.isFinite))
 assert(g.attributes.normal.array.every(Number.isFinite))
 assert(g.index.array.every(i=>i<g.attributes.position.count))
 tris+=g.index.count/3;verts+=g.attributes.position.count
 if(n.material.name==='蹄角'){
  assert(!hoof.has(n.parent.name))
  hoof.set(n.parent.name,new Box3().setFromObject(n).getCenter(new Vector3()))
 }
})
assert.deepEqual([...hoof.keys()].sort(),['Fore_L','Fore_R','Hind_L','Hind_R'])
for(const [name,p] of hoof){
 assert.equal(p.x>0,name.endsWith('L'))
 for(const q of hoof.values()){
  if(p===q)continue
  // Separate hoof centres in side and three-quarter projections.
  for(const angle of [0,Math.atan(.68)]){
   const dx=(p.x-q.x)*Math.sin(angle)-(p.z-q.z)*Math.cos(angle)
   assert(Math.hypot(dx,p.y-q.y)>.14)
  }
 }
}
assert.equal(tris,75906)
function palette(scene){
 finish(scene,'HERO-401',new Box3().setFromObject(scene))
 return makePalette(scene,()=>{})
}
const a=palette(o),b=palette(await load())
assert.equal(a.rows.length,21)
const {id,original}=a.rows.find(x=>x.label.startsWith('披风'))
assert.equal(a.apply({[id]:'#892a30'})[id],'#892a30')
assert.deepEqual(b.get(),{})
a.apply({})
assert.deepEqual(a.get(),{})
assert.equal(a.rows.find(x=>x.id===id).original,original)
console.log('PASS',tris,verts,hoof.size,a.rows.length)
