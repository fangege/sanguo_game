globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:512,height:256,close(){}})
// Pass the unmodified private V1.12.0 roster directory as the first argument.
import fs from 'node:fs'
import path from 'node:path'
import assert from 'node:assert/strict'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {makePalette} from './src/palette.js'
const read=async(file)=>{
 const b=fs.readFileSync(file)
 const {scene,animations}=await new GLTFLoader().parseAsync(b.buffer.slice(b.byteOffset,b.byteOffset+b.length),'')
 return {scene,animations}
}
const catalog=JSON.parse(fs.readFileSync('catalog.json','utf8'))
const colors=scene=>{
 const values=[]
 scene.traverse(o=>{if(o.isMesh)values.push(o.geometry.attributes.color.array)})
 return Buffer.concat(values.map(a=>Buffer.from(a.buffer,a.byteOffset,a.byteLength)))
}
let total=0,tracks=0,clips=0
for(let n=43;n<=49;n++){
 const id='HEX-0'+n,file=id+'.glb',labels=catalog.find(x=>x.id===id).paletteLabels
 const old=await read(path.join(process.argv[2],file)),current=await read(path.join('assets',file))
 const a=makePalette(old.scene,()=>{},labels),b=makePalette(current.scene,()=>{},labels)
 const before=Buffer.from(colors(current.scene))
 assert.deepEqual(b.rows.slice(0,a.rows.length),a.rows,id+' old channel ID, label, order and default color')
 assert.equal(b.rows.length,a.rows.length)
 for(const row of b.rows){
   const choice={[row.id]:'#28ee53'}
   assert.deepEqual(b.apply(choice),choice)
   assert(!colors(current.scene).equals(before),id+' '+row.label)
   b.apply({});assert(colors(current.scene).equals(before))
 }
 const preset=Object.fromEntries(a.rows.map(r=>[r.id,'#f97115']))
 assert.deepEqual(b.apply(preset),preset)
 total+=a.rows.length
 assert.equal(old.animations.length,current.animations.length)
 old.animations.forEach((clip,i)=>{
  const next=current.animations[i]
  assert.equal(next.name,clip.name)
  assert.equal(next.duration,clip.duration)
  for(const t of next.tracks){
   assert.equal(t.times.length,51)
   assert(t.values.every(Number.isFinite))
   assert(t.times.every((v,i,a)=>i===0?v===0:v>a[i-1]))
   tracks++
  }
  if(n===47||n===48){
   const names=new Set(next.tracks.map(t=>t.name))
   if(['奔跑','冲锋'].includes(next.name)){
    for(let leg=0;leg<4;leg++)assert(names.has('Hoof'+leg+'.quaternion'))
   }
  }
  clips++
 })
 console.log(id,a.rows.length,'→',b.rows.length,'OK')
}
console.log('PASS',total,'original color channels',clips,'animations',tracks,'tracks verified')
