import assert from 'node:assert/strict'
import {readFileSync as read} from 'node:fs'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {Box3,Vector3,MeshStandardMaterial} from 'three'
import {finish} from './src/finish.js'
import {makePalette} from './src/palette.js'
import {createHash} from 'node:crypto'
globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:512,height:512,close(){}})
const catalog=JSON.parse(read('catalog.json')),ids=Array.from({length:6},(_,i)=>'ENV-0'+(49+i)),hashes=new Set(),proportions=[]
for(const id of ids){
 const entry=catalog.find(m=>m.id===id);assert(entry&&entry.themes.length===3&&entry.references.length===0)
 const b=read('assets/'+id+'.glb');hashes.add(createHash('sha256').update(b).digest('hex'))
 const {scene,animations}=await new GLTFLoader().parseAsync(b.buffer.slice(b.byteOffset,b.byteOffset+b.length),'')
 scene.updateMatrixWorld(true);const box=new Box3().setFromObject(scene),size=box.getSize(new Vector3());assert(Math.abs(box.min.y)<.001);assert(size.y>0&&size.x>0&&size.z>0)
 const stats=finish(scene,id,box);assert(stats['石材']&&stats['植被']);assert.equal(animations.length,0)
 const geos=[];let triangles=0,parts=0
 scene.traverse(o=>{if(!o.isMesh)return;parts++;assert(o.material instanceof MeshStandardMaterial);assert.equal(o.material.metalness,0);assert(o.material.roughness>.9);assert(o.material.map);const g=o.geometry,p=g.attributes.position,uv=g.attributes.uv,ix=g.index.array;assert(uv&&uv.count===p.count);assert([...p.array].every(Number.isFinite));assert([...uv.array].every(x=>Number.isFinite(x)&&x>=0&&x<=1));assert([...ix].every(i=>i<p.count));assert(g.attributes.normal.array.every(Number.isFinite));assert(o.material.name.startsWith('Base')?o.material.normalMap:o.material.alphaTest>.3);triangles+=ix.length/3;geos.push(g)})
 assert.equal(parts,4);assert(triangles>=20000&&triangles<=65000,`${id} ${triangles}`)
 const p=makePalette(scene,()=>{},entry.paletteLabels),colors=geos.map(g=>g.attributes.color.array.slice());assert.deepEqual(p.rows.map(r=>r.label),Object.values(entry.paletteLabels));p.apply({[p.rows[0].id]:'#8b635a'});assert(geos.some((g,i)=>!g.attributes.color.array.every((v,j)=>v===colors[i][j])));p.apply({});geos.forEach((g,i)=>assert.deepEqual(g.attributes.color.array,colors[i]))
 proportions.push(size.y/size.x);console.log(id,{triangles,materials:parts,bytes:b.length,ratio:+(size.y/size.x).toFixed(2),colors:p.rows.map(r=>r.label)})
}
assert.equal(hashes.size,6);assert(proportions[0]<.8&&proportions[2]>1.2&&proportions[4]>1.2);console.log('PASS six distinct grounded karst meshes, alpha leaf maps, normal mapped stone, medium topology, four palette channels and reset')
