import assert from 'node:assert/strict'
import {dist} from '../../src/walk.js'
import {peaks,ridgeways} from '../../src/ridgeways.js'
import {onTrail} from '../../src/paving.js'
import {sites} from '../../src/life.js'
export function inspectRidges(day,geo){
 const save=day.save()
 let samples=0
 for(const [i,points] of ridgeways.entries()){
  assert.deepEqual(points.at(-1),peaks[i][1])
  assert.deepEqual(sites[46+i],peaks[i])
  let max=0,previous
  for(let j=1;j<points.length;j++){
   const a=points[j-1],b=points[j],n=Math.ceil(dist(a,b)/.05)
   for(let q=1;q<=n;q++){
    const x=a[0]+(b[0]-a[0])*q/n,z=a[1]+(b[1]-a[1])*q/n,y=geo.floor(x,z)
    assert(Number.isFinite(y)&&y>0&&!geo.afloat(x,z)&&onTrail(x,z),'mountain path '+[x,z])
    if(previous)max=Math.max(max,Math.abs(y-previous[2])/dist([x,z],previous)/.08182)
    previous=[x,z,y];samples++
   }
  }
  console.log('trail',peaks[i][0],max.toFixed(3))
  assert(max<(i===0?.55:.85),'steep grade '+i+' '+max)
 }
 function hike(down,crest,end){
  day.trail(down,crest)
  for(let j=0;day.s.path&&j<4000;j++){
   day.walk(.033,0,0,false)
   const [x,z,y]=day.s.player
   assert(Math.abs(geo.floor(x,z)-y)<.008,'floating on ascent '+[x,z,y,geo.floor(x,z)])
  }
  assert(!day.s.path&&dist(day.s.player,end)<.001)
 }
 hike(false,true,peaks[0][1]);hike(true,false,sites[8][1])
 day.trail(false,true);day.walk(.1,0,0,false);day.walk(.1,1,0,false)
 assert(!day.s.path)
 for(let i=0;i<peaks.length;i++){
  day.place(46+i)
  const old=JSON.parse(day.save())
  old.state.player[2]-=.18
  day.load(JSON.stringify(old))
  assert.equal(day.s.player[2],geo.floor(...peaks[i][1]))
 }
 day.load(save)
 console.log('PASS trail samples',samples,'summit, descent and manual control')
}
