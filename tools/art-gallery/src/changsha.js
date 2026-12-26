import * as T from 'three'

// Grid of the original survey. Each cell represents about 27 m. North is -Z.
export const cityAssets=['CITY-001','CITY-002','CITY-003','SCENE-001','ENV-032','ENV-012']
export const world=([x,z])=>new T.Vector3((x-576)*.08182,0,(z-540)*.08312)
const PI=Math.PI
export const visits=[
 ['太平街',565.6,581,-.31,1.05,1.34,.08],
 ['巡抚署',582,531,-.53,.95,1.11,.12],
 ['岳麓书院',453,625,1.65,1.18,.74,.12],
 ['麓山寺',433,623,1.26,.98,-.56,.105],
 ['开福寺',586,448,-.72,1.08,1.65,.13],
 ['天心阁',600.9,615.5,1.37,.97,1.48,.29]
]
// Bucket terrain triangles by position. The city shares the actual GLB surface.
export function sampler(terrain){
 const p=terrain.attributes.position,ix=terrain.index.array,bins=new Map()
 for(let i=0;i<ix.length;i+=3){
  const tri=[ix[i],ix[i+1],ix[i+2]].map(n=>new T.Vector3().fromBufferAttribute(p,n))
  const xs=tri.map(v=>v.x),zs=tri.map(v=>v.z)
  if(xs[0]<-16||xs[0]>5||zs[0]<-11||zs[0]>11)continue
  for(let x=Math.floor(Math.min(...xs));x<=Math.max(...xs);x++)
   for(let z=Math.floor(Math.min(...zs));z<=Math.max(...zs);z++){
    const k=x*256+z
    if(!bins.has(k))bins.set(k,[])
    bins.get(k).push(tri)
   }
 }
 const ray=new T.Ray(new T.Vector3(),new T.Vector3(0,-1,0)),hit=new T.Vector3()
 return v=>{
  ray.origin.set(v.x,8,v.z)
  for(const t of bins.get(Math.floor(v.x)*256+Math.floor(v.z))||[])
   if(ray.intersectTriangle(...t,false,hit))return hit.y
  throw Error('地表缺失 '+[v.x,v.z])
 }
}
export function clearSite(x,z){
 const u=x/.08182+576,v=z/.08312+540
 return ((u-586)**2/145+(v-448)**2/215<1)||
  (v>453&&v<510&&Math.abs(u-(585-(v-454)*.176))<5.4)||
  (u>425&&u<471&&v>614&&v<636&&Math.abs(v-624)<(u<461?9:5))
}
// Bench the two hillside sites only in the built-up view. Contours use surveyY.
export function terraces(survey,height){
 const ground=survey.clone(),p=ground.attributes.position
 const sites=[[453,625,6,4],[433,623,4.5,3.2]].map(([x,z,a,b])=>[x,z,a,b,height(world([x,z]))])
 const original=new Float32Array(p.count)
 for(let i=0;i<p.count;i++){
  const u=p.getX(i)/.08182+576,v=p.getZ(i)/.08312+540
  original[i]=p.getY(i)
  for(const [x,z,a,b,y] of sites){
   const edge=Math.max(Math.abs(u-x)-a,Math.abs(v-z)-b)
   if(edge<5.8)p.setY(i,T.MathUtils.lerp(y-.013*(u-x),original[i],T.MathUtils.smoothstep(edge,2,5.8)))
  }
 }
 ground.computeVertexNormals()
 for(const g of [survey,ground])g.setAttribute('surveyY',new T.BufferAttribute(original,1))
 return ground
}
export function city(model,parts,height,ring,gates){
 const group=new T.Group();group.name='长沙府城'
 let seed=1864
 const rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
 const base=(x,z)=>height(world([x,z]))
 const batches=new Map(),templates=new Map()
 const source=(id,g,vertex=true)=>{templates.set(id,{g,vertex});batches.set(id,[])}
 const slice=(part,start,count)=>{
  const g=part.geometry.clone()
  g.setIndex(new T.BufferAttribute(g.index.array.slice(3*start,3*(start+count)),1))
  g.translate(5.9,-.352,1.34).rotateY(-.16)
  return g
 }
 // Isolate the first original courtyard house in SCENE-001 (atelier/valley/land.py).
 for(const [name,start,count] of [['Roof',0,376],['Wood',2278,152],['Lime',0,32]])
  source(name,slice(parts[3].getObjectByName(name),start,count))
 for(const [j,key] of [[4,'Market'],[5,'Homes']])parts[j].traverse(n=>{if(n.isMesh)source(key,n.geometry.clone())})
 const pavilion=parts[0].children[2].geometry.clone().translate(0,-4,0)
 // Remove the military pennants for civil buildings.
 // The last 408 triangles are the paired flags in CITY-001.
 if(pavilion.index.count!==103152)throw Error('城门顶楼结构已变更')
 pavilion.setIndex(new T.BufferAttribute(pavilion.index.array.slice(0,101928),1))
 source('Hall',pavilion)
 source('Stone',new T.BoxGeometry(),false)
 source('Leaves',new T.DodecahedronGeometry(1,0),false)
 source('Lamp',new T.SphereGeometry(1,7,5),false)
 const draw=(name,x,z,y,w,h,d,yaw=0,color=0xffffff)=>{
  const point=world([x,z]);point.y=y
  const mat=new T.Matrix4().makeRotationY(yaw).scale(new T.Vector3(w*.08182,h*.082,d*.08312)).setPosition(point)
  batches.get(name).push([mat,new T.Color(color)])
 }
 const box=(x,z,y,w,h,d,c,rot=0)=>draw('Stone',x,z,y,w,h,d,rot,c)
 const canvas=document.createElement('canvas');canvas.width=canvas.height=2048
 const ctx=canvas.getContext('2d')
 ctx.scale(2048/224,2048/224);ctx.translate(-400,-432)
 const paint=(x,z,w,d,c,r=0)=>{
  ctx.save();ctx.translate(x,z);ctx.rotate(-r);ctx.fillStyle=c;ctx.fillRect(-w/2,-d/2,w,d);ctx.restore()
 }
 function line(ps,w,color){
  ctx.beginPath();for(const [x,z] of ps)ctx.lineTo(x,z)
  ctx.strokeStyle=color;ctx.lineWidth=w;ctx.lineCap='round';ctx.lineJoin='round';ctx.stroke()
 }
 ctx.beginPath();for(const [x,z] of ring)ctx.lineTo(x,z)
 ctx.closePath();ctx.fillStyle='#b49b69cf';ctx.fill()
 const roads=[],reserves=[]
 function road(ps,w=1.05,kind='street'){
  if(kind!=='path')for(let i=1;i<ps.length;i++)roads.push([...ps[i-1],...ps[i],w/2])
  line(ps,w+.33,'#725742')
  line(ps,w,kind==='stone'?'#b8aea0':'#e0c393')
  if(w>1.3)line(ps,w*.64,kind==='stone'?'#ddd2bd':'#f2d5a2')
 }
 const g=gates.map(v=>[v.position.x/.08182+576,v.position.z/.08312+540])
 road([g[0],[575,528],[575,546],[574,566],[574,580],[573,596],[572,610],g[4]],1.54)
 road([g[1],[590,530],[589,548],[590,563],[589,580],[588,599],[589,618]],1.24)
 road([g[8],[570,531],[575,531]],1.22)
 road([g[7],[575,548],[589,548],[600,548]],1.32,'stone')
 road([g[2],[591,559],[574,560],[559,560]],1.26)
 road([g[6],[565,570],[574,570],[590,572],[604,572]],1.48,'stone')
 road([g[3],[598,590],[589,589],[574,587],[565,588],[558,588]],1.4)
 road([g[5],[565,592],[573,593],[581,594],[589,597]],1.33,'stone')
 road([[557,607],[572,608],[581,608],[596,607],[605,608]],1.1)
 road([[565,570],[565.7,578],[565,585],[565,592]],1.54,'stone')
 for(const [u,v] of [[573,574],[577,576.5],[581,582],[585,584.7]])
  road([[559,u-.7],[565.5,u],[574,v]],.56,'stone')
 for(const ps of [
  [[568,518],[588,519],[604,517]],[[591,537],[604,536]],[[567,541],[575,540]],
  [[566,533],[567,558]],[[598,512],[598,547]],[[563,553],[590,554],[605,553]],
  [[580,543],[582,581],[581,594]],[[597,559],[598,576]],[[574,580],[590,581],[605,579]],
  [[599,590],[599,608]],[[565,594],[566,622]],[[557,599],[573,601],[579,601]],
  [[579,613],[594,614]],[[562,616],[573,616]],[[581,594],[580,617]]
 ])road(ps,.62)
 road([g[0],[576,500],[581,482],[583,464],[586,455]],1.02,'path')
 road([[484,628],[467,626],[458,625],[454,623],[450,621],[447,620],[446,624],[441,625],[442,622],[438,623],[435,623]],.88,'path')
 // Districts, courtyards, masonry and timber facades. Measurements below are in grid cells.
 function shade(x,z,w,d,r=0){paint(x+.18,z-.14,w*1.07,d*1.13,'#392c23a0',r)}
 function tree(x,z,s=1,y=base(x,z)){
  shade(x,z,s,s)
  box(x,z,y+.035*s,.105*s,1.05*s,.105*s,0x68422c)
  const tint=[0x577535,0x74943c,0x395f39,0x447731,0x8b9b42,0x879c49][Math.floor(rand()*6)]
  for(let j=0;j<4;j++)draw('Leaves',x+(rand()-.5)*s*.63,z+(rand()-.5)*s*.63,y+(.065+rand()*.04)*s,s*.45,s*(.42+.45*rand()),s*.46,rand()*3,tint)
 }
 function home(x,z,w,d,h,angle=0,y=base(x,z),special=false){
  shade(x,z,w,d,angle)
  const col=special?0xffffeb:[0xe2e1cd,0xfffcf8,0xe6eaf2,0xf5dfc2][Math.floor(rand()*4)]
  box(x,z,y-.016,w*.775,.44,d*.735,0x847358,angle)
  for(const name of ['Wood','Roof','Lime'])draw(name,x,z,y,w/2.2,h/1.41,d/1.6,angle,name==='Roof'?(special?0xd4e7ed:[0xc1b8ae,0xcacdd4,0xaab3bf,0xe7d2c4,0xf8f2f1][Math.floor(rand()*5)]):col)
 }
 function hall(x,z,w,y,r=0,h=w*.55){
  shade(x,z,w,w*.6,r)
  box(x,z,y-.008,w*.94,.34,w*.6,0xb7a58b,r)
  box(x,z,y+.008,w*.89,.12,w*.55,0xd1bb93,r)
  draw('Hall',x,z,y+.01,w/8.35,h/5.16,w/8.2,r)
 }
 function court(name,x,z,w,d,angle=0,temple=false){
  const cos=Math.cos(angle),sin=Math.sin(angle)
  const at=(u,v)=>[x+cos*u+sin*v,z-sin*u+cos*v]
  reserves.push([x,z,(angle?d:w)/2+.56,(angle?w:d)/2+.56])
  paint(x,z,w,d,'#d7c294',angle)
  const hill=name==='麓山寺'||name==='岳麓书院'
  let previous,entry
  for(let i=0;i<3;i++){
   const v=d*(i-1)/3
   const [cx,cz]=at(0,v),rise=hill?.04:.018
   const y=Math.max(...[-.4,0,.4].map(t=>base(...at(t*w,v))))+rise
   const depth=hill?.145:.11
   if(hill&&i>0){
    for(let j=0;j<7;j++){
     const [a,b]=at(0,v-d/6+.08+j*.105)
     const top=T.MathUtils.lerp(previous,y,j/7)+.002
     box(a,b,top-.041,w*.22,1,.115,0xb8ac93,angle)
    }
   }
   previous=entry=y
   box(cx,cz,y-depth/2,w,depth/.082,d/3+.03,i%2?0xb7a480:0xc2b393,angle)
   const [hx,hz]=at(0,v-d*.068)
   if(i<2)hall(hx,hz,w*(i===0?.61:.52),y,angle,w*(temple?.34:.27))
   else home(hx,hz,w*.50,w*.24,w*.225,angle,y+.018,true)
   for(const side of [-1,1]){
    const [sx,sz]=at(side*w*.477,v)
    box(sx,sz,y+.027,.14,.67,d/3,temple?0xca843d:0xe3d5b9,angle)
    box(sx,sz,y+.056,.21,.105,d/3,0x42464a,angle)
    const [u,t]=at(side*w*.362,v+d*.03)
    if(i===1||i===0)home(u,t,d*.29,w*.18,w*.17,angle+PI/2,y+.012,true)
    else tree(u,t,w*.18,y)
   }
   for(let j=0;j<4;j++){
    const [a,b]=at(0,v+d*(.029+.014*j))
    box(a,b,y+.008-j*.002,w*.19,.22,.21,0xd7cdc1,angle)
   }
  }
  for(const side of [-1,1]){
   const [a,b]=at(side*w*.31,d*.45)
   box(a,b,entry+.04,w*.34,.97,.16,temple?0xc3863d:0xf1dfc9,angle)
   box(a,b,entry+.082,w*.35,.14,.28,0x4c4947,angle)
  }
  for(let j=0;j<7;j++){
   const [a,b]=at(0,d/2+.065+j*.13)
   const top=T.MathUtils.lerp(entry,base(a,b),j/7)+.002
   box(a,b,top-.049,w*.24,1.2,.145,0xb7aa94,angle)
  }
  if(hill||name==='开福寺'){
   const old=seed
   for(const side of [-1,1])for(let i=0;i<22;i++){
    const [a,b]=at(side*(w*.5+.52+rand()*2.2),d*(rand()-.5)*1.32)
    tree(a,b,.8+rand()*1.45)
   }
   seed=old
  }
  group.userData[name]=[x,z]
 }
 court('巡抚署',582,531,10.6,17)
 court('布政使司署',597.7,585,8.4,7.3)
 court('按察使司署',576.4,614.9,6.1,9.5)
 court('开福寺',586,448,10.5,15,0,true)
 court('岳麓书院',453,625,8,12,PI/2)
 court('麓山寺',433,623,6.4,9,PI/2,true)
 const tx=601,tz=615.5,ty=base(tx,tz)+.17
 reserves.push([tx,tz,4.7,5.4])
 box(tx,tz,ty-.10,6.3,2.65,4.3,0x897864,.585)
 hall(tx,tz,5.9,ty,.585,2.95);hall(tx,tz,4.36,ty+.187,.585,2.2)
 for(const i of [-1,1])hall(tx+.83*i,tz-1.28*i,2.65,ty,2.15,1.33)
 const market=(x,z,yaw,w=2.3)=>{
  draw('Market',x,z,base(x,z)+.006,w/6.66,w/6.66,w/6.66,yaw,0xffe6c6)
  shade(x,z,w,w*.55,yaw)
 }
 // Shop fronts and side alleys of Taiping Street. Leave gaps along the crossing streets.
 reserves.push([566,581,7.6,11.4])
 for(const side of [-1,1])for(const z of [571.57,575,579,583,586.45,590]){
  const mid=z<579?565+(z-570)*.083:565.7-(z-579)*.08
  const x=mid+side*2.7
  home(x,z,2.48,1.94,1.5+rand()*.41,-side*PI/2)
  market(mid+side*1.25,z,-side*PI/2,1.51)
  for(const a of [-.88,.88])draw('Lamp',mid+side*1.73,z+a,base(x,z)+.077,.108,.16,.108,0,0xdf3821)
  if(side>0)home(571,z+.09,2.36,2,1.23,PI/2)
 }
 for(const x of [560,562.6,567.7,570.4])market(x,593.9,0,2.16)
 reserves.push([566,594,7,1.45])
 function inside(x,z){
  let ok=false
  for(let i=0;i<ring.length;i++){
   const [u,v]=ring[i],[a,b]=ring[(i+1)%ring.length]
   if((v>z)!==(b>z)&&x<u+(a-u)*(z-v)/(b-v))ok=!ok
  }
  return ok
 }
 function valid(x,z,w,d){
  if(reserves.some(([u,v,a,b])=>Math.abs(u-x)<a+w/2&&Math.abs(v-z)<b+d/2))return false
  for(const i of [-1,1])for(const j of [-1,1])if(!inside(x+i*(w*.5+1.15),z+j*(d*.5+1.15)))return false
  for(const [a,b,c,e,r] of roads){
   const u=c-a,v=e-b,t=T.MathUtils.clamp(((x-a)*u+(z-b)*v)/(u*u+v*v),0,1)
   if(Math.hypot(x-a-u*t,z-b-v*t)<r+Math.hypot(w*.5,d*.5)*.81)return false
  }
  return true
 }
 const placed=[]
 function fits(x,z,w,d){return valid(x,z,w,d)&&!placed.some(([u,v,a,b])=>Math.abs(u-x)<(a+w)*.5+.13&&Math.abs(v-z)<(b+d)*.5+.13)}
 for(let i=0;i<5400;i++){
  const x=557+rand()*49,z=511+rand()*111
  if(i<260&&fits(x,z,3.8,3.66)){
   draw('Homes',x,z,base(x,z),1,1.07,1,0,0xb6b8bf);shade(x,z,3.5,3.3);placed.push([x,z,3.8,3.66])
  }else{
   const angle=rand()>.5?0:PI/2,w=1.81+rand()*1.34,d=1.36+rand()*.71,u=angle?d:w,v=angle?w:d
   if(fits(x,z,u,v)){home(x,z,w,d,1+rand()*.59,angle+(rand()-.5)*.085);placed.push([x,z,u,v])}
  }
 }
 for(let i=0;i<1650;i++){
  const x=557+rand()*49,z=511+rand()*111
  if(fits(x,z,.83,.83)){tree(x,z,.68+rand()*.9);placed.push([x,z,.82,.82])}
 }
 const surface=new T.CanvasTexture(canvas);surface.flipY=false;surface.colorSpace=T.SRGBColorSpace;surface.anisotropy=4
 const stats={}
 for(const [key,instances] of batches){
  const {g,vertex}=templates.get(key)
  const mat=new T.MeshLambertMaterial({vertexColors:vertex,side:T.DoubleSide})
  const obj=new T.InstancedMesh(g,mat,instances.length)
  obj.name=key;stats[key]=instances.length
  instances.forEach(([m,c],i)=>{obj.setMatrixAt(i,m);obj.setColorAt(i,c)})
  obj.castShadow=true;obj.receiveShadow=true
  group.add(obj)
 }
 group.userData.stats=stats
 return {group,surface,base}
}
