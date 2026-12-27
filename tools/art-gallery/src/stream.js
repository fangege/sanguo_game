import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
import bounds from './stream-bounds.json' with {type:'json'}
import {stepX,stepZ} from './walk.js'
import {woodland} from './woodland.js'
import {mountains} from './marches.js'
const tile=16
function color(g,tint){
 const a=new Float32Array(g.attributes.position.count*3),c=new T.Color(tint)
 for(let i=0;i<a.length;i+=3)c.toArray(a,i)
 g.setAttribute('color',new T.BufferAttribute(a,3))
 return g
}
function proxy(id,box){
 const [x,y,z,a,b,c]=box,w=a-x,h=b-y,d=c-z
 const i=+id.slice(-3),house=i<=6||i===9||i>=12&&i<=15||i>=38&&i<=43||i===47||i>=73&&i<=82
 const slab=(width,height,depth,top,col)=>color(new T.BoxGeometry(width,height,depth).translate((x+a)/2,top,(z+c)/2),col)
 if(!house)return slab(w,h,d,y+h/2,i===55||i===33?0x527f87:i>=28&&i<=32||i===52?0x8b994a:0x906340)
 const wall=slab(w*.88,h*.65,d*.85,y+h*.325,i===38?0xaa8355:0xdbc2a0)
 const roof=slab(w,h*.35,d,y+h*.825,i===38?0x826b47:0x414442)
 const p=roof.attributes.position
 for(let j=0;j<p.count;j++)if(p.getY(j)>y+h*.8){p.setZ(j,(z+c)/2+(p.getZ(j)-(z+c)/2)*.07);p.setX(j,(x+a)/2+(p.getX(j)-(x+a)/2)*.89)}
 roof.computeVertexNormals()
 return mergeGeometries([wall,roof])
}
export function placeholder(id){
 if(!bounds[id])return
 const scene=new T.Group()
 scene.add(new T.Mesh(proxy(id,bounds[id])))
 return {scene}
}
// One shared high-detail geometry per type, with bounded parallel requests.
// Late requests never resurrect retired cells or replace another scene's data.
export function detailCache(group,load,redraw){
 const records=new Map()
 for(const o of group.children)if(bounds[o.name])records.set(o.name,{o,low:o.geometry})
 let jobs=0,dead=false,queue=[],serial=0
 function assign(r,g){r.o.geometry=g;r.o.boundingSphere=null}
 async function pull(r){
  jobs++;r.pending=true
  try{
   const data=await load({id:r.o.name})
   if(dead||!r.want)return
   const gltf=await new GLTFLoader().parseAsync(data,'')
   const g=mergeGeometries(gltf.scene.children.map(n=>n.geometry))
   gltf.scene.traverse(n=>{n.geometry?.dispose();n.material?.dispose()})
   if(dead||!r.want){g.dispose();return}
   if(+r.o.name.slice(-3)<13){
    g.computeBoundingBox()
    const size=g.boundingBox.getSize(new T.Vector3()),center=g.boundingBox.getCenter(new T.Vector3())
    g.translate(-center.x,-g.boundingBox.min.y,-center.z);g.scale(1/size.x,1/size.y,1/size.z)
   }
   r.high=g;assign(r,g);serial++;redraw()
  }catch{r.retry=Date.now()+5000}
  finally{jobs--;r.pending=false;pump()}
 }
 function pump(){
  while(!dead&&jobs<4&&queue.length){const r=queue.shift();if(!r.pending&&!r.high&&r.want&&!(Date.now()<r.retry))pull(r)}
 }
 function request(ids){
  queue=[]
  for(const [id,r] of records){
   r.want=ids.has(id)
   if(r.want)queue.push(r)
   else if(r.high){assign(r,r.low);r.high.dispose();r.high=null;serial++}
  }
  queue.sort((a,b)=>(a.distance??Infinity)-(b.distance??Infinity))
  pump()
 }
 let previous
 function exhibit(p){
  if(previous&&p.distanceToSquared(previous)<.045&&![...records.values()].some(r=>r.want&&r.retry&&Date.now()>=r.retry&&!r.high))return
  previous=p.clone()
  const ids=new Set()
  for(const [id,{o}] of records){
   const a=o.instanceMatrix.array
   let d=Infinity
   for(let j=0;j<o.count*16;j+=16)d=Math.min(d,(a[j+12]-p.x)**2+(a[j+14]-p.z)**2)
   records.get(id).distance=d
   if(d<3.35**2)ids.add(id)
  }
  request(ids)
 }
 return {request,exhibit,invalidate(){previous=null},get serial(){return serial},
  dispose(){dead=true;queue=[];for(const r of records.values()){r.high?.dispose();r.low.dispose()}}}
}
export function blocksFor(district,old,cargo){
 const {group,base,stream}=district
 const tiles=new Map(),types=[],far=new Map(),mat=new T.MeshLambertMaterial({vertexColors:true})
 const root=new T.Group(),rim=mountains(base)
 root.add(rim);root.visible=false;group.add(root)
 for(const o of group.children){
  if(!o.isInstancedMesh||old.includes(o)||o===cargo||o.name==='Leaves')continue
  types.push([o,o.count])
  const m=new T.Matrix4(),point=new T.Vector3(),a=o.instanceMatrix.array
  const i=+o.name.slice(-3)
  const landmark=o.name==='Hall'||i<=6||i===9||i>=12&&i<=15||i>=38&&i<=43||i===47||i>=73&&i<=82||i===52||i===28||i===55
  if(landmark){
   o.geometry.computeBoundingBox()
   const b=o.geometry.boundingBox
   far.set(o,proxy(o.name==='Hall'?'CS-012':o.name,[...b.min.toArray(),...b.max.toArray()]))
  }
  for(let j=0;j<o.count;j++){
   if(o.userData.trunks?.has(j)||o.userData.yard?.has(j)&&!landmark)continue
   const k=j*16
   m.fromArray(a,k);point.setFromMatrixPosition(m)
   const x=point.x/stepX+576,z=point.z/stepZ+540,u=Math.floor(x/tile),v=Math.floor(z/tile),key=u+':'+v
   if(!tiles.has(key))tiles.set(key,{x:(u+.5)*tile,z:(v+.5)*tile,items:new Map(),level:0})
   const list=tiles.get(key).items
   if(!list.has(o))list.set(o,[])
   list.get(o).push(j)
  }
 }
 function unload(cell){
  if(!cell.children)return
  for(const mesh of cell.children){mesh.removeFromParent();mesh.dispose()}
  cell.children=null;cell.level=0
 }
 function mount(cell,level){
  unload(cell);cell.level=level;cell.children=[]
  if(!level)return
  for(const [o,source] of cell.items){
   const index=level===2?source.filter(i=>!o.userData.yard?.has(i)):source
   if(!index.length)continue
   if(level===1&&!far.has(o))continue
   const mesh=new T.InstancedMesh(level===2?o.geometry:far.get(o),level===2?o.material:mat,index.length)
   mesh.name=o.name+' · '+(level===2?'近':'远')
   mesh.castShadow=level===2;mesh.receiveShadow=true
   const t=new T.Matrix4(),c=new T.Color()
   index.forEach((j,k)=>{o.getMatrixAt(j,t);mesh.setMatrixAt(k,t);if(o.instanceColor){o.getColorAt(j,c);mesh.setColorAt(k,c)}})
   mesh.userData.source=o
   root.add(mesh);cell.children.push(mesh)
  }
 }
 let last,serial=-1,retry=0
 function update(p){
  if(!p){
   root.visible=false;last=null
   for(const cell of tiles.values())unload(cell)
   for(const [o,n] of types)o.count=n
   stream?.invalidate()
   return
  }
  if(!last||Math.hypot(p[0]-last[0],p[1]-last[1])>1.3||Date.now()>retry){
   retry=Date.now()+6000;last=p.slice();root.visible=true
   for(const [o] of types)o.count=0
   const ids=new Set()
   for(const cell of tiles.values()){
    const d=Math.hypot(Math.max(0,Math.abs(cell.x-p[0])-tile/2),Math.max(0,Math.abs(cell.z-p[1])-tile/2))
    const level=d<(cell.level===2?24:20)?2:d<(cell.level?174:160)?1:0
    if(cell.level!==level)mount(cell,level)
    if(d<34)for(const o of cell.items.keys())ids.add(o.name)
   }
   stream?.request(ids)
  }
  if(stream&&serial!==stream.serial){
   serial=stream.serial
   for(const cell of tiles.values())if(cell.level===2)for(const m of cell.children){
    const src=m.userData.source
    if(m.geometry!==src.geometry){m.geometry=src.geometry;m.boundingSphere=null}
   }
  }
 }
 return {update,tiles,root,dispose(){update();root.removeFromParent();rim.geometry.dispose();rim.material.dispose();mat.dispose();for(const g of far.values())g.dispose()}}
}

