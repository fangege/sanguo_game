import {deflateSync} from 'node:zlib'
// Run in the game checkout. Node 22+, Three.js with its MeshoptSimplifier.
// node tools/gallery5230.mjs ../gallery/tools/art-gallery
import {readFileSync as read,writeFileSync as write,mkdirSync} from 'node:fs'
import {createHash} from 'node:crypto'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {MeshoptSimplifier as opt} from 'three/examples/jsm/libs/meshopt_simplifier.module.js'
import {AnimationMixer,LoopOnce,Color} from 'three'
import assert from 'node:assert/strict'
globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:256,height:256,close(){}})
await opt.ready
const src=process.argv[2],out='game/gallery/'
mkdirSync(out,{recursive:true})
const catalog=JSON.parse(read(src+'/catalog.json'))
const indexed={},tracks=new Map(),stats={}
const bytes=a=>Buffer.from(a.buffer,a.byteOffset,a.byteLength)
const uint=(...a)=>bytes(new Uint32Array(a))
function header(obj){
 const h=Buffer.from(JSON.stringify(obj))
 return Buffer.concat([uint(h.length),h])
}
function motion(scene,clips,rig,base){
 const times=48,matrices=[]
 const actor=new AnimationMixer(scene)
 for(const clip of clips){
  const action=actor.clipAction(clip).reset().setLoop(LoopOnce,1).play()
  action.clampWhenFinished=action.paused=true
  for(let i=0;i<=times;i++){
   action.time=clip.duration*i/times
   actor.update(0);scene.updateMatrixWorld(true);rig.update()
   const b=rig.boneMatrices
   for(let j=0;j<rig.bones.length;j++)
    for(let row=0;row<3;row++)
     for(let k=0;k<4;k++)matrices.push(b[16*j+4*k+row])
  }
  action.stop()
 }
 assert(matrices.every(Number.isFinite))
 const pack=Buffer.concat([header({joints:rig.bones.length,steps:times,clips:clips.map(c=>[c.name==='突刺'?'进击':c.name,c.duration])}),bytes(new Float32Array(matrices))])
 const digest=createHash('sha256').update(pack).digest('hex')
 if(!tracks.has(base)){
  tracks.set(base,digest)
  write(out+base+'-clips.bin',pack)
 }
 assert.equal(tracks.get(base),digest,base+' mismatched track library')
}
function surface(name,face){
 if(face)return 20
 for(const [pattern,type] of [[/肤色|面部/,12],[/缰绳|皮带/,2],[/^战马/,3],[/金|铜|gold|bronze/,5],[/钢|银|甲|锁|iron/,4],[/须|发|鬃/,11],[/木柄|wood/,6],[/鞍毯|披风|外袍|flag/,1],[/石墙|stone/,14],[/roof/,8]])
  if(pattern.test(name))return type
 return 0
}
function bake(parts,hero,near){
 const pts=[],norm=[],col=[],joints=[],blend=[],tex=[],indices=[]
 for(const n of parts){
  const g=n.geometry,a=g.attributes,p=a.position,normal=a.normal,c=a.color,w=a.skinWeight,j=a.skinIndex
  const mat=n.material,base=mat.color.clone(),face=!!mat.map
  if(!hero&&!c)base.convertLinearToSRGB()
  const kind=surface(mat.name,face)
  let ix=g.index?.array||Uint32Array.from({length:p.count},(_,i)=>i)
  if(hero||!near){
   const ratio=hero?(face?(near?.52:.11):(near?.152:.029)):.48
   const target=3*Math.max(4,Math.floor(ix.length*ratio/3))
   if(target<ix.length){
    const [small]=opt.simplify(ix,p.array,3,target,near?.055:.14,['Prune'])
    if(small.length)ix=small
   }
  }
  const map=new Int32Array(p.count).fill(-1)
  const pigment=new Color()
  function index(i){
   if(map[i]>=0)return map[i]
   map[i]=pts.length/3
   pts.push(p.getX(i),p.getY(i),p.getZ(i))
   norm.push(normal.getX(i),normal.getY(i),normal.getZ(i))
   pigment.copy(base)
   if(c){pigment.r*=c.getX(i);pigment.g*=c.getY(i);pigment.b*=c.getZ(i)}
   if(hero)pigment.convertLinearToSRGB()
   for(const v of [pigment.r,pigment.g,pigment.b])col.push(Math.min(255,Math.round(v*255)))
   col.push(kind)
   if(hero){
    assert(w.getZ(i)===0&&w.getW(i)===0&&Math.abs(w.getX(i)+w.getY(i)-1)<.005)
    joints.push(j.getX(i),0);blend.push(j.getY(i),w.getY(i))
    tex.push(face?a.uv.getX(i):0,face?a.uv.getY(i):0)
   }
   return map[i]
  }
  // glTF uses counterclockwise front faces. Godot uses clockwise.
  for(let i=0;i<ix.length;i+=3)indices.push(index(ix[i]),index(ix[i+2]),index(ix[i+1]))
 }
 assert(pts.every(Number.isFinite)&&norm.every(Number.isFinite)&&tex.every(Number.isFinite))
 const data=Buffer.concat([uint(pts.length/3,indices.length),bytes(new Float32Array(pts)),bytes(new Float32Array(norm)),bytes(Float32Array.from(col,x=>x/255)),
   ...[joints,blend,tex].map(a=>bytes(new Float32Array(a))),bytes(new Uint32Array(indices))])
 return [data,indices.length/3]
}
for(const entry of catalog){
 const {id,recipeBase}=entry,hero=id.startsWith('HERO-')
 if(!hero&&!/^(PASS-(004|100|101)|PORT-00[123]|MAP-(002|003|005|008|023|10[0-5]|11[6-9]|12[0-6]|13[1-4]))$/.test(id))continue
 const buffer=Uint8Array.from(read(src+'/assets/'+id+'.glb')).buffer
 const {scene,animations,parser}=await new GLTFLoader().parseAsync(buffer,'')
 scene.updateMatrixWorld(true)
 const parts=[]
 scene.traverse(n=>{
  if(!n.isMesh)return
  if(!hero)n.geometry.applyMatrix4(n.matrixWorld)
  parts.push(n)
 })
 if(hero){
  const base=recipeBase||id
  motion(scene,animations,parts[0].skeleton,base)
  const jpg=await parser.getDependency('bufferView',parser.json.images[0].bufferView)
  write(out+id+'-face.bin',Buffer.from(jpg))
  for(const r of entry.references){
   assert(!indexed[r.name]);indexed[r.name]=[id,base]
  }
 }
 const sizes=[]
 for(const lod of ['near','far']){
  const [data,count]=bake(parts,hero,lod==='near')
  write(out+id+'-'+lod+'.bin',Buffer.concat([uint(data.length),deflateSync(data)]));sizes.push(count)
 }
 stats[id]=sizes
 console.log(id,...sizes)
}
assert.equal(Object.keys(indexed).length,400)
assert.equal(tracks.size,3)
write('data/gallery5230.json',JSON.stringify(indexed,null,1)+'\n')
console.log('PASS',Object.keys(stats).length,'models')
