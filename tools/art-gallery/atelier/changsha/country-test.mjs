import {readFileSync as read} from 'node:fs'
import {createHash} from 'node:crypto'
import {strict as assert} from 'node:assert'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {Box3} from 'three'
import {cityAssets,visits} from '../../src/changsha.js'
const cards=JSON.parse(read('catalog.json')).filter(m=>m.folder==='长沙模型库')
const rows=JSON.parse(read('atelier/changsha/country.json')),hashes=new Set()
assert.equal(cards.length,72)
assert.equal(rows.length,45)
let tris=0
for(const [i,row] of rows.entries()){
 const {id,name,triangles}=row
 assert.equal(id,'CS-'+String(i+28).padStart(3,'0'))
 assert.equal(cards.find(m=>m.id===id)?.name,name)
 const bytes=read('assets/'+id+'.glb')
 hashes.add(createHash('sha256').update(bytes).digest('hex'))
 const {scene}=await new GLTFLoader().parseAsync(new Uint8Array(bytes).buffer,'')
 const bounds=new Box3().setFromObject(scene)
 assert(!bounds.isEmpty()&&bounds.min.y<.22&&bounds.max.y>0,id)
 let n=0
 for(const {geometry:g} of scene.children){
  for(const a of Object.values(g.attributes))assert(a.array.every(Number.isFinite),id)
  assert(g.index.array.every(v=>v<g.attributes.position.count))
  n+=g.index.count/3
 }
 console.log(id,name,n,cityAssets.includes(id)?'地图':'馆藏')
 assert(n>0&&n<=triangles,id+' triangle budget')
 tris+=n
}
assert.equal(hashes.size,45)
for(const file of ['src/ui.html','atelier/changsha/review.html']){
 const content=read(file,'utf8')
 let last=-1
 for(const [name] of visits){
  const n=content.indexOf(name,last+1)
  assert(n>last,file+' '+name)
  last=n
 }
}
console.log('PASS 45 distinct models',tris,'triangles, 19 viewpoints')
