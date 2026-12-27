import {bankBed} from './bankways.js'
import {byways,forks} from './byways.js'
import {approach,inGorge} from './gorge.js'
import * as T from 'three'
import {ridgeways} from './ridgeways.js'

const {sin,cos,hypot,min,max,floor}=Math
const smooth=T.MathUtils.smoothstep,mix=T.MathUtils.lerp
const key=(x,z)=>floor(x/4)*1024+floor(z/4)
const dist=(a,b)=>hypot(a[0]-b[0],a[1]-b[1])

// A common vertical alignment for the trail cut and its stonework. Keep the
// abbey landing and the lookout fixed, losing height on the return journey.
function profiles(base){
 const bins=new Map(),lines=[]
 for(const [id,line] of [...ridgeways,...byways.slice(0,4)].entries()){
  const ps=[],h=[]
  let s=0
  for(let i=1;i<line.length;i++){
   const a=line[i-1],b=line[i],l=dist(a,b),n=Math.ceil(l/.65)
   for(let j=i===1?0:1;j<=n;j++){
    const x=mix(a[0],b[0],j/n),z=mix(a[1],b[1],j/n)
    ps.push([x,z,base(x,z),s+l*j/n])
   }
   s+=l
  }
  if(!id){
   const start=ps[0][2],top=ps.at(-1)[2]
   for(const p of ps)p[2]=mix(start,top,Math.min(1,Math.max(0,(p[3]-3)/(s-4))))
  }else{
   // Average upper and lower slope envelopes rather than accumulating
   // individual terrain spikes into long stretches of elevated road.
   for(const sign of [-1,1]){
    for(let i=0;i<ps.length;i++)h[i]=sign*ps[i][2]
    for(const dir of [1,-1])for(let i=dir>0?1:ps.length-2;i>=0&&i<ps.length;i+=dir){
     h[i]=min(h[i],h[i-dir]+.036*dist(ps[i],ps[i-dir]))
    }
    for(let i=0;i<ps.length;i++)ps[i][4]=(ps[i][4]||0)+sign*h[i]/2
   }
   const start=ps[0][2],top=ps.at(-1)[2]
   for(const p of ps){
    const t=.034*p[3],u=.034*(s-p[3])
    p[2]=max(start-t,top-u,min(start+t,top+u,p[4]))
   }
  }
  if(id>=ridgeways.length){
   // Keep the junction flush with the original bench at both ends.
   const a=nearest(...ps[0]).y,b=nearest(...ps.at(-1)).y
   for(const p of ps){
    const t=p[3]/s,grade=mix(a,b,t)
    p[2]=grade+Math.sin(Math.PI*t)*max(-.084,min(.084,p[2]-grade))
   }
  }
  lines.push(ps)
  for(let i=1;i<ps.length;i++){
   const a=ps[i-1],b=ps[i],dx=b[0]-a[0],dz=b[1]-a[1]
   const seg={a,b,dx,dz,inv:1/(dx*dx+dz*dz),id}
   for(let x=floor((a[0]-8)/4);x<=floor((a[0]+8)/4);x++)
    for(let z=floor((a[1]-8)/4);z<=floor((a[1]+8)/4);z++){
     const k=x*1024+z
     if(!bins.has(k))bins.set(k,[])
     bins.get(k).push(seg)
    }
  }
 }
 function nearest(x,z){
  const list=bins.get(key(x,z))
  if(!list)return
  let d=21,y,id,s
  for(const e of list){
   const u=x-e.a[0],v=z-e.a[1],f=min(1,max(0,(u*e.dx+v*e.dz)*e.inv))
   const r=(u-e.dx*f)**2+(v-e.dz*f)**2
   if(r<d){d=r;y=mix(e.a[2],e.b[2],f);s=mix(e.a[3],e.b[3],f);id=e.id}
  }
  if(id!=null)return {d:Math.sqrt(d),y,id,s}
 }
 // A broad shoulder follows the average slope through switchbacks.
 // Weight by segment length so that rounded corners do not dominate.
 function shoulder(x,z,y){
  let sum=0,w=0,closest=49
  for(const e of bins.get(key(x,z))||[]){
   const d=(x-e.a[0])**2+(z-e.a[1])**2
   if(d>=49)continue
   const k=(1-d/49)**3/Math.sqrt(e.inv)
   sum+=k*e.a[2];w+=k;closest=min(closest,d)
  }
  return w?mix(y,sum/w,.91*(1-smooth(closest,1,44))):y
 }
 return {nearest,lines,shoulder,binsNear:(x,z)=>bins.has(key(x,z))}
}

