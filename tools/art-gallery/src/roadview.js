import * as T from 'three'

// The camera near plane must stay above the *rendered* ground, even behind
// a switchback. Limit the boom before a cliff, then raise its line of sight.
export function clearSlope(base,target,v,range){
 const flat=Math.hypot(v.x,v.z)
 if(flat<1e-5)return
 const dx=v.x/flat/.08182,dz=v.z/flat/.08312
 const x=576+target.x/.08182,z=540+target.z/.08312
 let run=range*flat,slope=v.y/flat,previous=0
 const n=Math.max(2,Math.ceil(run/.006))
 for(let i=1;i<=n;i++){
  const r=run*i/n
  const required=(base(x+r*dx,z+r*dz)+.018-target.y)/r
  // At a sheer wall there is no room to move backwards. Look over the
  // traveller instead of resuming the old boom behind the ridge.
  if(required>1.45&&required>slope&&previous>.048){run=previous;break}
  slope=Math.max(slope,required)
  previous=r
 }
 const horizontal=Math.min(run,range/Math.hypot(1,slope))
 v.x=horizontal*dx*.08182/range
 v.z=horizontal*dz*.08312/range
 v.y=horizontal*slope/range
}

// The navigation line omits the projecting corner towers and is narrower
// than the stones. Work in each instance's local axes, including its slope.
// The padding encloses the near plane, not just its centre.
const pad=.008
function rampartVolumes(layout){
 const volumes=[],matrix=new T.Matrix4(),size=new T.Vector3()
 for(const mesh of layout.children){
  mesh.geometry.computeBoundingBox()
  for(let i=0;i<mesh.count;i++){
   mesh.getMatrixAt(i,matrix)
   const inverse=matrix.clone().invert(),e=inverse.elements
   size.set(...[0,1,2].map(j=>pad*Math.hypot(e[j],e[j+4],e[j+8])))
   const add=box=>{
    box.expandByVector(size)
    volumes.push({box,inverse,world:box.clone().applyMatrix4(matrix)})
   }
   const b=mesh.geometry.boundingBox
   if(mesh.name==='Stone_piers'||mesh.name==='Vault_and_keystones'){
    // Keep an opening through both stone meshes. Narrow it under the arch.
    for(const side of [-1,1]){
     const pier=b.clone()
     if(side<0)pier.max.x=-1.24
     else pier.min.x=1.24
     add(pier)
    }
    const lintel=b.clone();lintel.min.y=2.16;add(lintel)
   }else if(mesh.name==='Wooden_watch_and_ladder'){
    const loft=b.clone();loft.min.y=4;add(loft)
    const ladder=b.clone();ladder.min.z=1.9;ladder.max.y=4
    ladder.min.x=-.5;ladder.max.x=.5;add(ladder)
   }else add(b.clone())
  }
 }
 const nearby=[],point=new T.Vector3(),ray=new T.Ray(),hit=new T.Vector3()
 function prepare(target,range,closed){
  nearby.length=0
  for(const item of volumes)if(item.world.distanceToPoint(target)<range+.22)nearby.push(item)
  for(const g of closed){
   if(Math.hypot(target.x-g.x,target.z-g.z)>range+.2)continue
   matrix.makeRotationY(Math.atan2(-g.v,g.u)).setPosition(g.x,g.top,g.z)
   const box=new T.Box3(new T.Vector3(-.085,-.156,-.019),new T.Vector3(.085,0,.019))
   nearby.push({box,inverse:matrix.clone().invert(),world:box.clone().applyMatrix4(matrix)})
  }
  // Older saves can put the focus inside a projecting plinth. Move only
  // the camera pivot to the closest free side, never the saved character.
  function inside(p){
   return nearby.some(o=>o.world.containsPoint(p)&&o.box.containsPoint(point.copy(p).applyMatrix4(o.inverse)))
  }
  if(!inside(target))return
  const p=new T.Vector3()
  for(let d=.004;d<=.2;d+=.004)for(let k=0;k<16;k++){
   const a=k*Math.PI/8
   p.set(target.x+Math.sin(a)*d,target.y,target.z+Math.cos(a)*d)
   if(!inside(p)){target.copy(p);return}
  }
 }
 function clip(target,v,range){
  for(const {box,inverse} of nearby){
   ray.set(target,v).applyMatrix4(inverse)
   if(box.containsPoint(ray.origin))return 0
   if(ray.intersectBox(box,hit)){
    // Convert back to a world distance for non-uniformly scaled walls.
    const m=inverse.elements
    const scale=Math.hypot(m[0]*v.x+m[4]*v.y+m[8]*v.z,m[1]*v.x+m[5]*v.y+m[9]*v.z,m[2]*v.x+m[6]*v.y+m[10]*v.z)
    range=Math.min(range,Math.max(0,ray.origin.distanceTo(hit)/scale-.001))
   }
  }
  return range
 }
 return {prepare,clip}
}

