globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:512,height:256,close(){}})
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {createHash} from 'node:crypto'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {AnimationMixer, Matrix4, LoopOnce} from 'three'

const dir=process.env.RIG_DIR
let worst=0,frames=0
for(let k=0;k<7;k++){
 const file=fs.readFileSync('assets/HEX-0'+(43+k)+'.glb')
 const {scene,animations}=await new GLTFLoader().parseAsync(file.buffer.slice(file.byteOffset,file.byteOffset+file.length),'')
 const meshes=[]
 scene.traverse(o=>{if(o.isMesh)meshes.push(o)})
 assert(meshes.length && meshes.every(o=>o.isSkinnedMesh))
 const {bones,boneInverses}=meshes[0].skeleton
 for(const o of meshes){
  const {skinWeight:w,skinIndex:j}=o.geometry.attributes
  for(let i=0;i<w.count;i++){
   assert(Math.abs(w.getX(i)+w.getY(i)-1)<1e-5)
   assert(j.getX(i)<bones.length && j.getY(i)<bones.length)
  }
 }
 assert.equal(animations.length,[5,6,6,7,6,6,6][k])
 const mixer=new AnimationMixer(scene)
 const bin=dir&&fs.readFileSync(dir+'/medium_'+k+'_motion.bin')
 const offset=bin&&4+bin.readUInt32LE(0)
 if(bin){
  const header=JSON.parse(bin.subarray(4,offset))
  assert.equal(header.source,createHash('sha256').update(file).digest('hex'))
  assert.equal(header.steps,50)
  assert.equal(header.joints,bones.length)
  assert.deepEqual(header.clips,animations.map(a=>[a.name,a.duration]))
 }
 const signatures=new Set()
 for(const [i,clip] of animations.entries()){
  mixer.stopAllAction()
  const act=mixer.clipAction(clip).reset().setLoop(LoopOnce,1).play()
  act.paused=act.clampWhenFinished=true
  const poses=new Set()
  for(let t=0;t<=50;t++){
   act.time=clip.duration*t/50
   mixer.update(0)
   scene.updateMatrixWorld(true)
   const pose=[]
   bones.forEach((b,j)=>{
    const m=new Matrix4().multiplyMatrices(b.matrixWorld,boneInverses[j])
    for(let r=0;r<3;r++)for(let c=0;c<4;c++){
     const v=m.elements[c*4+r]
     assert(Number.isFinite(v))
     pose.push(Math.round(v*1000))
     if(bin){
      const index=(((i*51+t)*bones.length+j)*3+r)*4+c
      worst=Math.max(worst,Math.abs(bin.readFloatLE(offset+index*4)-v))
     }
    }
   })
   poses.add(pose.join(','))
   frames++
  }
  assert(poses.size>5,clip.name)
  signatures.add([...poses].join('|'))
 }
 assert.equal(signatures.size,animations.length)
 console.log('PASS',k,bones.length,animations.map(x=>x.name).join('/'))
}
if(dir)assert(worst<.00001,String(worst))
console.log('PASS',frames,'poses',dir?'max component delta '+worst:'GLB only')