// Split shared edges rather than overlaying another mesh on the survey.
// Preserve surveyY for contours, including every interpolated vertex.
export function highlands(g,base){
 const {nearest,lines,shoulder,binsNear}=profiles(base)
 const lower=approach(base)
 // Build a contiguous level shoulder under each roadside stop.
 const pads=forks.map(({p:[x,z],dx,dz},i)=>({x,z,dx,dz,y:i<4?nearest(x,z).y:base(x,z)}))
 function landing(x,z){
  for(const pad of pads){
   const u=x-pad.x,v=z-pad.z
   if(Math.abs(u)>7||Math.abs(v)>7)continue
   const edge=max(Math.abs(u*pad.dx+v*pad.dz-2)-1.96,Math.abs(v*pad.dx-u*pad.dz)-2.34)
   if(edge<2.1)return {edge,y:pad.y}
  }
 }
 const {position:p,color,surveyY}=g.attributes
 const xs=[],zs=[],ys=[],raw=[],colors=[],mid=new Map()
 for(let i=0;i<p.count;i++){
  xs.push(p.getX(i)/.08182+576);zs.push(p.getZ(i)/.08312+540);ys.push(p.getY(i))
  raw.push(surveyY.getX(i));colors.push(color.getX(i),color.getY(i),color.getZ(i))
 }
 function split(a,b){
  const l=(xs[a]-xs[b])**2+(zs[a]-zs[b])**2
  if(l<.024)return -1
  const x=(xs[a]+xs[b])/2,z=(zs[a]+zs[b])/2,h=(ys[a]+ys[b])/2
  const pad=landing(x,z),bed=bankBed(x,z)
  if(!bed&&!pad&&h<1.28&&!binsNear(x,z)&&!inGorge(x,z))return -1
  const k=min(a,b)*2097152+max(a,b)
  if(mid.has(k))return mid.get(k)
  const trail=nearest(x,z)
  let width=h>1.28?(x>390&&x<466&&z>560&&z<674?1.12:2.55):Infinity
  if(trail){
   const fine=trail.id===0
   width=min(width,(fine?.27:.43)+max(0,trail.d-.71)*.81)
  }
  width=min(width,bed?.width??Infinity,lower.width(x,z),pad?.41:Infinity)
  if(Math.abs(x-496.56)<2.6&&Math.abs(z-632.67)<2.5)width=min(width,.29)
  if(l<=width*width)return -1
  const v=xs.length
  mid.set(k,v);xs.push(x);zs.push(z);ys.push(h);raw.push((raw[a]+raw[b])/2)
  for(let j=0;j<3;j++)colors.push((colors[3*a+j]+colors[3*b+j])/2)
  return v
 }
 // Apply the same edge decision to both incident triangles in a pass.
 let triangles=g.index.array
 for(let level=0;level<6;level++){
  const next=[]
  mid.clear()
  function two(a,b,c,u,v){
   next.push(u,b,v,a,u,v,a,v,c)
  }
  for(let i=0;i<triangles.length;i+=3){
   const a=triangles[i],b=triangles[i+1],c=triangles[i+2]
   const u=split(a,b),v=split(b,c),w=split(c,a)
   if(u>=0&&v>=0&&w>=0)next.push(a,u,w,u,b,v,w,v,c,u,v,w)
   else if(u>=0&&v>=0)two(a,b,c,u,v)
   else if(v>=0&&w>=0)two(b,c,a,v,w)
   else if(w>=0&&u>=0)two(c,a,b,w,u)
   else if(u>=0)next.push(a,u,c,u,b,c)
   else if(v>=0)next.push(b,v,a,v,c,a)
   else if(w>=0)next.push(c,w,b,w,a,b)
   else next.push(a,b,c)
  }
  triangles=next
  if(!mid.size)break
 }
 const pos=new Float32Array(xs.length*3)
 for(let i=0;i<xs.length;i++){
  const x=xs[i],z=zs[i],h=ys[i],t=nearest(x,z)
  const ramp=smooth(h,.78,2.4),keep=smooth(max(Math.abs(x-443)-18,Math.abs(z-624)-8),0,4)
  // Oblique ledges, shallow folded gullies and broken spurs. Keep the
  // temple terraces, waterways and the flood plain at the original datum.
  const ledge=h*3.9+.049*x+.063*z+.15*sin(.82*x-.66*z)
  const tooth=smooth(ledge-floor(ledge),.25,.68)-(ledge-floor(ledge))
  const folds=.056*sin(.9*x+.38*z+.85*cos(.56*z))+.047*cos(.57*z-.21*x)+.07*tooth
  const skirt=binsNear(x,z)?mix(h,shoulder(x,z,h),keep*smooth(h,.17,.7)):h
  let y=skirt+ramp*keep*folds
  if(t&&h>.015){
   const main=t.id===0
   if(main){
    const bank=2.39+.169*(617.4-z)+.025*(436-x)
    const w=smooth(t.s,3,9)*(1-smooth(t.d,1.3,4.2))*(1-smooth(t.s,71,84))*smooth(618.9-z,0,2.1)
    y=mix(y,bank+.42*folds,w)
   }
   const w=(1-smooth(t.d,main?.64:.84,main?1.31:2.48))*smooth(h,.015,.045)
   y=mix(y,t.y,w)
  }
  const pad=landing(x,z)
  if(pad&&h>.015)y=mix(y,pad.y,1-smooth(pad.edge,0,2.1))
  y=lower.shape(x,z,y)
  const bed=bankBed(x,z)
  if(bed){
   // Fade into the original academy forecourt and gorge path at the fork.
   const join=inGorge(x,z)?max(smooth(x,461,461.9),smooth(z,624.12,624.87)*smooth(x,459.37,459.9)):1
   y=mix(y,bed.y,bed.weight*join)
  }
  // Keep the riverside hut and its front stoop on a single shallow bench.
  const quay=max(Math.abs(x-496.56)-1.04,Math.abs(z-632.67)-.78)
  if(quay<.94)y=mix(y,.077,smooth(z,631.72,631.99)*(1-smooth(quay,0,.94)))
  pos[3*i]=(x-576)*.08182;pos[3*i+1]=y;pos[3*i+2]=(z-540)*.08312
 }
 g.setAttribute('position',new T.BufferAttribute(pos,3))
 g.setAttribute('surveyY',new T.Float32BufferAttribute(raw,1))
 g.setAttribute('color',new T.Float32BufferAttribute(colors,3))
 g.deleteAttribute('normal');g.deleteAttribute('_dye')
 g.setIndex(triangles);g.computeVertexNormals();g.computeBoundingBox();g.computeBoundingSphere()
 return {nearest,lines,lower:lower.nodes}
}