// Only the recovery is damped. Each camera pose, including a raised or
// recovering boom, must fit the current line of sight before it is used.
export function followCamera(layout,geo,yards){
 const walls=rampartVolumes(layout),last=new T.Vector3(),candidate=new T.Vector3()
 let previous=0,tilt=0
 function solve(target,v,d,{indoor=false,closed=[],dt=0}={}){
  const outdoor=!indoor
  const smooth=dt>0&&previous>0&&last.distanceTo(target)<.24
  const base=geo.base
  if(outdoor){
   const x=576+target.x/.08182,z=540+target.z/.08312
   target.y=Math.max(target.y,base(x,z)+.022)
   // A walkable point can be closer to a house than the lens radius.
   // Keep the focus within a shoulder width of the traveller.
   if(geo.blocked(x,z,.11)&&!geo.blocked(x,z)){
    for(let i=0;i<12;i++){
     const a=i*Math.PI/6,dx=Math.sin(a)*.15,dz=Math.cos(a)*.15
     if(!geo.blocked(x+dx,z+dz,.11)){
      target.x+=dx*.08182;target.z+=dz*.08312
      break
     }
    }
   }
  }
  walls.prepare(target,d,closed)
  function sweep(dir,length){
   length=walls.clip(target,dir,length)
   const n=Math.max(1,Math.ceil(length/.004))
   for(let i=1;i<=n;i++){
    const r=length*i/n,x=576+(target.x+dir.x*r)/.08182,z=540+(target.z+dir.z*r)/.08312,y=target.y+dir.y*r
    if(Math.abs(x-450.65)<1.52&&Math.abs(z-616.93)<1.52&&y>.947)return Math.max(0,r-.012)
    const hit=yards.obstruct(x,z,y)
    if(hit===true)return Math.max(0,r-.01)
    if(hit===false)continue
    const ground=base(x,z)
    const rail=Math.abs(x-455.25)<1.36&&Math.abs(z-618.2)<.65
    if(!rail&&y<ground+.31&&geo.blocked(x,z,Math.min(.11,r*3)))return Math.max(0,r-.009)
    if(y<ground+.012)return Math.max(0,r-.009)
   }
   return length
  }
  const pitch=Math.asin(v.y),az=Math.atan2(v.x,v.z)
  const orient=(vec,a)=>vec.set(Math.sin(az)*Math.cos(a),Math.sin(a),Math.cos(az)*Math.cos(a))
  if(outdoor){
   clearSlope(base,target,v,d)
   d*=v.length();v.normalize()
  }
  let range=sweep(v,d)
  if(outdoor&&range<Math.min(.145,d)){
   // Preserve the bearing. First try a raised shoulder view; if very
   // close to masonry, look nearly straight down on the same side.
   for(const a of [Math.atan2(.144,Math.max(.001,range)),1.44,1.565]){
    if(a<=Math.asin(v.y))continue
    const safe=sweep(orient(candidate,a),Math.min(d,.176))
    if(safe>range){v.copy(candidate);range=safe}
    if(range>=.12)break
   }
  }
  if(smooth){
   const f=Math.exp(-dt*12),angle=Math.asin(v.y)
   if(tilt>angle-pitch+.001){
    orient(candidate,Math.min(1.565,angle+(tilt-angle+pitch)*f))
    const safe=sweep(candidate,range)
    if(safe>=Math.min(range,.09)){v.copy(candidate);range=safe}
   }
   if(previous<range)range+=(previous-range)*f
  }
  last.copy(target);previous=range;tilt=Math.max(0,Math.asin(v.y)-pitch)
  return Math.max(.001,range)
 }
 return solve
}
