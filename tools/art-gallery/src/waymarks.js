import {forks} from './byways.js'
import {peaks} from './ridgeways.js'
import {rooms} from './lodgings.js'
import * as T from 'three'
import {absolute,named} from './villages.js'
import {loc} from './walk.js'

// Cut wooden direction boards. Draw both faces so the lettering reads the
// right way when approaching from the other end of the lane.
export function waymarks(root,geo){
 const cube=new T.BoxGeometry(),plane=new T.PlaneGeometry(.104,.041)
 const frame=new T.MeshLambertMaterial({color:0x68472c})
 const markers=peaks.map(([name,[x,z]])=>({name,x,z,sign:[0,.89]}))
 markers.push({name:'清风峡',x:457.05,z:617.13,sign:[0,0]},{name:'半山观景台',x:448.72,z:634.72,sign:[0,0]})
 for(const {name,p,dx,dz,bearing} of forks){
  markers.push({name,x:p[0],z:p[1],sign:[dx*.94+dz*1.14,dz*.94-dx*1.14],bearing})
 }
 const boards=[...markers,...named,...rooms.map(r=>({...r,sign:[0,1.4*r.f]}))].map(v=>{
  const [x,z]=absolute(v,v.sign)
  const g=new T.Group()
  g.position.copy(loc([x,z,geo.base(x,z)]))
  if(v.f)g.position.y+=.038
  g.rotation.y=v.bearing??(v.f?0:v.name==='清风峡'?1.1:v.name==='半山观景台'?2.43:v.name==='黎圫水乡'?-1.35:-.14)
  if(v.bearing!=null||v.name==='清风峡'||v.name==='半山观景台')g.scale.setScalar(.68)
  root.add(g)
  const c=document.createElement('canvas');c.width=404;c.height=160
  const ctx=c.getContext('2d')
  ctx.fillStyle='#372418';ctx.fillRect(0,0,404,160)
  ctx.strokeStyle='#c19c60';ctx.lineWidth=5;ctx.strokeRect(9,9,386,142)
  ctx.font='bold 104px "Noto Serif CJK SC",serif';ctx.fillStyle='#ffdf95'
  ctx.textAlign='center';ctx.textBaseline='middle'
  ctx.fillText(v.name==='黎圫水乡'?'鹅 湖':v.name,202,79,373)
  const tex=new T.CanvasTexture(c);tex.colorSpace=T.SRGBColorSpace
  const mat=new T.MeshBasicMaterial({map:tex})
  for(const s of [-1,1]){
   const panel=new T.Mesh(plane,mat)
   panel.rotation.y=s>0?0:Math.PI;panel.position.set(0,.085,s*.0054);g.add(panel)
  }
  for(const [w,h,d,y] of [[.009,.095,.009,.0475],[.108,.045,.01,.085],[.121,.006,.02,.109]]){
   if(v.f&&w===.009)continue
   const beam=new T.Mesh(cube,frame)
   beam.scale.set(w,h,d);beam.position.y=y;g.add(beam)
  }
  return {x,z,g,tex,mat}
 })
 return {
  update([x,z]){for(const b of boards)b.g.visible=Math.hypot(b.x-x,b.z-z)<18},
  dispose(){
   for(const b of boards){b.g.removeFromParent();b.tex.dispose();b.mat.dispose()}
   cube.dispose();plane.dispose();frame.dispose()
  }
 }
}
