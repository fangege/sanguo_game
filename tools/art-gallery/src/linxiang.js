import {garden} from './aiwan.js'
import {highlands} from './highlands.js'
import * as T from 'three'

// Coordinates refer to the half-resolution raster in survey.py. North is -Z.
import {terraces,sampler,world,city,clearSite,visits} from './changsha.js'
// Qing names on the walled perimeter, clockwise from the north-west bend.
export const eras=[
 {ring:[[567,509],[606,511],[607,555],[606,608],[596,623],[555,624],[558,596],[556,564],[560,540]],
  gates:[[[.21,'湘春门'],[.60,'新开门']],[],[[.08,'小吴门'],[.66,'浏阳门']],[],[[.60,'黄道门']],[],[[.14,'德润门'],[.80,'驿步门']],[[.66,'潮宗门']],[[.29,'通货门']]],towers:[0,1,3,4,5]}
]
const lerp=(a,b,t)=>a.clone().lerp(b,t)

// One contiguous crown per 12 vertices, with fringe quads linked to the source vertices.
// Keep the original buffers for the landscape-only view and change only visible faces.
function clearance(ring,x,z){
 let inside=false
 for(let i=0;i<ring.length;i++){
  const a=ring[i],b=ring[(i+1)%ring.length]
  const dx=b.x-a.x,dz=b.z-a.z
  const t=T.MathUtils.clamp(((x-a.x)*dx+(z-a.z)*dz)/(dx*dx+dz*dz),0,1)
  if((x-a.x-dx*t)**2+(z-a.z-dz*t)**2<.68**2)return true
  if((a.z>z)!==(b.z>z)&&x<a.x+dx*(z-a.z)/dz)inside=!inside
 }
 return inside
}
function trimmed(geo,skip){
 const ix=geo.index.array,out=new ix.constructor(ix.length)
 let j=0
 for(let i=0;i<ix.length;i+=3){
  if(skip(ix[i]))continue
  out[j++]=ix[i];out[j++]=ix[i+1];out[j++]=ix[i+2]
 }
 return new T.BufferAttribute(out.subarray(0,j),1)
}
export function buildWalls(model,tufts,parts){
 const loam=model.getObjectByName('Loam'),survey=loam.geometry,height=sampler(survey)
 const bench=terraces(survey,height)
 const initial=sampler(bench)
 const relief=highlands(bench,(x,z)=>initial(world([x,z]))),graded=sampler(bench)
 const canopy=model.getObjectByName('Canopy').geometry,fringe=tufts.mesh.geometry
 const full=[canopy.index,fringe.index]
 const group=new T.Group(),labels=[]
 const types=parts.slice(0,3).flatMap(m=>m.children)
 if(types.length!==7||canopy.attributes.position.count%12)throw Error('城墙或树冠模型结构不匹配')
 const layers=eras.map(({ring,gates,towers},period)=>{
  const path=ring.map(world)
  const p=canopy.attributes.position,skip=new Set()
  // Keep the gate approach clear in the low, south-facing exterior camera.
  const gateZ=6.95
  for(let i=0;i<p.count;i+=12){
   const x=p.getX(i),z=p.getZ(i)
   const approach=z>=gateZ-.1&&z<gateZ+2.42&&Math.abs(x+.3+.32*(z-gateZ))<1.24
   if(approach||clearance(path,x,z))skip.add(i/12)
  }
  const trimmedIndices=[trimmed(canopy,i=>skip.has(Math.floor(i/12))),trimmed(fringe,i=>skip.has(Math.floor(tufts.refs[i]/12)))]
  const batches=types.map(()=>[]),anchors=[],layout=new T.Group()
  function place(ids,a,b,c,sx,sy,sz,slope=0){
   const angle=Math.atan2(a.z-b.z,b.x-a.x)
   const M=new T.Matrix4().makeRotationY(angle).scale(new T.Vector3(sx,sy,sz)).setPosition(c)
   M.elements[1]=slope*sx
   for(const i of ids)batches[i].push(M)
  }
  const scale=.040
  for(let i=0;i<path.length;i++){
   const j=(i+1)%path.length,a=path[i],b=path[j],length=a.distanceTo(b)
   if(towers.includes(i)){
    const c=a.clone();c.y=height(c)-.028
    const dir=path[(i+path.length-1)%path.length].clone().sub(a).normalize().add(b.clone().sub(a).normalize()).normalize()
    place([5,6],a,a.clone().add(new T.Vector3(dir.z,0,-dir.x)),c,.049,scale,.049)
   }
   let start=towers.includes(i)?.069:-.027
   function span(end){
    const len=end-start,count=Math.max(1,Math.round(len/.461))
    if(len<=0)throw Error('城门间距不足')
    for(let n=0;n<count;n++){
     const l=lerp(a,b,(start+len*n/count)/length),r=lerp(a,b,(start+len*(n+1)/count)/length)
     const c=lerp(l,r,.5),left=height(l),right=height(r)
     c.y=Math.min(height(c),(left+right)/2)-.024
     const shelter=count>=4&&n===Math.floor(count/2)
     place(shelter?[3,4]:[3],a,b,c,(len/count+.023)/9.3,scale,.048,(right-left)*count/len)
    }
   }
   for(const [t,name] of gates[i]){
    const c=lerp(a,b,t),size=.053
    c.y=height(c)-.012
    span(length*t-size*3.84)
    place([0,1,2],a,b,c,size,scale*1.29,size)
    anchors.push({name,position:c.clone().add(new T.Vector3(0,scale*12.2,0))})
    start=length*t+size*3.84
   }
   span(length-(towers.includes(j)?.069:-.027))
  }
  for(const [i,transforms] of batches.entries()){
   if(!transforms.length)continue
   const part=types[i],mat=part.material.clone()
   mat.roughness=.91

   const obj=new T.InstancedMesh(part.geometry,mat,transforms.length)
   transforms.forEach((v,j)=>obj.setMatrixAt(j,v))
   obj.name=part.name;obj.castShadow=obj.receiveShadow=true
   layout.add(obj)
  }
  group.add(layout)
  for(let i=0;i<p.count;i+=12)if(clearSite(p.getX(i),p.getZ(i)))skip.add(i/12)
  const cityIndices=[trimmed(canopy,i=>skip.has(Math.floor(i/12))),trimmed(fringe,i=>skip.has(Math.floor(tufts.refs[i]/12)))]
  return {layout,trimmedIndices,cityIndices,anchors}
 })
 for(const m of new Set(types.map(p=>p.material)))m.dispose()
 const layer=layers[0]
 const district=parts.length>3?city(model,parts,graded,eras[0].ring,layer.anchors):null
 const disposeGarden=district&&garden(district)
 if(district){district.ramparts=layer.layout;district.relief=relief;district.land=bench;group.add(district.group)}
 const base=(x,z)=>height(world([x,z]))
 function select(period){
  loam.geometry=period===0?bench:survey
  layer.layout.visible=period!==2
  if(district)district.group.visible=period===0
  const [a,b]=[layer.cityIndices,layer.trimmedIndices,full][period]
  canopy.setIndex(a);fringe.setIndex(b)
 }
 const points=[...visits,['布政使司署',597.7,585],['按察使司署',576.4,614.9],['坡子街',570,593],['岳麓山',425,604],['橘子洲',535,545]]
 const sites=points.map(([name,x,z],i)=>{
  const position=world([x,z]);position.y=base(x,z)+(i===5?.63:.36)
  return {name,position}
 })
 const named=Object.fromEntries(sites.map(s=>[s.name,s]))
 function annotate(el,camera,period,stage){
  const anchors=period===1&&stage===0?layer.anchors:period!==0?[]:
    (stage===0?[named.巡抚署,named.太平街,named.天心阁,named.布政使司署,named.按察使司署,named.湘江码头]:
     stage===2?[named.岳麓山,named.岳麓书院,named.麓山寺,named.开福寺,named.天心阁,named.太平街,named.橘子洲]:
     stage===3?[named.岳麓山,named.岳麓书院,named.麓山寺]:[])
  while(labels.length<anchors.length){
   const tag=document.createElement('span')
   tag.className='wall-label'
   tag.style.cssText='position:absolute;pointer-events:none;white-space:nowrap;transform:translate(-50%,-115%);border-radius:4px;color:#fff4d1;border:1px solid #efdeb0bb;font:600 12px serif;box-shadow:0 2px 6px #12281c44'
   el.append(tag);labels.push(tag)
  }
  if(!labels.length)return
  const w=el.clientWidth,h=el.clientHeight,placed=[]
  labels.forEach((tag,i)=>{
   if(i>=anchors.length){tag.hidden=true;return}
   const anchor=anchors[i],compact=w<556||h<461,p=anchor.position.clone().project(camera)
   if(tag.textContent!==anchor.name)tag.textContent=anchor.name
   tag.style.background=period===1?'#233e34e8':'#603422e6'
   let x=(p.x+1)*w/2,y=(1-p.y)*h/2
   tag.style.fontSize=compact?'10px':'12px'
   tag.style.padding=compact?'2px 3px':'3px 7px'
   if(period===1&&!compact&&i<2)x+=i===0?-14:14
   if(compact&&period===1){
    x+=i<2?(i===0?-14:14):i<4?18:i===4?0:-20
    if(i===8)y-=5
    if(i===1)y+=3
   }
   const dx=compact?39:58,dy=compact?19:26
   tag.hidden=p.z>1||p.z< -1||x<22||x>w-22||y<(compact?29:58)||y>h-(compact?34:50)||placed.some(([u,v])=>Math.abs(u-x)<dx&&Math.abs(v-y)<dy)
   if(!tag.hidden){tag.style.left=x+'px';tag.style.top=y+'px';placed.push([x,y])}
  })
 }
 return {group,select,annotate,base,district,dispose(){disposeGarden?.();(loam.geometry===survey?bench:survey).dispose();district?.surface.dispose();district?.paving.map.dispose();district?.paving.trails.dispose();labels.forEach(t=>t.remove());group.traverse(m=>m.dispose?.())}}
}
