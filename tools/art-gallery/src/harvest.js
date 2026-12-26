import {villages} from './villages.js'
import {dist,loc} from './walk.js'
import * as T from 'three'
// A demonstration strip in each settlement. The residents tend unattended
// plots. Hand tending earns an extra bundle. Rewinding never resets a harvest.
export const beds=villages.map((v,i)=>({
 name:v.name,crop:['稻谷','萝卜','药草','萝卜','稻谷','青菜','茶叶','瓜果','稻谷','青菜','青菜'][i],
 p:[v.x+(i<3?[-1.85,-1.02,-1.41][i]:-1.42*v.flip),v.z+(i===2?3.48:3.17)]
}))
export const accounts=()=>({money:12,basket:{},plots:{},purchases:{},receipts:{}})
export function crop(s,b){
 const row=s.farm.plots[b.name]||{}
 if(row.harvest===s.day)return 0
 if(s.t>=840||s.t>=480&&row.tended===s.day)return 3
 return s.t>=480||row.tended===s.day?2:1
}
export function field(s){
 const b=beds.find(o=>dist(o.p,s.player)<1.02)
 if(!b)return
 const c=crop(s,b),row=s.farm.plots[b.name]||{}
 const label=['已收','浇灌','除草','收获'][c]
 return {title:b.name+' · '+b.crop,label,hint:!c?'明早复种':c===3?'收获后可去东郊集交货':row.tended===s.day?'辰时后可收':'农人午后收成，帮忙可多得一份',
  apply(){
   s.farm.plots[b.name]=row
   if(!c)return '这块地今天已经收过了'
   if(c<3){row.tended=s.day;return '田畦已照料，08:00 后可采收'}
   row.harvest=s.day
   const n=row.tended===s.day?3:2
   s.farm.basket[b.crop]=(s.farm.basket[b.crop]||0)+n
   return b.crop+' +'+n+' · 前往东郊集交货'
  }}
}
export function wildlife(root,group,geo,blocks,beam){
 const birds=[]
 for(const o of group.children)if(/^CS-0(69|70|71|72)$/.test(o.name)){
  for(let i=0;i<o.count;i++){
   const mesh=new T.Mesh(o.geometry,o.material),m=new T.Matrix4()
   o.getMatrixAt(i,m);m.decompose(mesh.position,mesh.quaternion,mesh.scale)
   birds.push({mesh,o,home:mesh.position.clone(),i:birds.length})
   mesh.castShadow=true;root.add(mesh)
  }
 }
 return (s,focus)=>{
  const center=loc(focus)
  for(const {mesh,o,home,i} of birds){
   mesh.visible=center.distanceToSquared(home)<5.4
   if(!mesh.visible)continue
   mesh.geometry=o.geometry
   const a=s.t*(.089+.003*i)+i*2.39,r=s.t<345||s.t>=1110?0:.027
   mesh.position.copy(home);mesh.position.x+=r*Math.sin(a);mesh.position.z+=r*.68*Math.cos(a)
   mesh.rotation.set(r?Math.sin(5*a)*.1:0,Math.atan2(Math.cos(a),-.68*Math.sin(a)),r?.042*Math.sin(9*a):0)
  }
  for(const b of beds){
   if(dist(b.p,focus)>22)continue
   const [x,z]=b.p,c=crop(s,b),base=geo.base(x,z)
   beam(blocks,loc([x,z,base+.002]),.072,.004,.134,0x71442b)
   for(let j=0;j<4;j++)for(let k=0;k<8;k++){
    const u=x-.31+j*.2,w=z-.68+k*.19,h=.004+.008*c+.003*Math.sin(k*j*7+s.t*.07)
    beam(blocks,loc([u,w,base+.004+h*.5]),.007,h,.007,c===3?0xb5a443:c?0x72933b:0x9b713a,k,.1*Math.cos(j+k))
    if(c===3)beam(blocks,loc([u,w,base+.004+h]),.012,.008,.01,b.crop==='稻谷'?0xeac364:0x7d9d3e,j)
   }
  }
 }
}