// Page foliage indices independently of the continuous elevation and river
// surfaces. Keep the vertex attributes shared with the gallery/palette.
export function forestPages(model,tufts,district,uniforms){
 const canopy=model.getObjectByName('Canopy').geometry
 const fringe=tufts.mesh.geometry
 let center,active=false,grove
 const near=new Uint8Array(canopy.attributes.position.count/12)
 function split(geometry,ref,range){
  const pos=canopy.attributes.position,bins=new Map(),initial=geometry.index
  const indices=initial.array
  for(let i=0;i<indices.length;i+=3){
   const j=Math.floor((ref?ref[indices[i]]:indices[i])/12)*12
   const x=Math.floor((pos.getX(j)/stepX+576)/32),z=Math.floor((pos.getZ(j)/stepZ+540)/32)
   const k=x*256+z
   if(!bins.has(k))bins.set(k,{x:x*32+16,z:z*32+16,data:[]})
   const a=bins.get(k).data
   a.push(indices[i],indices[i+1],indices[i+2])
  }
  for(const entry of bins.values())entry.data=Uint32Array.from(entry.data)
  const g=new T.BufferGeometry(),packed=new T.BufferAttribute(new Uint32Array(indices.length),1).setUsage(T.DynamicDrawUsage)
  g.setIndex(packed)
  return {update(p){
   if(!p){geometry.setIndex(initial);geometry.setDrawRange(0,Infinity);return}
   let count=0
   for(const cell of bins.values()){
    if(Math.hypot(cell.x-p[0],cell.z-p[1])>range)continue
    if(Math.hypot(cell.x-p[0],cell.z-p[1])>78){
     packed.array.set(cell.data,count);count+=cell.data.length
    }else{
     const a=cell.data
     for(let i=0;i<a.length;i+=3){
      if(near[Math.floor((ref?ref[a[i]]:a[i])/12)])continue
      packed.array[count++]=a[i];packed.array[count++]=a[i+1];packed.array[count++]=a[i+2]
     }
    }
   }
   geometry.setIndex(packed);geometry.setDrawRange(0,count)
   packed.clearUpdateRanges();if(count)packed.addUpdateRange(0,count)
   packed.needsUpdate=true
  },dispose(){g.dispose()}}
 }
 let sets
 return {sight(target){grove?.sight(target)},update(p){
  if(!p&&!active)return
  if(p&&center&&Math.hypot(p[0]-center[0],p[1]-center[1])<2.5)return
  active=!!p;center=p?.slice()
  grove??=woodland(district,canopy,uniforms,near)
  grove.update(p)
  sets??=[split(canopy,null,200),split(fringe,tufts.refs,68)]
  for(const s of sets)s.update(p)
 },dispose(){grove?.dispose();for(const s of sets||[])s.dispose()}}
}
