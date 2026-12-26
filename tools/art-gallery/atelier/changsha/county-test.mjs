import assert from 'node:assert/strict'
import {roads,banks,skiff} from '../../src/county.js'
import {dist} from '../../src/walk.js'
export function inspectCounty(d,geo){
 let steps=0,fail=[]
 for(const [i,ps] of roads.entries())for(const route of [ps,[...ps].reverse()]){
  let p=[...route[0],geo.floor(...route[0])]
  for(const end of route.slice(1)){
   const n=Math.ceil(dist(p,end)/.08),dx=(end[0]-p[0])/n,dz=(end[1]-p[1])/n
   for(let k=0;k<n;k++){p=geo.move(p,dx,dz,false);steps++}
   if(!(dist(p,end)<.01)){fail.push([i,p,end]);break}
  }
 }
 console.log('roads',JSON.stringify(fail))
 assert.equal(fail.length,0)
 d.place(36);d.seek(524)
 for(const side of [0,1]){
  assert(d.act().includes('开船'))
  d.advance(5);assert.equal(d.s.player[0],skiff(d.s.t)[0])
  const s=d.save();d.restore();d.load(s);d.advance(5)
  assert(!d.s.ride&&dist(d.s.player,banks[1-side])<.001)
 }
 d.seek(1066);assert(d.act().includes('末班'))
 d.restore()
 console.log('PASS',steps,'county steps and two-way ferry with saves')
}
import {beds,crop} from '../../src/harvest.js'
export function inspectFarm(d,geo){
 for(const b of beds){
  d.s.player=[...b.p,geo.floor(...b.p)]
  assert(Number.isFinite(d.s.player[2]))
  d.seek(390);assert.equal(crop(d.s,b),1);d.act()
  assert.equal(crop(d.s,b),2);d.seek(480);assert.equal(crop(d.s,b),3)
  assert(d.act().includes('+3'));d.seek(350);d.load(d.save())
  assert.equal(crop(d.s,b),0)
 }
 assert.equal(Object.values(d.s.farm.basket).reduce((a,b)=>a+b),33)
 d.advance(1440);assert.equal(crop(d.s,beds[0]),1);d.restore()
 console.log('PASS 11 plots, tending, harvest, rewind, save and regrowth')
}
