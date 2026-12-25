import assert from 'node:assert/strict'
import {readFileSync as read} from 'node:fs'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {AnimationMixer,LoopOnce,Vector3} from 'three'
const expected={
 'ENV-047':['林间微风','阵风'],
 'ENV-048':['悠闲放牧','抬头张望','低头采食','甩尾驱蝇']
}
for(const [id,names] of Object.entries(expected)){
 const b=read('assets/'+id+'.glb')
 const {scene,animations}=await new GLTFLoader().parseAsync(b.buffer.slice(b.byteOffset,b.byteOffset+b.length),'')
 assert.deepEqual(animations.map(c=>c.name),names)
 const mixer=new AnimationMixer(scene),meshes=[]
 let total=0
 scene.traverse(o=>{
  if(!o.isMesh)return
  const g=o.geometry
  total+=g.index.count/3
  if(!o.isSkinnedMesh){
   assert.match(o.material.name,/^(蹄角|Base|Wood|rope)/)
   return
  }
  const weights=g.attributes.skinWeight,indices=g.attributes.skinIndex
  for(let i=0;i<weights.count;i++){
   let sum=0
   for(let j=0;j<4;j++){
    const w=weights.array[i*4+j]
    assert.ok(w>=0&&w<=1)
    assert.ok(indices.array[i*4+j]<o.skeleton.bones.length)
    sum+=w
   }
   assert.ok(Math.abs(sum-1)<1e-5)
  }
  meshes.push(o)
 })
 assert.ok(total<30000)
 for(const clip of animations){
  for(const t of clip.tracks){
   const n=t.getValueSize()
   assert.deepEqual(t.values.slice(0,n),t.values.slice(-n))
   assert.ok(t.values.every(Number.isFinite))
  }
  const action=mixer.clipAction(clip).setLoop(LoopOnce,1)
  action.clampWhenFinished=true;action.play();action.paused=true
  const v=new Vector3(),p=new Vector3(),samples=clip.duration*24
  let jump=0
  const history=meshes.map(o=>o.geometry.attributes.position.array.slice()),dist={}
  for(let frame=0;frame<=samples;frame++){
   action.time=clip.duration*frame/samples;mixer.update(0);scene.updateMatrixWorld(true)
   for(const [index,o] of meshes.entries()){
    const name=o.material.name,a=o.geometry.attributes.position,last=history[index]
    for(let i=0;i<a.count;i++){
     o.getVertexPosition(i,v)
     assert.ok(Number.isFinite(v.lengthSq()))
     if(frame)jump=Math.max(jump,v.distanceTo(p.fromArray(last,3*i)))
     v.toArray(last,3*i)
     const delta=v.distanceTo(p.fromBufferAttribute(a,i))
     dist[name]=Math.max(dist[name]||0,delta)
     if(name.startsWith('Trunk')&&p.y<=.70)assert.ok(delta<.00001)
     if(name.startsWith('战马')){
      if(p.y<.2&&p.z<2)assert.ok(delta<.00001)
      assert.ok(v.y>-.005,'muzzle below ground')
     }
    }
   }
  }
  if(id==='ENV-047')assert.ok(dist['Leaf · 春梢']>.1)
  else for(const m of ['战马 · 赤骝','战马 · 青骢','鬃毛 · 墨','鬃毛 · 银灰'])assert.ok(dist[m]>.03,m)
  assert.ok(jump<.28,'unexpected movement between samples')
  console.log(id,clip.name,samples+1,'samples, peak displacement per frame',jump.toFixed(3))
  mixer.stopAllAction()
 }
}
