import * as T from 'three'
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
import {readFileSync as read} from 'node:fs'
import assert from 'node:assert/strict'
const a=await new GLTFLoader().parseAsync(new Uint8Array(read('assets/CS-123.glb')).buffer,'')
const m=new T.AnimationMixer(a.scene)
const bones=[],shoes=[],hat=[],greens=[]
let count=0
a.scene.traverse(o=>{
 if(o.isBone)bones.push(o)
 if(!o.isMesh)return
 assert(o.isSkinnedMesh)
 count+=o.geometry.index.count/3
 if(o.material.name==='鞋底')shoes.push(o)
 if(o.material.name==='斗笠'&&o.parent.name.startsWith('Hat'))hat.push(o)
 if(['叶脉','菜叶'].includes(o.material.name))greens.push(o)
})
console.log('triangles',count,'bones',bones.length)
assert(count<32000&&bones.length===16&&shoes.length&&hat.length&&greens.length)
const point=new T.Vector3()
function positions(objects,visit){
 for(const o of objects){
  for(let i=0;i<o.geometry.attributes.position.count;i++){
   o.getVertexPosition(i,point).applyMatrix4(o.matrixWorld)
   visit(point)
  }
 }
}
const at=name=>a.scene.getObjectByName(name).getWorldPosition(new T.Vector3())
assert.deepEqual(a.animations.map(x=>x.name).sort(),['待机','招呼','赶集'].sort())
for(const clip of a.animations){
 const x=m.clipAction(clip).setLoop(T.LoopOnce,1).play()
 x.clampWhenFinished=true
 const stats={floor:1,contact:0,hand:0,feet:[0,0],gap:1}
 let first
 for(let i=0;i<=48;i++){
  m.setTime(i*clip.duration/48)
  a.scene.updateMatrixWorld(true)
  let bottom=[1,1],top=-1,brim=9
  positions(shoes,p=>{const j=p.x>0?1:0;bottom[j]=Math.min(p.y,bottom[j])})
  positions(hat,p=>{brim=Math.min(brim,p.y)})
  positions(greens,p=>{top=Math.max(top,p.y)})
  stats.floor=Math.min(stats.floor,...bottom)
  stats.contact=Math.max(stats.contact,Math.min(...bottom))
  stats.gap=Math.min(stats.gap,brim-top)
  stats.hand=Math.max(stats.hand,at('Palm1').y)
  stats.feet=bottom.map((y,j)=>Math.max(y,stats.feet[j]))
  if(!i)first=bones.map(o=>o.matrixWorld.clone())
  if(i===48)for(const [j,o] of bones.entries())
   assert(o.matrixWorld.elements.every((v,k)=>Math.abs(v-first[j].elements[k])<.0002),clip.name+' loop '+o.name)
 }
 console.log(clip.name,stats)
 assert(stats.floor>-.003&&stats.contact<.006&&stats.gap>.02)
 if(clip.name==='招呼')assert(stats.hand>1.33)
 if(clip.name==='赶集')assert(stats.feet.every(y=>y>.025))
 x.stop()
}
