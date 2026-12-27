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

// Navigation can pass through the arch, but the abutments and overhanging
// stones are wider than the walk collision line. Clip against actual meshes.
export function gateCamera(layout){
 const ray=new T.Raycaster(),direction=new T.Vector3(),hits=[]
 function clip(target,v,range){
  hits.length=0
  ray.set(target,direction.copy(v).normalize())
  ray.far=range+.016
  ray.intersectObjects(layout.children,false,hits)
  return hits.length?Math.min(range,Math.max(.018,hits[0].distance-.016)):range
 }
 return (target,v,range)=>{
  const short=clip(target,v,range)
  if(short>=range||short>.145)return short
  // Look down the lane from above the shoulder rather than zooming into
  // the backpack. Retest the raised ray against the arch and gatehouse.
  v.normalize()
  v.y=Math.max(v.y,.144/short)
  v.normalize()
  return clip(target,v,Math.min(.185,Math.hypot(.14,short)))
 }
}
