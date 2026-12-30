// All dimensions are in map units and include clearance for the traveler's feet.
function obstacles177(W,state){
 const cells=new Map(),key=(x,z)=>(x>>2)*1024+(z>>2)
 function add(x,z,r,kind='',j=0,rz=r){
  const o={x,z,r,rz,kind,j}
  for(let i=Math.floor((x-r)/4);i<=Math.floor((x+r)/4);i++)
   for(let k=Math.floor((z-rz)/4);k<=Math.floor((z+rz)/4);k++){
    let id=i*1024+k
    if(!cells.has(id))cells.set(id,[])
    cells.get(id).push(o)
   }
 }
 // The opening is wider than the player. Do not block the front step.
 for(const side of [-1,1]){
  for(let j=0;j<=22;j++)add(923+side*2.85,585.28+j*.179,.166,'rail')
  for(let j=0;j<=12;j++)add(923+side*(.76+j*.172),589.22,.166,'rail')
 }
 add(921,587.67,.56,'well')
 add(920.79,586.59,.66,'rack',0,.18)
 for(let i=0;i<3;i++)add(924.32+i*.35,587.57+i*.28,.27,'basket')
 for(const id of ['wood','rock'])for(let i=0;i<W.nodes[id][0];i++)
  add(...W.point(id,i),id==='rock'?.411:.248,id,i)
 add(926,576,2.71,'pond',0,1.86)
 function hit(x,z,pad=0){
  const list=cells.get(key(x,z))
  if(!list)return null
  for(const o of list){
   const a=x-o.x,b=z-o.z
   if(a*a/((o.r+pad)*(o.r+pad))+b*b/((o.rz+pad)*(o.rz+pad))>=1)continue
   if((o.kind==='wood'||o.kind==='rock')&&W.spent(state(),o.kind,o.j))continue
   if(o.kind==='pond'&&b>1.26&&Math.abs(a)<.29)continue
   return o
  }
  return null
 }
 function crosses(a,b){
  const dx=b[0]-a[0],dz=b[1]-a[1],n=Math.max(1,Math.ceil(Math.hypot(dx,dz)/.088))
  for(let j=1;j<=n;j++)if(hit(a[0]+dx*j/n,a[1]+dz*j/n,.009))return true
  return false
 }
 function install(f){
  // Preserve terrain height, door and slope checks at every step, including slides.
  const move=f.move,floor=f.floor
  const dock=floor(926,576)+.144*.082
  f.floor=(x,z,...args)=>Math.abs(x-926)<.35&&z>=577.13&&z<=578.03?dock:floor(x,z,...args)
  f.move=(p,dx,dz,closed)=>{
   const n=Math.max(1,Math.ceil(Math.hypot(dx,dz)/.04))
   dx/=n;dz/=n
   for(let i=0;i<n;i++){
    let q=move(p,dx,dz,closed),h=hit(q[0],q[1])
    if(h){
     let a=(p[0]-h.x)/(h.r*h.r),b=(p[1]-h.z)/(h.rz*h.rz)
     let m=(dx*b-dz*a)/(a*a+b*b||1)
     q=move(p,m*b,-m*a,closed)
     if(hit(q[0],q[1]))break
    }
    p=q
   }
   if(Math.abs(p[0]-926)<.35&&p[1]>=577.13&&p[1]<=578.03)return [p[0],p[1],dock]
   return p
  }
 }
 function forest(x,z,size,original,verge){
  const w=original?Math.min(.56,Math.max(.34,.226+size*.062))*(.9+.2*Math.cos(x*8)):
   Math.min(.347,Math.max(.213,.14+size*.076),.116*size+.031)*(verge?.76:1)
  add(x,z,.125+.79*w,'tree')
 }
 function detour(points,local,closed){
  const out=[points[0]]
  for(let i=1;i<points.length;i++){
   if(!crosses(out.at(-1),points[i])){out.push(points[i]);continue}
   while(i<points.length-1&&hit(points[i][0],points[i][1]))i++
   let path=local(out.at(-1),points[i],closed)
   if(!path.length)return []
   out.push(...path.slice(1))
  }
  return out
 }
 return {add,hit,crosses,install,forest,detour}
}
