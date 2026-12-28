import assert from 'node:assert/strict'
import * as T from 'three'
import {forks,byways,junction} from '../../src/byways.js'
import {ridgeways} from '../../src/ridgeways.js'
import {network,nextStep} from '../../src/itineraries.js'
import {clearSlope,followCamera} from '../../src/roadview.js'
import {dist,loc,line} from '../../src/walk.js'
import {sites} from '../../src/life.js'
import {onTrail} from '../../src/paving.js'

export function inspectByways(day,geo,district){
 let count=0
 for(const [x,z,u,v] of district.streets){
  for(const [a,b] of [[[x,z],[u,v]],[[u,v],[x,z]]]){
   const n=Math.ceil(dist(a,b)/.04)
   let p=[...a,geo.floor(...a)]
   assert(Number.isFinite(p[2]),'bad street entrance '+p)
   for(let j=0;j<n;j++)p=geo.move(p,(b[0]-a[0])/n,(b[1]-a[1])/n,false)
   assert(dist(p,b)<1e-5,'street blocked '+[x,z,u,v])
   count++
  }
 }
 console.log('PASS',count,'stone street traversals, both directions')
 const {route,edges}=network(geo)
 let steepest=0
 for(const [i,{name,p,path,dx,dz}] of forks.entries()){
  assert.deepEqual(sites[i+54],[name,p])
  for(const q of [path[0],path.at(-1)])assert(junction(q)===forks[i]&&edges.filter(e=>dist(q,e.a.p)<.001||dist(q,e.b.p)<.001).length>=3)
  const curve=line(path)
  let last=geo.floor(...path[0])
  for(let n=.05;n<curve.length;n+=.05){
   const q=curve.at(n/curve.length).p,h=geo.floor(...q)
   assert(Number.isFinite(h)&&!geo.afloat(...q)&&onTrail(...q),name+' near '+q)
   steepest=Math.max(steepest,Math.abs(h-last)/.05/.08182)
   last=h
  }
  day.place(i+54)
  const save=JSON.parse(day.save())
  save.state.player=[p[0]+dx*3.4,p[1]+dz*3.4,0]
  assert(geo.blocked(...save.state.player))
  day.load(JSON.stringify(save))
  assert(dist(day.s.player,p)<.01)
 }
 assert(steepest<.7,'steep new trail '+steepest)
 console.log('PASS six rejoining paths, saved positions, maximum new slope',steepest.toFixed(3))
 let cameras=0,behind=0,wrong=0
 function inspect(p,bearing){
  const pitch=.26,target=loc([...p,geo.floor(...p)])
  target.y+=.034
  const v=new T.Vector3(Math.sin(bearing)*Math.cos(pitch),Math.sin(pitch),Math.cos(bearing)*Math.cos(pitch))
  clearSlope(geo.base,target,v,.4)
  for(const t of [.2,.5,.75,.9,1]){
   const eye=target.clone().addScaledVector(v,.4*t)
   const bottom=geo.base(eye.x/.08182+576,eye.z/.08312+540)
   assert(eye.y>bottom+.006,'camera below slope '+p+' '+bearing)
  }
  cameras++
 }
 inspect([393,634],2)
 const target=loc([559,572.57,geo.floor(559,572.57)+.034])
 const boom=new T.Vector3(-.96,.257,-.106).normalize()
 district.ramparts.updateMatrixWorld(true)
 const gate=followCamera(district.ramparts,geo,{obstruct:()=>null})
 const range=gate(target,boom,.4)
 assert(range<.2&&range>.039&&boom.y>.5)
 assert(!new T.Raycaster(target,boom,0,range+.006).intersectObjects(district.ramparts.children,false).length)
 console.log('PASS Yibu Gate stone pier camera clearance')
 for(const path of [...ridgeways,...byways]){
  const trail=line(path)
  for(let n=0;n<trail.length-1;n+=.75){
   const {p,yaw}=trail.at(n/trail.length)
   for(let k=0;k<4;k++)inspect(p,yaw+k*Math.PI/2)
  }
 }
 const ascent=line(ridgeways[0])
 for(let n=.05;n<ascent.length-2;n+=.1){
  const {p,yaw}=ascent.at(n/ascent.length)
  const back=([x,z])=>(x-p[0])*Math.sin(yaw)+(z-p[1])*Math.cos(yaw)<0
  if(back(sites[46][1]))behind++
  if(back(nextStep(p,route(p,46))))wrong++
 }
 console.log('Slope views',cameras,'summit back-facing samples before/after',behind,wrong)
 assert(behind>200&&wrong===0)
 day.restore()
}
