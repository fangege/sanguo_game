import * as T from 'three'

// Coordinates refer to the half-resolution raster in survey.py. North is -Z.
// Follow the east bank. Only part of the old northern alignment is excavated.
// The four unlabelled openings are an interpretive arrangement for play.
export const eras=[
 {ring:[[557,555],[601,555],[600,580],[598,605],[558,606],[556,578]],
  gates:[[[.46,'北']],[[.84,'东']],[],[[.58,'南']],[],[[.41,'西']]],towers:[0,1,3,4]},
 // Ming names. Order clockwise from the north-west bend.
 {ring:[[567,509],[606,511],[607,555],[606,608],[596,623],[555,624],[558,596],[556,564],[560,540]],
  gates:[[[.21,'湘春门'],[.60,'新开门']],[],[[.08,'小吴门'],[.66,'浏阳门']],[],[[.60,'正南门']],[],[[.14,'德润门'],[.80,'临湘门']],[[.66,'草场门']],[[.29,'通货门']]],towers:[0,1,3,4,5]}
]
const world=([x,z])=>new T.Vector3((x-576)*.08182,0,(z-540)*.08312)
const lerp=(a,b,t)=>a.clone().lerp(b,t)

function sampleTerrain(terrain){
 const p=terrain.attributes.position,ix=terrain.index.array
 const mesh=new T.Mesh(new T.BufferGeometry(),new T.MeshBasicMaterial({side:T.DoubleSide}))
 const near=[]
 for(let i=0;i<ix.length;i+=3){
  const u=ix[i]
  if(Math.abs(p.getX(u))<4&&Math.abs(p.getZ(u)-2)<6)near.push(ix[i],ix[i+1],ix[i+2])
 }
 mesh.geometry.setAttribute('position',p).setIndex(near)
 const ray=new T.Raycaster(new T.Vector3(),new T.Vector3(0,-1,0))
 const height=v=>{
  ray.ray.origin.set(v.x,8,v.z)
  const hit=ray.intersectObject(mesh,false)[0]
  if(!hit||hit.point.y<=0)throw Error('城墙落点越过岸线')
  return hit.point.y
 }
 return height
}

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
 const height=sampleTerrain(model.getObjectByName('Loam').geometry)
 const canopy=model.getObjectByName('Canopy').geometry,fringe=tufts.mesh.geometry
 const full=[canopy.index,fringe.index]
 const group=new T.Group(),labels=[]
 const types=parts.flatMap(m=>m.children)
 if(types.length!==7||canopy.attributes.position.count%12)throw Error('城墙或树冠模型结构不匹配')
 const layers=eras.map(({ring,gates,towers},period)=>{
  const path=ring.map(world)
  const p=canopy.attributes.position,skip=new Set()
  // Keep the gate approach clear in the low, south-facing exterior camera.
  const gateZ=period?6.95:5.45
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
  const scale=period?.040:.043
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
    const c=lerp(a,b,t),size=period?.053:.061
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
   if(!period&&[0,1,3,5].includes(i))mat.color.setRGB(1.13,.97,.76)
   const obj=new T.InstancedMesh(part.geometry,mat,transforms.length)
   transforms.forEach((v,j)=>obj.setMatrixAt(j,v))
   obj.name=part.name;obj.castShadow=obj.receiveShadow=true
   layout.add(obj)
  }
  group.add(layout)
  return {layout,trimmedIndices,anchors}
 })
 for(const m of new Set(types.map(p=>p.material)))m.dispose()
 function select(period){
  layers.forEach(({layout},i)=>layout.visible=i===period)
  const [a,b]=layers[period]?.trimmedIndices||full
  canopy.setIndex(a);fringe.setIndex(b)
 }
 function annotate(el,camera,period,enabled){
  const anchors=layers[1].anchors
  const show=period===1&&enabled
  if(show&&!labels.length)for(const a of anchors){
   const tag=document.createElement('span')
   tag.textContent=a.name;tag.className='wall-label'
   tag.style.cssText='position:absolute;pointer-events:none;white-space:nowrap;transform:translate(-50%,-115%);padding:3px 7px;border-radius:4px;background:#233e34e8;color:#fff4d1;border:1px solid #efdeb0b0;font:600 12px serif;box-shadow:0 2px 6px #12281c44'
   el.append(tag);labels.push(tag)
  }
  if(!labels.length)return
  const w=el.clientWidth,h=el.clientHeight,placed=[]
  labels.forEach((tag,i)=>{
   const p=anchors[i].position.clone().project(camera),compact=w<556||h<461
   let x=(p.x+1)*w/2,y=(1-p.y)*h/2
   tag.style.fontSize=compact?'10px':'12px'
   tag.style.padding=compact?'2px 3px':'3px 7px'
   if(compact){
    const shift=i<2?(i===0?-14:14):i<4?18:i===4?0:-20
    x+=shift
    if(i===8)y-=5
    if(i===1)y+=3
   }
   const dx=compact?39:58,dy=compact?19:26
   tag.hidden=!show||p.z>1||p.z< -1||x<22||x>w-22||y<(compact?29:58)||y>h-(compact?34:50)||placed.some(([u,v])=>Math.abs(u-x)<dx&&Math.abs(v-y)<dy)
   if(!tag.hidden){tag.style.left=x+'px';tag.style.top=y+'px';placed.push([x,y])}
  })
 }
 return {group,select,annotate,dispose(){labels.forEach(t=>t.remove());group.traverse(m=>m.dispose?.())}}
}
