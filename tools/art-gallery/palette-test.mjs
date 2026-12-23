import assert from 'node:assert/strict'
import {readFileSync as read} from 'node:fs'
import {gunzipSync} from 'node:zlib'
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
import {makePalette} from './src/palette.js'
globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:128,height:128,close(){}})
const loader=new GLTFLoader(),catalog=JSON.parse(read('catalog.json','utf8'))
const parse=async id=>{const b=gunzipSync(read('out/'+id+'.glb.gz'));return (await loader.parseAsync(b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength),'')).scene}
const state=o=>{const data=[];o.traverse(m=>{if(m.isMesh){const a=m.geometry.getAttribute('color');if(a)data.push(Array.from(a.array));for(const mat of [].concat(m.material||[]))if(mat.color)data.push([mat.color.r,mat.color.g,mat.color.b])}});return data}
let total=0,vertex=0,texture=0
for(const entry of catalog){
 const model=await parse(entry.model||entry.id),palette=makePalette(model,()=>{})
 assert.ok(palette.rows.length>0,entry.id+' palette available');const before=state(model),r=palette.rows[0],chosen=r.original==='#ff00ff'?'#00ff00':'#ff00ff'
 const applied=palette.apply({[r.id]:chosen});assert.equal(applied[r.id],chosen)
 if(r.id.startsWith('v:')){assert.notDeepEqual(state(model),before,entry.id+' vertex colors change');vertex++}
 else{let mapped=false;model.traverse(m=>{for(const mat of [].concat(m.material||[]))if(mat.map)mapped=true});if(mapped)texture++;else assert.notDeepEqual(state(model),before,entry.id+' material changes')}
 palette.apply({});assert.deepEqual(state(model),before,entry.id+' restore exact original values')
 assert.deepEqual(palette.apply({'unknown':'#fff',[r.id]:'invalid'}),{})
 total++
}
const m1=await parse('MAP-130'),m2=await parse('MAP-130'),p1=makePalette(m1,()=>{}),p2=makePalette(m2,()=>{})
assert.ok(p1.rows.some(x=>x.id==='roof'));assert.ok(p1.rows.some(x=>x.id==='flag'))
const other=state(m2);p1.apply({flag:'#ff0000',roof:'#ff0000'});assert.deepEqual(p2.get(),{});assert.deepEqual(state(m2),other)
console.log('PASS',total,'loaded GLBs with editable palette; vertex first',vertex,'textured material first',texture,'reset and independent parsing')
