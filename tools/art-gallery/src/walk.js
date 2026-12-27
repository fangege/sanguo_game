import {collide} from './lodgings.js'
import {bridges} from './county.js'
import {rimDistance} from './marches.js'
import * as T from 'three'
import {eras} from './linxiang.js'
import {itinerary,legs} from './ferry.js'
export const stepX=.08182,stepZ=.08312
export const loc=([x,z,y=0])=>new T.Vector3((x-576)*stepX,y,(z-540)*stepZ)
export const dist=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1])
export const blend=(a,b,f)=>a.map((x,i)=>x+(b[i]-x)*f)
export const limit=(v,min,max)=>Math.max(min,Math.min(max,v))
export function line(nodes){
 const d=[0]
 for(let i=1;i<nodes.length;i++)d.push(d[i-1]+dist(nodes[i-1],nodes[i]))
 const length=d.at(-1)
 function at(f){
  const u=limit(f,0,1)*length
  let lo=0,hi=d.length-1
  while(hi-lo>1){let m=(lo+hi)>>1;if(d[m]<u)lo=m;else hi=m}
  const a=nodes[lo],b=nodes[hi]
  return {p:blend(a,b,(u-d[lo])/(d[hi]-d[lo]||1)),yaw:Math.atan2(b[0]-a[0],b[1]-a[1])}
 }
 return {nodes,at,length}
}
const ring=eras[0].ring
export const gates=eras[0].gates.flatMap((entries,i)=>entries.map(([t,name])=>{
 const a=ring[i],b=ring[(i+1)%ring.length],p=blend(a,b,t),l=dist(a,b)
 const u=(b[0]-a[0])/l,v=(b[1]-a[1])/l
 return {name,p,u,v,offset:(inward,side=0)=>[p[0]-v*inward+u*side,p[1]+u*inward+v*side]}
}))
const projection=(x,z,[a,b],[c,d])=>limit(((x-a)*(c-a)+(z-b)*(d-b))/((c-a)**2+(d-b)**2||1),0,1)
export function inDoor([x,z],g){
 const a=x-g.p[0],b=z-g.p[1]
 return Math.abs(a*g.u+b*g.v)<.96&&Math.abs(b*g.u-a*g.v)<1.76
}
export function wall(x,z,closed){
 if(x<553||z<507||x>609||z>626)return false
 for(const g of gates)if(inDoor([x,z],g)){
  return closed&&Math.abs((z-g.p[1])*g.u-(x-g.p[0])*g.v)<.19
 }
 return ring.some((a,i)=>{
  const b=ring[(i+1)%ring.length],p=blend(a,b,projection(x,z,a,b))
  return dist(p,[x,z])<.84
 })
}
// The north bypass leaves the academy forecourt clear. The landings are
// levelled before enforcing a maximum grade in both directions.
const bends=[[461,625.31],[461,618],[457,617.6],[447,617.6],[445.9,618.6],[445.9,628.6],[444.55,628.6],[444.55,618.6],[443.2,618.6],[443.2,628.6],[441.85,628.6],[441.85,618.6],[440.5,618.6],[440.5,626.5],[439,626.5],[439,623],[438.45,623]]
function staircase(base){
 const t=[]
 for(let j=1;j<bends.length;j++){
  const a=bends[j-1],b=bends[j],n=Math.ceil(dist(a,b)/.154)
  for(let k=j===1?0:1;k<=n;k++){
   const [x,z]=blend(a,b,k/n),pad=j>=5&&(n<12||k<3||k>n-3)
   const w=pad?.48:.392
   const y=Math.max(...[-w,0,w].flatMap(i=>[-w,0,w].map(l=>base(x+i,z+l))))+.003
   t.push([x,z,y,pad?1:0])
  }
 }
 for(let n=0;n<2;n++){
  for(let i=1;i<t.length;i++){
   const a=t[i-1],b=t[i]
   b[2]=Math.max(b[2],a[2]-dist(a,b)*(a[3]&&b[3]?.001:.037))
  }
  t.reverse()
 }
 for(let k=0;k<8;k++){
  const [x,z]=t[k]
  t[k][2]=base(x,z)+.0023+(t[k][2]-base(x,z)-.0023)*k/8
 }
 return t
}
function gridIndex(nodes,width,key){
 for(let j=1;j<nodes.length;j++){
  const a=nodes[j-1],b=nodes[j]
  for(let x=Math.floor(Math.min(a[0],b[0])-width);x<=Math.max(a[0],b[0])+width;x++)
   for(let z=Math.floor(Math.min(a[1],b[1])-width);z<=Math.max(a[1],b[1])+width;z++)key(x,z,[a,b,width])
 }
}
export function geography(district){
 const {base,group,streets}=district,trip=itinerary(base)
 const ascent=district.relief.lines[0].map(([x,z])=>[x,z,base(x,z)+.002])
 const hill=staircase(base),paths=new Map(),blocks=new Map(),houses=[]
 const key=(x,z)=>Math.floor(x)*2048+Math.floor(z)
 function add(map,x,z,o){
  const k=key(x,z)
  if(!map.has(k))map.set(k,[])
  map.get(k).push(o)
 }
 for(const deck of bridges(base))gridIndex(deck,.57,(x,z,o)=>add(paths,x,z,o))
 const way=[hill,...trip.piers,...trip.roads]
 for(let i=0;i<way.length;i++)gridIndex(way[i],i===0?.37:i<=3?.35:.36,(x,z,o)=>add(paths,x,z,o))
 function track(x,z){
  let y,near=Infinity
  for(const [a,b,width] of paths.get(key(x,z))||[]){
   const f=projection(x,z,a,b),d=Math.hypot(x-a[0]-(b[0]-a[0])*f,z-a[1]-(b[1]-a[1])*f)
   if(d<width&&d<near){y=a[2]+(b[2]-a[2])*f;near=d}
  }
  return y
 }
 function obstacle(x,z,w,h,ang){
  const c=Math.cos(ang),s=Math.sin(ang),r=Math.hypot(w,h)
  const o=[x,z,w,h,c,s]
  for(let i=Math.floor(x-r);i<=x+r;i++)for(let j=Math.floor(z-r);j<=z+r;j++)add(blocks,i,j,o)
 }
 const m=new T.Matrix4(),v=new T.Vector3(),s=new T.Vector3(),q=new T.Quaternion()
 for(const o of group.children){
  if(!o.isInstancedMesh||!/^CS-0(0[1-9]|1[2354]|38|39|40|41|42|43)$/.test(o.name))continue
  o.geometry.computeBoundingBox()
  const b=o.geometry.boundingBox.getSize(new T.Vector3())
  for(let i=0;i<o.count;i++){
   o.getMatrixAt(i,m);m.decompose(v,q,s)
   const x=v.x/stepX+576,z=v.z/stepZ+540,w=s.x*b.x/stepX,h=s.z*b.z/stepZ,r=Math.atan2(m.elements[8],m.elements[10])
   obstacle(x,z,.405*w+.065,.40*h+.065,r)
   if(['CS-001','CS-002','CS-038','CS-039','CS-040'].includes(o.name))houses.push({x,z,r,h,id:o.name+'-'+i,door:[x+Math.sin(r)*(h*.5+.22),z+Math.cos(r)*(h*.5+.22)]})
  }
 }
 for(const v of [[453,625,6.1,4],[433,623,4.62,3.33],[586,448,5.25,7.5],[582,531,5.35,8.5],[597.7,585,4.2,3.65],[576.4,614.9,3.05,4.75],[601,615.5,3.1,3.2]])obstacle(...v,0)
 function blocked(x,z){
  for(const [u,v,w,d,c,s] of blocks.get(key(x,z))||[])
   if(Math.abs((x-u)*c-(z-v)*s)<w&&Math.abs((x-u)*s+(z-v)*c)<d)return true
  return false
 }
 collide(obstacle)
 let courtyards
 function floor(x,z,closed=false){
  const inner=courtyards?.at([x,z])
  if(inner)return inner.clear?inner.y:undefined
  if(rimDistance(x,z)<=0||wall(x,z,closed)||blocked(x,z))return
  const road=track(x,z)
  if(road!=null)return road
  const h=base(x,z)
  return h>.001?h+.002:.009
 }
 function move(p,dx,dz,closed){
  const n=Math.max(1,Math.ceil(Math.hypot(dx,dz)/.042))
  for(let i=0;i<n;i++){
   for(const [a,b] of [[dx/n,dz/n],[dx/n,0],[0,dz/n]]){
    if(!a&&!b)continue
    const x=p[0]+a,z=p[1]+b,y=floor(x,z,closed)
    if(y!=null){p=[x,z,y];break}
   }
  }
  return p
 }
 // Cache city walkability and penalize leaving paved streets. A shared
 // destination tree keeps paths stable across day changes and saves.
 const weights=new Map(),trees=new Map(),id=(x,z)=>Math.round(x*2)*4096+Math.round(z*2),pt=k=>[Math.floor(k/4096)*.5,k%4096*.5]
 function cost(k){
  if(weights.has(k))return weights.get(k)
  const [x,z]=pt(k)
  let c=Infinity
  if(x>=554&&x<608&&z>=508&&z<625&&!blocked(x,z)&&!wall(x,z,false)&&base(x,z)>0){
   let best=2
   for(const [a,b,u,v,r] of streets){
    const t=projection(x,z,[a,b],[u,v])
    best=Math.min(best,Math.hypot(a+(u-a)*t-x,b+(v-b)*t-z)-r)
    if(best<-.18)break
   }
   c=best<-.12?1:best<.12?1.6:4.2
  }
  weights.set(k,c);return c
 }
 function closest(p,seen){
  const center=id(...p)
  for(let r=0;r<20;r++){
   let best=Infinity,at
   for(let i=-r;i<=r;i++)for(let j=-r;j<=r;j++){
    if(Math.max(Math.abs(i),Math.abs(j))!==r)continue
    const k=center+4096*i+j
    if((!seen||seen.has(k))&&cost(k)<Infinity&&dist(p,pt(k))<best){at=k;best=dist(p,pt(k))}
   }
   if(at!=null)return at
  }
  throw Error('街巷不可达 '+p)
 }
 const steps=[1,-1,4096,-4096,4097,4095,-4095,-4097]
 function route(a,b){
  const end=closest(b)
  if(!trees.has(end))trees.set(end,{prev:new Map([[end,null]]),score:new Map([[end,0]]),buckets:[[end]],level:0})
  const tree=trees.get(end),{prev,score,buckets}=tree
  let start=closest(a)
  while(tree.level<buckets.length&&!prev.has(start)){
   const current=buckets[tree.level]
   if(!current?.length){tree.level++;continue}
   const k=current.pop()
   if(score.get(k)!==tree.level)continue
   for(const step of steps){
    const to=k+step,c=cost(to)
    if(!Number.isFinite(c))continue
    const diag=Math.abs(step)>1&&Math.abs(step)!==4096
    if(diag&&(!Number.isFinite(cost(k+Math.sign(step)*4096))||!Number.isFinite(cost(k+step-Math.sign(step)*4096))))continue
    const d=tree.level+Math.round((diag?7:5)*c)
    if((score.get(to)??Infinity)<=d)continue
    score.set(to,d);prev.set(to,k);(buckets[d]??=[]).push(to)
   }
  }
  if(!prev.has(start))start=closest(a,prev)
  const nodes=[]
  for(let k=start;k!=null;k=prev.get(k))nodes.push(pt(k))
  return nodes
 }
 const west=legs[2],fork=west.findIndex(p=>p[0]===461)
 return {afloat:(x,z)=>track(x,z)==null&&base(x,z)<=.001,connect(g){courtyards=g},base,trip,hill,ascent,relief:district.relief,route,move,track,floor,houses,blocked,
  west:west.slice(0,fork+1),clear(){trees.clear();weights.clear()}}
}
