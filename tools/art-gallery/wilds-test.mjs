import {readFileSync as read} from 'node:fs'
import assert from 'node:assert/strict'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {makePalette} from './src/palette.js'
import {Box3} from 'three'
import {finish} from './src/finish.js'
const catalog=JSON.parse(read('catalog.json'))
for(const id of ['ENV-045','ENV-046','ENV-047','ENV-048']){
 const entry=catalog.find(m=>m.id===id)
 const b=read('assets/'+id+'.glb')
 const {scene}=await new GLTFLoader().parseAsync(b.buffer.slice(b.byteOffset,b.byteOffset+b.length),'')
 scene.updateMatrixWorld(true)
 const stats=finish(scene,id,new Box3().setFromObject(scene))
 const palette=makePalette(scene,()=>{},entry.paletteLabels)
 const labels=palette.rows.map(r=>r.label)
 assert.deepEqual(labels,Object.values(entry.paletteLabels))
 assert.ok(stats['植被']&&stats['木材'])
 let tris=0, bodies=0,hooves=0
 const saved=[],feet=[],skins=[]
 scene.traverse(o=>{
  if(!o.isMesh)return
  const g=o.geometry, p=g.attributes.position, ix=g.index.array
  assert.ok([...p.array].every(Number.isFinite))
  assert.ok([...ix].every(i=>i<p.count))
  tris+=ix.length/3
  saved.push([g,g.attributes.color.array.slice()])
  if(!/^(战马|蹄角)/.test(o.material.name))return
  const parent=Array.from({length:p.count},(_,i)=>i)
  function root(i){while(parent[i]!==i){parent[i]=parent[parent[i]];i=parent[i]}return i}
  const join=(a,b)=>parent[root(a)]=root(b)
  for(let i=0;i<ix.length;i+=3){join(ix[i],ix[i+1]);join(ix[i],ix[i+2])}
  const parts=new Set(Array.from(ix,root)).size
  if(o.material.name==='蹄角'){
   hooves=parts
   for(const part of new Set(Array.from(ix,root))){
    const v=[...new Set(ix)].filter(i=>root(i)===part)
    feet.push([v.reduce((s,i)=>s+p.getX(i),0)/v.length,v.reduce((s,i)=>s+p.getZ(i),0)/v.length])
   }
  }
  else {
   // Ears, lids and nostril rims share the coat material. Only one connected
   // skin must span the back, muzzle and all four pasterns.
   const counts=new Map()
   for(const i of new Set(ix))counts.set(root(i),(counts.get(root(i))||0)+1)
   const [[body,n],...details]=[...counts].sort((a,b)=>b[1]-a[1])
   assert.deepEqual(details.map(([,size])=>size),id==='ENV-048'?[35,35,35,35,15,15]:[84,84,63,63,30,30])
   assert.equal(n+details.reduce((s,[,size])=>s+size,0),p.count)
   // Check the four lower legs against actual hoof locations. The grazing
   // muzzle can also intersect this section, well away from the hooves.
   const points=[]
   for(let i=0;i<p.count;i++)if(root(i)===body&&p.getY(i)<.127)points.push([p.getX(i),p.getZ(i)])
   skins.push(points)
   bodies++
  }
 })
 if(id==='ENV-046'||id==='ENV-048'){assert.equal(bodies,2);assert.equal(hooves,8)
  const close=(points,[x,z])=>points.some(([a,b])=>Math.hypot(a-x,b-z)<.077)
  for(const foot of feet)assert.equal(skins.filter(body=>close(body,foot)).length,1)
  for(const body of skins)assert.equal(feet.filter(foot=>close(body,foot)).length,4)
  assert.ok(stats['马毛']&&stats['毛发'])}
 palette.apply({[palette.rows[0].id]:'#258ea3'})
 assert.ok(saved.some(([g,a])=>!a.every((v,i)=>g.attributes.color.array[i]===v)))
 palette.apply({})
 for(const [g,a] of saved)assert.deepEqual(g.attributes.color.array,a)
 console.log(id,{tris,bodies,hooves,labels})
}
