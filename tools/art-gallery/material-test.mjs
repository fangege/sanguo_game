import assert from 'node:assert/strict'
import fs from 'node:fs'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {Box3} from 'three'
import {finish} from './src/finish.js'
import {makePalette} from './src/palette.js'
globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:256,height:256,close(){}})
const list=JSON.parse(fs.readFileSync('catalog.json'))
const report=[]
for(const entry of list){
 const id=entry.model||entry.id
 const b=fs.readFileSync('assets/'+id+'.glb')
 const {scene,animations}=await new GLTFLoader().parseAsync(b.buffer.slice(b.byteOffset,b.byteOffset+b.length),'')
 scene.updateMatrixWorld(true)
 const stats=finish(scene,id,new Box3().setFromObject(scene))
 assert(Object.keys(stats).some(k=>k!=='保留原材质'),id)
 const p=makePalette(scene,()=>{})
 const keys=[]
 scene.traverse(o=>{if(o.isMesh)keys.push(o.geometry.attributes.surfaceKind.array.slice())})
 p.apply(Object.fromEntries(p.rows.map(r=>[r.id,'#2af1ed'])))
 scene.traverse(o=>{if(o.isMesh)assert.deepEqual(o.geometry.attributes.surfaceKind.array,keys.shift())})
 p.apply({})
 report.push({id,name:entry.name,stats,animations:animations.length,colors:p.rows.length})
}
assert.equal(new Set(report.map(x=>x.id)).size,307)
if(process.argv[2])fs.writeFileSync(process.argv[2],JSON.stringify(report,null,2))
console.log('PASS',report.length,'material masks, recolor isolation')
