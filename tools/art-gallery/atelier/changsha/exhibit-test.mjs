import {exhibit} from '../../src/exhibit.js'
import {readFileSync as read} from 'node:fs'
import assert from 'node:assert/strict'
import * as T from 'three'
const all=JSON.parse(read('catalog.json')).filter(m=>m.cast),members=all.flatMap(m=>m.cast.members||[])
assert.equal(new Set(members.map(o=>o.id)).size,141)
assert.equal(new Set(members.filter(o=>o.id!=='PLAYER').map(o=>o.job)).size,58)
assert.equal(all.length,45)
let checks=0
for(const m of all){
 assert.equal(m.folder,m.cast.members?'长沙府/人物':'长沙府/动物')
 for(const [member,o] of (m.cast.members||[{}]).entries()){
  let last=Infinity
  for(let lod=0;lod<3;lod++){
   let tris
   const x=exhibit(m.cast,lod,member,()=>{},n=>tris=n)
   assert(tris<last&&tris>0,m.name+'/'+o.name+' '+lod+' '+tris+'/'+last)
   last=tris
   assert(x.palette.rows.length>1)
   const {id}=x.palette.rows[0]
   const geometry=()=>x.scene.getObjectByProperty('isSkinnedMesh',true).geometry
   const colors=()=>geometry().attributes.color.array
   const before=colors().slice()
   x.palette.apply({[id]:'#1abc9d'})
   assert(colors().some((v,i)=>v!==before[i]))
   x.palette.apply({})
   assert.deepEqual(colors(),before)
   for(const [i,c] of x.animations.entries()){
    x.sample(i,0)
    const g=geometry(),b=new T.Box3().setFromObject(x.scene,true)
    assert(Number.isFinite(b.max.y)&&b.max.y>b.min.y)
    assert.equal(tris,g.index.count/3)
    assert(g.index.array.every(v=>v<g.attributes.position.count))
    const head=x.scene.getObjectByName('Head')
    const q=head.quaternion.clone()
    x.sample(i,.39)
    assert(q.angleTo(head.quaternion)>1e-6,o.name+'/'+c.name)
    checks++
   }
   x.dispose()
  }
 }
}
console.log('PASS 45 exhibits, 141 human appearances, 5 species, 3 LODs, palette roundtrip, animated poses',checks)
const atlas=JSON.parse(read('out/cast.json')),reduced=JSON.parse(read('out/animal-lods.json'))
for(const [kind,bands] of Object.entries(reduced)){
 const [,points,high]=atlas.parts[kind]
 for(const band of bands){
  const kept=new Set(band)
  assert(high.every(j=>points[j*7+1]>=150||kept.has(j)),kind+' toes')
  for(const name of ['white','nose',...(kind==='Dog'?['red']:[])]){
   assert(band.some(j=>Object.keys(atlas.colors)[points[j*7+3]]===name),kind+' '+name)
  }
 }
}
console.log('PASS contact vertices and small features')
