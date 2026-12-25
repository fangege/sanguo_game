import assert from 'node:assert/strict'
import {readFileSync as read} from 'node:fs'
import {createHash} from 'node:crypto'
import {gunzipSync} from 'node:zlib'
import {AnimationMixer,LoopOnce} from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {assemble} from './src/assemble.mjs'
globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:314,height:314,close(){}})
const catalog=JSON.parse(read('catalog.json')).filter(x=>x.id.startsWith('HERO-'))
const solo=catalog.filter(m=>m.references.length===1)
assert.equal(solo.length,52)
assert.equal(catalog.length,67)
const refs=catalog.flatMap(m=>m.references)
assert.equal(refs.length,400)
assert.equal(new Set(refs.map(r=>r.name)).size,400)
assert.deepEqual(refs.map(r=>r.id).sort(),Array.from({length:400},(_,i)=>'HERO-'+String(i+1).padStart(3,'0')))
for(const name of JSON.parse(read('../../data/rules.json')).renowned)assert(solo.some(m=>m.references[0].name===name),name)
const hash=b=>createHash('sha256').update(b).digest('hex')
const faces=new Set(),meshes=new Set(),counts=[]
const raw=id=>Uint8Array.from(gunzipSync(read('out/'+id+'.glb.gz'))).buffer
let poses=0,clips=0
for(const m of catalog){
 const bytes=m.recipeBase?assemble(raw(m.recipeBase),raw(m.id)):raw(m.id)
 assert.equal(hash(Buffer.from(bytes)),hash(read('assets/'+m.id+'.glb')))
 const v=new DataView(bytes),offset=20+v.getUint32(12,true)
 const json=JSON.parse(new TextDecoder().decode(new Uint8Array(bytes,20,offset-20)))
 const img=json.bufferViews[json.images[0].bufferView]
 faces.add(hash(new Uint8Array(bytes,offset+8+img.byteOffset,img.byteLength)))
 const {scene,animations}=await new GLTFLoader().parseAsync(bytes,'')
 let triangles=0
 const hoof=[],bones=new Set()
 scene.traverse(n=>{
  if(!n.isMesh)return
  assert(n.isSkinnedMesh)
  const g=n.geometry
  triangles+=g.index.count/3
  if(n.material.map)meshes.add(hash(g.attributes.position.array))
  if(n.material.name==='蹄角')hoof.push(n.parent.name)
  assert(g.attributes.position.array.every(Number.isFinite))
  assert(g.attributes.normal.array.every(Number.isFinite))
  assert(g.index.array.every(i=>i<g.attributes.position.count))
  assert(g.attributes.skinIndex.array.every(i=>i<n.skeleton.bones.length))
  n.skeleton.bones.forEach(b=>bones.add(b))
 })
 counts.push(triangles)
 assert.deepEqual(hoof.sort(),['Fore_L','Fore_R','Hind_L','Hind_R'])
 assert(scene.getObjectByName('J_gaze')&&m.portrait)
 const mixer=new AnimationMixer(scene)
 for(const name of ['待机','慢走','奔跑','冲锋','受击','扬蹄'])assert(animations.some(a=>a.name===name))
 for(const a of animations){
  clips++
  const act=mixer.clipAction(a).setLoop(LoopOnce,1).play()
  act.clampWhenFinished=true
  let first,changed=false
  for(let i=0;i<=16;i++){
   act.time=a.duration*i/16;mixer.update(0);scene.updateMatrixWorld(true)
   const p=[...bones].flatMap(b=>b.matrixWorld.elements)
   assert(p.every(Number.isFinite))
   if(!i)first=p
   else if(p.some((v,j)=>Math.abs(v-first[j])>.0001))changed=true
   poses++
  }
  assert(changed,m.id+' '+a.name)
  act.stop()
 }
}
assert.equal(faces.size,67)
assert.equal(meshes.size,67)
console.log({models:catalog.length,names:refs.length,faces:faces.size,headMeshes:meshes.size,clips,poses,low:Math.min(...counts),high:Math.max(...counts)})
