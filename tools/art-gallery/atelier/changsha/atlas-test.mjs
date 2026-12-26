import assert from 'node:assert/strict'
import {points,direction} from '../../src/atlas.js'
import {relief,extent} from '../../src/atlas-terrain.js'
import {sites} from '../../src/life.js'
export function inspectMap(d,land){
 assert.equal(points.length,44)
 assert.equal(new Set(points.map(o=>o.id)).size,sites.length)
 const [x,z]=extent,{W,H,a}=relief(land)
 let landPixels=0,wetPixels=0
 for(const y of a){
  assert(Number.isFinite(y))
  if(y>0)landPixels++
  else wetPixels++
 }
 assert(wetPixels>W*H*.04&&landPixels>W*H*.6)
 for(const o of points){
  assert.deepEqual([o.name,o.p],sites[o.id])
  const [u,v]=o.p
  assert(u>=x&&v>=z&&u<=x+W/3&&v<=z+H/3)
  d.s.marker={id:o.id,p:[u,v]}
  const file=d.save();d.restore();d.load(file)
  assert.equal(d.s.marker.id,o.id)
 }
 d.restore()
 for(const [i,name] of ['北','东北','东','东南','南','西南','西','西北'].entries()){
  const b=i*Math.PI/4
  assert.equal(direction([0,0],[Math.sin(b),-Math.cos(b)]).heading,name)
 }
 d.s.marker={id:-1,p:[580,592]};const save=d.save()
 d.restore();d.load(save);assert.deepEqual(d.s.marker.p,[580,592])
 d.restore();d.s.marker={id:999,p:[1,2]};d.load(d.save());assert(!d.s.marker)
 d.restore()
 console.log('PASS 44 map locations, 8 headings, terrain',W,H,'save migration and custom markers')
}
