import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {Group,Mesh,BoxGeometry} from 'three'
import {detailCache} from '../../src/stream.js'
import bounds from '../../src/stream-bounds.json' with {type:'json'}

const group=new Group(),ids=Object.keys(bounds).slice(0,7)
const low=ids.map(id=>{
 const g=new BoxGeometry(),o=new Mesh(g)
 o.name=id;group.add(o)
 return g
})
const requests=[],pending=[]
const cache=detailCache(group,({id})=>new Promise(resolve=>{
 requests.push(id)
 pending.push(()=>resolve(Uint8Array.from(readFileSync('assets/'+id+'.glb')).buffer))
}),()=>{})
cache.request(new Set(ids))
cache.request(new Set(ids))
assert.deepEqual(requests,ids.slice(0,4))
cache.request(new Set([ids[6]]))
for(const release of pending.splice(0))release()
await new Promise(r=>setImmediate(r))
assert.deepEqual(requests,[...ids.slice(0,4),ids[6]])
assert.equal(cache.serial,0)
pending.shift()()
for(let i=0;i<100&&!cache.serial;i++)await new Promise(r=>setTimeout(r,10))
assert.equal(cache.serial,1)
let disposed=false
const mesh=group.children[6]
assert.notEqual(mesh.geometry,low[6])
mesh.geometry.addEventListener('dispose',()=>{disposed=true})
cache.request(new Set())
assert(disposed)
assert.equal(mesh.geometry,low[6])
cache.request(new Set([ids[0]]))
cache.dispose()
pending.shift()()
await new Promise(r=>setImmediate(r))
assert.equal(cache.serial,2)
console.log('PASS model cache / four concurrent / coalescing / late load / eviction / teardown')
