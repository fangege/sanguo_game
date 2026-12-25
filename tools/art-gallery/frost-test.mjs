import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {Box3,Vector3,AnimationMixer,LoopOnce} from 'three'
import {finish} from './src/finish.js'
import {makePalette} from './src/palette.js'
globalThis.self=globalThis
globalThis.createImageBitmap=async()=>({width:1254,height:1254,close(){}})
for(const [model,hero,triangles] of [['HERO-401','霜锋',108494],['HERO-402','张飞',130222],['HERO-403','诸葛亮',147560]]){
const lancer=model!=='HERO-403'
const src=readFileSync('assets/'+model+'.glb')
async function load(){
 const {scene,animations}=await new GLTFLoader().parseAsync(src.buffer.slice(src.byteOffset,src.byteOffset+src.length),'')
 assert.deepEqual(animations.map(x=>x.name),lancer?['待机','慢走','奔跑','冲锋','突刺','受击','扬蹄']:['待机','慢走','奔跑','举剑','号令','观星','颔首','冲锋','受击','扬蹄'])
 scene.animations=animations
 scene.updateMatrixWorld()
 return scene
}
const o=await load()
const surface=o.getObjectByName('Head').children.find(n=>n.material?.map)
assert(surface)
const atlas=surface.geometry.attributes.uv
assert.equal(atlas.count,surface.geometry.attributes.position.count)
assert(atlas.array.every(x=>x>=0&&x<=1))
assert.equal(surface.material.name,'面部 · '+hero)
const hoof=new Map(),feet=[],bones=new Set()
const actor=new AnimationMixer(o)
let grip,shaft
let tris=0,verts=0
o.traverse(n=>{
 if(!n.isMesh)return
 assert(n.isSkinnedMesh)
 const g=n.geometry
 for(const b of n.skeleton.bones)bones.add(b)
 const {skinWeight:w,skinIndex:j}=g.attributes
 for(let i=0;i<w.count;i++){
  assert.equal(w.getZ(i)+w.getW(i),0)
  assert(Math.abs(w.getX(i)+w.getY(i)-1)<1e-6)
  assert(j.getX(i)<n.skeleton.bones.length && j.getY(i)<n.skeleton.bones.length)
 }
 if(n.parent.name==='Lance_hand')grip=j.getX(0)
 if(['White_dragon_lance','Snake_spear'].includes(n.parent.name))shaft=j.getX(0)
 if(['发蓝钢甲','黑铁'].includes(n.material.name)&&/^(Fore|Hind)_/.test(n.parent.name))feet.push(n)
 assert(g.attributes.position.array.every(Number.isFinite))
 assert(g.attributes.normal.array.every(Number.isFinite))
 assert(g.index.array.every(i=>i<g.attributes.position.count))
 tris+=g.index.count/3;verts+=g.attributes.position.count
 if(n.material.name==='蹄角'){
  assert(!hoof.has(n.parent.name))
  hoof.set(n.parent.name,new Box3().setFromObject(n).getCenter(new Vector3()))
 }
})
assert.equal(tris,triangles)
assert.equal(bones.size,lancer?39:35)
assert.equal(feet.length,4)
assert.deepEqual([...hoof.keys()].sort(),['Fore_L','Fore_R','Hind_L','Hind_R'])
for(const [name,p] of hoof){
 assert.equal(p.x>0,name.endsWith('L'))
 for(const q of hoof.values()){
  if(p===q)continue
  // Separate hoof centres in side and three-quarter projections.
  for(const angle of [0,Math.atan(.68)]){
   const dx=(p.x-q.x)*Math.sin(angle)-(p.z-q.z)*Math.cos(angle)
   assert(Math.hypot(dx,p.y-q.y)>.14)
  }
 }
}
if(lancer){
assert.equal(grip,shaft)
assert(grip>0)
}else{
 const sword=o.getObjectByName('Sword')
 assert(sword.children.some(n=>n.material?.name==='肤色'))
 assert(sword.children.some(n=>n.material?.name==='精钢 · 剑刃'))
 for(const n of sword.children){
  const a=n.geometry.attributes
  for(let i=0;i<a.skinWeight.count;i++){
   assert.equal(a.skinWeight.getX(i),1)
   assert.equal(n.skeleton.bones[a.skinIndex.getX(i)].name,'J_weapon')
  }
 }
}
let samples=0,near=Infinity,under=0
for(const clip of o.animations){
 actor.stopAllAction()
 const action=actor.clipAction(clip).reset().setLoop(LoopOnce,1).play()
 action.paused=action.clampWhenFinished=true
 const poses=new Set(),contacts=new Set()
 let previous,first
 for(let i=0;i<=120;i++){
  action.time=clip.duration*i/120
  actor.update(0);o.updateMatrixWorld(true);samples++
  const pose=[...bones].flatMap(b=>b.matrixWorld.elements.map(x=>Math.round(x*1e5)))
  assert(pose.every(Number.isFinite))
  if(!i)first=pose
  if(i===120)assert(pose.every((x,k)=>Math.abs(x-first[k])<=1),clip.name)
  poses.add(pose.join(','))
  const boxes=feet.map(n=>new Box3().setFromObject(n,true))
  const pts=boxes.map(b=>b.getCenter(new Vector3()))
  for(let k=0;k<4;k++){
   if(previous)assert(pts[k].distanceTo(previous[k])<.10,clip.name)
   under=Math.min(under,boxes[k].min.y)
   assert(boxes[k].min.y>-.006)
   for(const q of pts.slice(k+1))near=Math.min(near,q.distanceTo(pts[k]))
  }
  contacts.add(boxes.filter(b=>b.min.y<.01).length)
  previous=pts
 }
 assert(poses.size>100)
 if(['奔跑','冲锋'].includes(clip.name))assert(contacts.has(0)&&contacts.has(1))
 if(clip.name==='慢走')assert(!contacts.has(0))
 if(clip.name==='扬蹄')assert(contacts.has(2))
 console.log(clip.name,poses.size,'poses, hoof contacts',Array.from(contacts))
}
assert(near>.30)
console.log(model,samples,'samples')
console.log(samples,'samples',near,'min spacing',under,'min shoe height')
actor.stopAllAction()
o.updateMatrixWorld(true)
function palette(scene){
 finish(scene,model,new Box3().setFromObject(scene))
 return makePalette(scene,()=>{})
}
const a=palette(o),b=palette(await load())
if(model==='HERO-403'){
 const legacy=['云边 · 墨青','织金 · 缠枝','纶巾 · 深黛','外袍 · 月白绢','衣带 · 孔雀青','里衣 · 素纱','肤色','鎏金 · 卷云纹','石榴石 · 青玉','丝线 · 松石','缰绳与皮带','精钢 · 剑脊','金铜 · 剑格','精钢 · 剑刃','面部阴影','须发 · 乌墨','须发 · 亮丝','纶巾 · 暗纹','唇色']
 legacy.forEach((label,i)=>assert.equal(a.rows.find(r=>r.id==='mat-'+i)?.label,label))
 assert(a.rows.some(r=>r.label==='战马 · 青骢'))
 assert(a.rows.some(r=>r.label==='鞍毯 · 黛青'))
}
if(model==='HERO-401'){
assert.equal(a.rows.length,23)
for(const [id,label] of [['mat-18','肤色'],['mat-19','面部阴影'],['mat-20','唇色'],['mat-21','盔缨 · 霜白']]){
 assert.equal(a.rows.find(r=>r.id===id).label,label)
}
}
for(const slot of ['肤色','唇色'])assert(a.rows.some(r=>r.label===slot))
const {id,original}=a.rows.find(x=>x.label.startsWith(lancer?'披风':'衣带'))
assert.equal(a.apply({[id]:'#892a30'})[id],'#892a30')
assert.deepEqual(b.get(),{})
a.apply({})
assert.deepEqual(a.get(),{})
assert.equal(a.rows.find(x=>x.id===id).original,original)
console.log('PASS',tris,verts,hoof.size,a.rows.length)
}
