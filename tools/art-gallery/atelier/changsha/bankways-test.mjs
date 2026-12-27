import assert from 'node:assert/strict'
import {roads} from '../../src/county.js'
import {links} from '../../src/links.js'
import {legs} from '../../src/ferry.js'
import {line,stepX,stepZ} from '../../src/walk.js'
import {onTrail} from '../../src/paving.js'

// Measure the *rendered terrain*, not the height returned for a walker
// snapped to a boardwalk. Use the same half-width for old and new builds.
export function bankGrades(geo){
 const rows=[]
 for(const [name,ps] of [['文津渡',legs[1]],['道岸渡',legs[2]],['溁湾市至柏树下',roads[11]],
  ['书院古道至渔湾渡',roads[12]],['柏树下村道',links[19]],['古道接线',roads[13]]]){
  const road=line(ps),n=Math.ceil(road.length/.1)
  let rise=0,cross=0,wet=0,missing=0,prev
  for(let i=0;i<=n;i++){
   const {p:[x,z],yaw}=road.at(i/n),y=geo.base(x,z)
   const dx=Math.cos(yaw)*.39,dz=-Math.sin(yaw)*.39
   const l=geo.base(x+dx,z+dz),r=geo.base(x-dx,z-dz)
   if(Math.min(l,r,y)<=.001)wet++
   if(!onTrail(x,z))missing++
   if(prev)rise=Math.max(rise,Math.abs(y-prev.y)/Math.hypot((x-prev.x)*stepX,(z-prev.z)*stepZ))
   cross=Math.max(cross,Math.abs(l-r)/(2*Math.hypot(dx*stepX,dz*stepZ)))
   prev={x,z,y}
  }
  rows.push({name,n:n+1,rise,cross,wet,missing})
 }
 return rows
}
export function inspectBanks(geo){
 const rows=bankGrades(geo)
 for(const row of rows){
  console.log('roadbed',row.name,row.n,row.rise.toFixed(3),row.cross.toFixed(3))
  assert(!row.wet&&!row.missing&&row.rise<.36&&row.cross<.14,JSON.stringify(row))
 }
}
