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
import {balance,stock} from '../../src/fair.js'
import {daily} from '../../src/life.js'
export function inspectTrade(d,geo){
 let n=0
 for(const a of d.people.filter(a=>a.load)){
  n++
  for(let t=770;t<1080;t+=.1){
   const q=daily(a,t)
   assert(geo.floor(...q.p)!=null,a.name+t)
  }
 }
 assert.equal(n,3)
 for(let t=0;t<1440;t++)assert.equal(Object.values(balance({t})).reduce((a,b)=>a+b),13)
 d.place(38);d.act();d.act();d.place(39)
 assert(d.act().includes('交售'));assert.equal(d.s.farm.money,18)
 for(let j=0;j<6;j++)d.act()
 assert.equal(stock(d.s),0);assert.equal(d.s.farm.goods,6)
 d.seek(864);assert.equal(stock(d.s),6);d.seek(882);assert.equal(stock(d.s),10)
 d.load(d.save());d.seek(500);d.seek(900);assert.equal(stock(d.s),10)
 d.place(40);d.act();d.act();assert.equal(d.s.farm.money,30)
 d.seek(1110);assert(d.act().includes('营业'))
 d.advance(1440-1110);assert.equal(stock(d.s),3);d.restore()
 console.log('PASS 3 shipments, stocks, sales, closed hours and clock replay')
}
import {rooms,inRoom} from '../../src/lodgings.js'
export function inspectRooms(d,geo){
 for(const [i,r] of rooms.entries()){
  const p=[r.x,r.z+r.f*2.35]
  if(i<3){d.place(41+i);assert(!d.service())}
  else d.s.player=[...p,geo.floor(...p)]
  d.s.bearing=r.f===1?0:Math.PI
  for(let j=0;j<90&&!inRoom(d.s.player);j++)d.walk(.016,0,-1,false)
  assert.equal(inRoom(d.s.player),r,r.town+r.name)
  for(let j=0;j<42;j++)d.walk(.016,0,-1,false)
  d.load(d.save());assert.equal(inRoom(d.s.player),r)
  const a=d.s.day,t=d.s.t,c=d.s.farm.money
  d.act()
  if(i===2){assert.equal(d.s.t,360);assert.equal(d.s.day,a+1);assert.equal(d.s.farm.money,c-4)}
  else if(i===1)assert.equal(d.s.farm.goods,1)
  else assert.equal(d.s.t,t+60)
  assert.equal(geo.floor(r.x+1.5,r.z),undefined)
  for(let j=0;j<120;j++)d.walk(.016,0,1,false)
  assert(!inRoom(d.s.player))
  d.restore()
 }
 console.log('PASS 11 walk-in buildings, wall collision, saves and services')
}
