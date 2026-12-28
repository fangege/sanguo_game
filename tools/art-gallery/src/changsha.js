import {cityGate} from './city-gates.js'
import {clearWay} from './ferry.js'
import {lots,reserve,countryside,countryVisits} from './countryside.js'
import * as T from 'three'
import {streetField,onTrail} from './paving.js'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'

// Grid of the original survey. Each cell represents about 27 m. North is -Z.
const cs=i=>'CS-'+String(i).padStart(3,'0')
export const cityAssets=['CITY-001','CITY-002','CITY-003',...Array.from({length:122},(_,i)=>i+1).filter(i=>!reserve.has(i)).map(cs)]
export const world=([x,z])=>new T.Vector3((x-576)*.08182,0,(z-540)*.08312)
const PI=Math.PI
export const visits=[
 ['太平街',565.45,580.6,-.23,.56,.78,.062],
 ['巡抚署',582,531,-.53,.95,1.11,.12],
 ['岳麓书院',453,625,1.65,1.18,.74,.12],
 ['麓山寺',433,623,1.26,.98,-.56,.105],
 ['开福寺',586,448,-.72,1.08,1.65,.13],
 ['天心阁',600.9,615.5,1.37,.97,1.48,.29],
 ['湘江码头',553.6,570.6,-1.03,.62,.48,.06],
 ['茶楼街口',566.9,578.92,-.136,.122,.355,.072],
 ['街巷路口',577.3,570.4,.022,1.022,.939,.03],
 ['钉铁铺',563.02,575,.285,.079,.061,.055],
 ['临街饭庄',562.65,586.45,.31,.078,-.097,.057],
 ['卸粮埠',550.62,567.04,-.388,.245,.288,.052],
 ['湘江帆影',546.6,571.4,-.967,.588,.734,.09],
 ['百眼药堂',567.52,586.46,-.291,.075,.103,.057],
 ...countryVisits
]
// Bucket terrain triangles by position. The city shares the actual GLB surface.
export function sampler(terrain){
 const p=terrain.attributes.position,ix=terrain.index.array,bins=new Map()
 const key=(x,z)=>x*1024+z
 for(let i=0;i<ix.length;i+=3){
  const a=ix[i],b=ix[i+1],c=ix[i+2]
  const x=p.getX(a)*3,y=p.getX(b)*3,u=p.getX(c)*3,z=p.getZ(a)*3,w=p.getZ(b)*3,v=p.getZ(c)*3
  for(let m=Math.floor(Math.min(x,y,u));m<=Math.max(x,y,u);m++)
   for(let n=Math.floor(Math.min(z,w,v));n<=Math.max(z,w,v);n++){
    const k=key(m,n)
    if(!bins.has(k))bins.set(k,[])
    bins.get(k).push(i)
   }
 }
 // Cameras can extend past the rim. Sample the nearest surveyed edge.
 return point=>{
  const x=T.MathUtils.clamp(point.x,-575.8*.08182,575.8*.08182)
  const z=T.MathUtils.clamp(point.z,-539.8*.08312,539.8*.08312)
  for(const i of bins.get(key(Math.floor(x*3),Math.floor(z*3)))||[]){
   const a=ix[i],b=ix[i+1],c=ix[i+2],u=p.getX(a),v=p.getZ(a)
   const dx=p.getX(b)-u,dz=p.getZ(b)-v,ex=p.getX(c)-u,ez=p.getZ(c)-v
   const det=dx*ez-ex*dz
   if(!det)continue
   const m=((x-u)*ez-(z-v)*ex)/det,n=((z-v)*dx-(x-u)*dz)/det
   if(m>=-1e-7&&n>=-1e-7&&m+n<=1.0000001)return p.getY(a)*(1-m-n)+p.getY(b)*m+p.getY(c)*n
  }
  throw Error('地表缺失 '+[x,z])
 }
}
export function clearSite(x,z){
 const u=x/.08182+576,v=z/.08312+540
 return onTrail(u,v)||clearWay(u,v)||lots.some(([x,z,a,b])=>Math.abs(u-x)<a+2.7&&v>z-b-1.6&&v<z+b+10)||((u-586)**2/145+(v-448)**2/215<1)||
  (v>453&&v<510&&Math.abs(u-(585-(v-454)*.176))<5.4)||
  (u>425&&u<471&&v>612&&v<636&&Math.abs(v-624)<(u<461?9:5))
}
// Bench the hillside sites and rural lots only in the built-up view. Contours use surveyY.
export function terraces(survey,height){
 const ground=survey.clone(),p=ground.attributes.position
 const sites=[[453,625,6,4],[433,623,4.5,3.2]].map(([x,z,a,b])=>[x,z,a,b,height(world([x,z]))])
 const pads=lots.map(([x,z,a,b])=>[x,z,a,b,height(world([x,z]))])
 const original=new Float32Array(p.count)
 for(let i=0;i<p.count;i++){
  const u=p.getX(i)/.08182+576,v=p.getZ(i)/.08312+540
  original[i]=p.getY(i)
  for(const [x,z,a,b,y] of pads){
   const edge=Math.max(Math.abs(u-x)-a,Math.abs(v-z)-b)
   if(edge<3.6&&original[i]>.014)p.setY(i,T.MathUtils.lerp(y,original[i],T.MathUtils.smoothstep(edge,.45,3.6)))
  }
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
 // The very same GLBs as the gallery cards, combined for one draw call per type.
 for(let index=3;index<cityAssets.length;index++){
  const i=Number(cityAssets[index].slice(3))
  const meshes=parts[index].children.map(n=>n.geometry)
  const g=mergeGeometries(meshes)
  if(!g)throw Error('无法组合 '+cs(i))
  // The trade series shares native units, with explicit foot and waterline origins.
  if(i>=13){source(cs(i),g);continue}
  g.computeBoundingBox()
  const size=g.boundingBox.getSize(new T.Vector3()),center=g.boundingBox.getCenter(new T.Vector3())
  g.translate(-center.x,-g.boundingBox.min.y,-center.z)
  g.scale(1/size.x,1/size.y,1/size.z)
  source(cs(i),g)
 }
 const pavilion=parts[0].children[2].geometry.clone().translate(0,-4,0)
 // Remove the military pennants for civil buildings.
 // The last 408 triangles are the paired flags in CITY-001.
 if(pavilion.index.count!==103152)throw Error('城门顶楼结构已变更')
 pavilion.setIndex(new T.BufferAttribute(pavilion.index.array.slice(0,101928),1))
 source('Hall',pavilion)
 source('Stone',new T.BoxGeometry(),false)
 source('Leaves',new T.DodecahedronGeometry(1,0),false)
 source('Lamp',new T.SphereGeometry(1,7,5),false)
 let yard=false
 const draw=(name,x,z,y,w,h,d,yaw=0,color=0xffffff)=>{
  const point=world([x,z]);point.y=y
  const mat=new T.Matrix4().makeRotationY(yaw).scale(new T.Vector3(w*.08182,h*.082,d*.08312)).setPosition(point)
  batches.get(name).push([mat,new T.Color(color),yard])
 }
 const box=(x,z,y,w,h,d,c,rot=0)=>draw('Stone',x,z,y,w,h,d,rot,c)
 const trade=(id,x,z,yaw,scale=.35,y=base(x,z)+.001)=>draw(cs(id),x,z,y,scale,scale,scale,yaw)
 const canvas=document.createElement('canvas');canvas.width=canvas.height=2048
 const ctx=canvas.getContext('2d')
 ctx.scale(2048/224,2048/224);ctx.translate(-400,-432)
 const paint=(x,z,w,d,c,r=0)=>{
  ctx.save();ctx.translate(x,z);ctx.rotate(-r);ctx.fillStyle=c;ctx.fillRect(-w/2,-d/2,w,d);ctx.restore()
 }
 function line(ps,w,color){
  ctx.beginPath();for(const [x,z] of ps)ctx.lineTo(x,z)
  ctx.strokeStyle=color;ctx.lineWidth=w;ctx.lineCap='butt';ctx.lineJoin='round';ctx.stroke()
 }
 ctx.beginPath();for(const [x,z] of ring)ctx.lineTo(x,z)
 ctx.closePath();ctx.fillStyle='#a99574ef';ctx.fill()
 const roads=[],reserves=[],lines=[],plots=[]
 function road(ps,w=1.05,kind='street'){
  if(kind==='path'){
   // The mountain walks and the outer temple track fade into the turf.
   line(ps,w*1.41,'#b19b745d');line(ps,w*.89,'#ceb58b99')
   return
  }
  for(let i=1;i<ps.length;i++)roads.push([...ps[i-1],...ps[i],w/2])
  lines.push({ps,w})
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
 const taiping=[[565,570],[565.7,578],[565,585],[565,592]]
 road(taiping,1.54,'stone')
 // The market forecourt extends under the stalls without moving any lots.
 lines.push({ps:taiping,w:2.94})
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
 // Districts, courtyards, masonry and timber facades. Measurements below are in grid cells.
 function shade(x,z,w,d,r=0){
  // Soft contact darkening anchors each foundation without a hard decal.
  for(const [f,c] of [[1.14,'#48392b19'],[1.02,'#48362836'],[.91,'#30241e64']])paint(x,z,w*f,d*f,c,r)
 }
 // Preserve the exact silhouettes and random stream of the aerial model.
 const trees=[],trunks=new Set(),crowns=new Set()
 function markTree(x,z,y,size,lobes,pine=false){
  if(yard||Math.abs(x-752)<3.15&&z>495.75&&z<505.21)return
  trees.push({x,z,y,size,pine})
  trunks.add(batches.get('Stone').length)
  const start=batches.get('Leaves').length
  for(let i=0;i<lobes;i++)crowns.add(start+i)
 }
 function tree(x,z,s=1,y=base(x,z)){
  markTree(x,z,y,s,4)
  for(let j=0;j<4;j++){
   ctx.beginPath();ctx.arc(x,z,s*(.42+.145*j),0,2*PI)
   ctx.fillStyle='#38491c39';ctx.fill()
  }
  box(x,z,y+.035*s,.105*s,1.05*s,.105*s,0x68422c)
  const tint=[0x577535,0x74943c,0x395f39,0x447731,0x8b9b42,0x879c49][Math.floor(rand()*6)]
  for(let j=0;j<4;j++)draw('Leaves',x+(rand()-.5)*s*.63,z+(rand()-.5)*s*.63,y+(.065+rand()*.04)*s,s*.45,s*(.42+.45*rand()),s*.46,rand()*3,tint)
 }
 function home(x,z,w,d,h,angle=0,y=base(x,z),special=false){
  if(!special)plots.push([x,z,w,d,angle])
  shade(x,z,w,d,angle)
  const col=special?0xfff8ec:[0xe2dacc,0xfffcf8,0xc8d3df,0xe9c9b5,0xf2eed9][Math.floor(rand()*5)]
  box(x,z,y-.016,w*.81,.43,d*.74,0x897864,angle)
  draw(cs(1),x,z,y,w,h,d,angle,col)
 }
 function hall(x,z,w,y,r=0,h=w*.55){
  shade(x,z,w,w*.6,r)
  box(x,z,y-.008,w*.94,.34,w*.6,0xb7a58b,r)
  box(x,z,y+.008,w*.89,.12,w*.55,0xd1bb93,r)
  draw('Hall',x,z,y+.01,w/8.35,h/5.16,w/8.2,r)
 }
 function court(name,x,z,w,d,angle=0,temple=false){
  const portal=cityGate(name)
  yard=['巡抚署','开福寺','岳麓书院'].includes(name)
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
   if(i===0&&name.endsWith('署'))draw(cs(12),hx,hz,y+.004,w*.65,w*.335,Math.min(w*.49,d*.34),angle)
   else if(i<2)hall(hx,hz,w*(i===0?.61:.52),y,angle,w*(temple?.34:.27))
   else if(!portal)home(hx,hz,w*.50,w*.24,w*.225,angle,y+.018,true)
   for(const side of [-1,1]){
    const [sx,sz]=at(side*w*.477,v)
    box(sx,sz,y+.027,.14,.67,d/3,temple?0xca843d:0xe3d5b9,angle)
    box(sx,sz,y+.056,.21,.105,d/3,0x42464a,angle)
    const [u,t]=at(side*w*.362,v+d*.03)
    if(i===1||i===0)home(u,t,d*.29,w*.18,w*.17,angle+PI/2,y+.012,true)
    else if(!portal)tree(u,t,w*.18,y)
    else tree(...at(side*w*.38,d*.213),w*.125,y)
   }
   if(!portal||i<2)for(let j=0;j<4;j++){
    const [a,b]=at(0,v+d*(.029+.014*j))
    box(a,b,y+.008-j*.002,w*.19,.22,.21,0xd7cdc1,angle)
   }
  }
  if(portal){
   const atGate=world(at(0,d/2-.15))
   atGate.y=entry
   portal.position.copy(atGate);portal.rotation.y=angle
   group.add(portal)
  }else for(const side of [-1,1]){
   const [a,b]=at(side*w*.31,d*.45)
   box(a,b,entry+.04,w*.34,.97,.16,temple?0xc3863d:0xf1dfc9,angle)
   box(a,b,entry+.082,w*.35,.14,.28,0x4c4947,angle)
  }
  for(let j=0;j<7;j++){
   const [a,b]=at(0,d/2+.065+j*.13)
   const top=T.MathUtils.lerp(entry,base(a,b),j/7)+.002
   if(name==='麓山寺'){
    // Broad treads below all three arches, clear of the summit trail.
    box(a,b,top-.049,w*.82,1.2,.145,0x988f80,angle)
    for(const s of [-1,1])box(a,b+s*w*.414,top-.039,.095,1.24,.145,0xb3ad9d,angle)
   }else box(a,b,top-.049,w*.24,1.2,.145,0xb7aa94,angle)
  }
  if(hill||name==='开福寺'){
   const old=seed
   for(const side of [-1,1])for(let i=0;i<22;i++){
    const [a,b]=at(side*(w*.5+.52+rand()*2.2),d*(rand()-.5)*1.32)
    tree(a,b,.8+rand()*1.45)
   }
   seed=old
  }
  yard=false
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
 // Taiping Street. The offset of each frontage follows the bend of the stone street.
 const shop=(id,x,z,angle,w,d,h)=>{
  const y=base(x,z)
  box(x,z,y-.014,w*.86,.395,d*.785,0x827668,angle)
  shade(x,z,w,d,angle)
  draw(cs(id),x,z,y+.001,w,h,d,angle)
 }
 const stall=(id,x,z,yaw,w)=>{
  draw(cs(id),x,z,base(x,z)+.002,w,w*.72,w*.79,yaw)
  shade(x,z,w,w*.62,yaw)
 }
 reserves.push([566,581,7.6,11.4])
 const axis=z=>z<578?565+(z-570)*.083:565.7-Math.min(7,z-578)*.095
 const shops=[[4,14,3,5,13,9],[3,4,5,6,15,5]]
 for(const side of [-1,1])for(const [i,z] of [571.57,575,579,583,586.45,590].entries()){
  const mid=axis(z),angle=-side*PI/2+(z<578?.08:-.088)
  const id=shops[side<0?0:1][i],w=[2.6,3.03,3.31,3.37,2.77,2.75][i],tall=id===5||id===6
  const x=mid+side*(2.88+(i%2)*.1)
  if(id>=13){
   const k=w/8.91,y=.002+Math.max(...[-1,0,1].flatMap(a=>[-1,0,1].map(b=>base(x+a*k*2.52,z+b*k*4))))
   box(x,z,y-.025,w*.91,.61,5.25*k,0x897863,angle)
   const pavement=(d,l,h,col)=>box(x+d*k*Math.sin(angle),z+d*k*Math.cos(angle),y+.082*k*h-.012,w*.915,.3,l*k,col,angle)
   pavement(2.78,.53,.065,0xb7aa92)
   pavement(3.21,.34,-.04,0xa59884)
   pavement(3.53,.32,-.139,0x8b7b68)
   // Take up the difference in street grade with a flight of cut stone steps.
   if(id===15){
    const fx=Math.sin(angle),fz=Math.cos(angle)
    const drop=y-.139*k*.082-base(x+fx*5.12*k,z+fz*5.12*k)
    const n=Math.max(2,Math.min(7,Math.ceil(drop/(k*.082*.17))))
    for(let j=0;j<n;j++){
     const d=(3.69+1.57*(j+.5)/n)*k
     const h=y-.139*k*.082-drop*(j+1)/(n+1)
     for(let i=-1;i<=1;i++){
      const side=i*1.171*k
      box(x+d*fx+side*fz,z+d*fz-side*fx,h-.014,1.159*k,.341,1.57*k/n+.008,
       [0xa29682,0xb8ac96,0xab9d85][(i+j+1)%3],angle)
     }
    }
   }
   shade(x,z,w,5.6*k,angle)
   trade(id,x,z,angle,k,y)
   // Coordinates relative to the shop floor. The hammer and tongs meet the anvil.
   const worker=(role,u,v)=>trade(role,x+k*(u*Math.cos(angle)+v*Math.sin(angle)),z+k*(v*Math.cos(angle)-u*Math.sin(angle)),angle,k,y+.18*k*.082)
   if(id===14){
    worker(18,-.21,1.14)
    // Reflected ember light is confined to the hearth.
    const ember=new T.PointLight(0xff893e,.004,.094,1.22)
    ember.position.copy(world([x+k*(-2.51*Math.cos(angle)+.99*Math.sin(angle)),z+k*(.99*Math.cos(angle)+2.51*Math.sin(angle))]))
    ember.position.y=y+1.56*k*.082
    group.add(ember)
   }
   if(id===13)worker(19,0,1.65)
  }else shop(id,x,z,angle,w,2.76,tall?2.54:1.75)
  const vz=z+side*.69
  if(id===3||id===5)trade(i%2?16:17,axis(vz)+side*1.195,vz,angle,.303)
  else if(id<13)stall((i+(side>0?1:0))%3===0?8:7,axis(vz)+side*1.14,vz,angle,1.04)
  if(side>0)home(571,z+.09,2.46,2,1.38,PI/2)
  else if(i>1)home(559.82,z,2.34,1.64,1.27,-PI/2)
 }
 for(const [i,x] of [560,562.6,567.7,570.4].entries())stall(i%2?7:8,x,594,PI,1.88)
 trade(16,565.23,594.05,PI,.392)
 trade(17,572.58,594.73,PI,.36)
 trade(22,565.99,582.72,.123,.325)
 trade(22,564.68,588.19,PI-.16,.326)
 trade(27,566.05,572.18,3,.342)
 trade(20,565.16,571.94,.26,.327)
 trade(19,564.96,586.71,1.48,.346)
 trade(22,568.79,592.11,1.57,.32)
 reserves.push([566,594,7,1.45])
 // Quays step down to the zero-height water surface by Yibu Gate.
 road([[557.2,570.4],[553.1,570.4]],1.48,'stone')
 road([[554.25,566],[554.15,575]],.84,'stone')
 for(const [i,z] of [566.9,574.03].entries()){
  const x=554.61,y=base(x,z)+.007
  box(x,z,y-.055,3.41,1.34,2.63,0x847869,-PI/2)
  // Courses of masonry facing the river, with a central flight to each store.
  for(let j=0;j<4;j++)for(const r of [-1,1])for(let q=0;q<2;q++)
   box(x-1.348,z+r*(.9+q*.541),y-.012-j*.022,.095,.254,.529,[0x94897a,0x978978,0xa59884][(j+q)%3])
  for(let j=0;j<7;j++)box(x-1.421-.153*j,z,y-.059-j*.012,.16,1.43,1.34,0xb1a48f)
  draw(cs(9),x,z,y,3.71,1.77,2.6,-PI/2)
  shade(x,z,3.72,2.6,-PI/2)
  draw(cs(11),547.53-i*.88,z+(i?4.85:-5.22),-.022,4.22,.95,1.31,PI*.5+i*.12)
 }
 draw(cs(10),551.76,570.4,-.01,4.39,1.07,3.37,-PI/2)
 draw(cs(11),544.62,569.54,-.018,3.98,.93,1.23,.94)
 // Grain shifts from the boat across the timber stage to the shore.
 const deck=.047,landing=567.24
 trade(26,550.69,landing,0,.369,deck-.881*.082*.369)
 trade(23,549.07,566.41,-PI/2,.407,0)
 const plankHeight=.029
 for(let j=0;j<10;j++)
  box(549.396+.047*j,landing,plankHeight+.00197*j,.062,.032,.448,0x996c42)
 trade(20,549.626,landing,PI/2,.316,.0404)
 trade(20,550.43,landing,PI/2,.332,deck)
 trade(20,551.28,landing+.079,PI/2+.24,.322,deck)
 trade(27,552.17,568.06,-.12,.312,deck)
 trade(20,554.315,569.69,1.51,.319)
 trade(24,549.19,574.12,-PI/2,.412,0)
 trade(21,549.19,575.154,-1.34,.377,.0273)
 trade(26,550.737,574.17,0,.35,deck-.881*.082*.35)
 trade(22,551.075,574.17,-PI/2,.32,deck)
 trade(25,541.279,573.5,2.38,.533,0)
 trade(25,544.42,558.62,-1.074,.427,0)
 trade(24,544.62,580.7,-1.86,.382,0)
 trade(21,544.36,581.626,-1.61,.341,.025)
 trade(23,548.24,582.97,1.72,.36,0)
 for(const edge of [-1,1]){
  for(let k=0;k<8;k++){
   const z=570.4+edge*(2.44+.56*k)
   box(552.15,z,-.006,1.15,1.11,.57,0x857a66)
   box(552.15,z,.042,1.22,.11,.548,0xb5aa94)
   if(k%2===1)box(551.72,z,.075,.14,1.01,.14,0x97846b)
  }
  // Tie the landing to the stair with stone curbs and timber fenders.
  for(let j=0;j<7;j++){
   const z=570.4+edge*(2.43+j*.598)
   box(551.56,z,.026,.13,.61,.574,0x826b52)
   if(j===0||j===6)box(551.485,z,.028,.14,.95,.134,0x683f25)
  }
  draw(cs(7),552.29,570.4+edge*5.04,.047,.98,.71,.74,-PI/2)
 }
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
   plots.push([x,z,3.48,3.53,0]);draw(cs(2),x,z,base(x,z),3.48,1.87,3.53,0);shade(x,z,3.5,3.3);placed.push([x,z,3.8,3.66])
  }else{
   const angle=rand()>.5?0:PI/2,w=1.81+rand()*1.34,d=1.36+rand()*.71,u=angle?d:w,v=angle?w:d
   if(fits(x,z,u,v)){home(x,z,w,d,1+rand()*.59,angle+(rand()-.5)*.085);placed.push([x,z,u,v])}
  }
 }
 for(let i=0;i<1650;i++){
  const x=557+rand()*49,z=511+rand()*111
  if(fits(x,z,.83,.83)){tree(x,z,.68+rand()*.9);placed.push([x,z,.82,.82])}
 }
 // Small silhouettes give the market scale. Sleeve and hem colors vary by household.
 const lathe=(key,profile)=>source(key,new T.LatheGeometry(profile.map(p=>new T.Vector2(...p)),10),false)
 lathe('Coat',[[.04,0],[.1,.08],[.09,.27],[.12,.36],[.05,.41]])
 lathe('Gown',[[.143,0],[.093,.28],[.087,.37]])
 lathe('Sleeves',[[.048,0],[.068,.022],[.044,.238]])
 lathe('Straw',[[.002,0],[.168,.007],[.159,.027],[.032,.128],[0,.128]])
 function walker(x,z,r,s,cap){
  const y=base(x,z)+.001,cloth=[0x963c2b,0x535e5f,0x3c5961,0xbb8351,0x817462,0x7b6359,0x43576c,0x897f69][Math.floor(rand()*8)]
  const at=(u,v)=>[x+s*(u*Math.cos(r)+v*Math.sin(r)),z+s*(v*Math.cos(r)-u*Math.sin(r))]
  const item=(k,u,v,h,w,d,col)=>draw(k,...at(u,v),y+h*s*.082,w*s,d*s,w*s,r,col)
  for(const a of [-1,1]){
   item('Lamp',.057*a,.057*a,.045,.054,.054,0x302a25)
   item('Sleeves',.119*a,.035,.43,1,1,cloth)
   item('Lamp',.118*a,.058,.427,.036,.053,0xcc986c)
  }
  item('Gown',0,0,.063,1,1,cloth)
  item('Coat',0,0,.28,1,1,cloth)
  item('Lamp',0,0,.427,.105,.034,0x493328)
  item('Lamp',0,0,.74,.092,.116,0xc7956c)
  item('Lamp',0,-.021,.786,.103,.08,0x342b28)
  item('Lamp',0,.088,.735,.019,.023,0xc7956c)
  for(const a of [-1,1])item('Lamp',.036*a,.085,.758,.008,.009,0x302a25)
  if(cap)item('Straw',0,0,.812,1.26,1,0xc79551)
  else item('Lamp',0,-.021,.875,.047,.045,0x2d241d)
  shade(x,z,s*.32,s*.22,r)
 }
 for(let i=0;i<32;i++){
  const z=570.65+i*.65+(rand()-.5)*.51,side=rand()<.52?-1:1
  const x=axis(z)+side*(.08+rand()*.47),a=(i%3?i%2*PI:side*PI/2)+(rand()-.5)*.91,s=.54+.15*rand(),hat=rand()<.36
  // Leave room for shoulder poles and the server's tray.
  if([[565.99,582.72],[564.68,588.19],[565.16,571.94],[565.15,586.71]].some(([u,v])=>Math.abs(x-u)<.53&&Math.abs(z-v)<.39)){rand();continue}
  walker(x,z,a,s,hat)
 }
 for(let i=0;i<9;i++)walker(560+i*1.47,592.71+rand()*.47,i%2?1.67:4.71,.59,i%3===1)
 for(const x of [553.95,554.36,554.83,555.31,555.77])walker(x,570.53+(rand()-.5)*.96,PI*.48,.6,rand()<.5)
 // Keep the historic parcel generation above stable. Fit the final stone
 // courses between the inn and the shopfronts after placing the buildings.
 for(const {ps} of lines){
  if(ps.some(([x,z])=>x===558&&z===588)){
   ps.splice(-2,2,[573,587.65],[566,588.44],[565,588],[558.42,588])
  }
  if(ps[0][0]===559&&ps[0][1]===572.3)ps.splice(0,2,[559,572.57],[565.5,573.27])
  if(ps[0][0]===557&&ps[0][1]===607)ps[0]=[557.77,607.05]
  if(ps.at(-1)[0]===605&&ps.at(-1)[1]===608)ps[ps.length-1]=[604.9,607.99]
  if(ps[0][0]===557&&ps[0][1]===599)ps[0]=[558.58,599.2]
  if(ps[0][0]===579&&ps[0][1]===613)ps[0]=[579.54,613.04]
  if(ps[0][0]===554.25)ps.splice(0,2,[554.22,568.53],[554.18,572.36])
 }
 roads.length=0
 for(const {ps,w} of lines)if(w!==2.94)for(let i=1;i<ps.length;i++)roads.push([...ps[i-1],...ps[i],w/2])
 const paving=streetField(lines,plots)
 // Small clumps and loose cobbles along unoccupied verges. Use a separate
 // sequence so the pre-existing model placements stay stable.
 seed=17331
 const occupied=[...placed,...reserves.map(([x,z,a,b])=>[x,z,a*2,b*2])]
 for(const [x,z,u,v,radius] of roads){
  const len=Math.hypot(u-x,v-z),dx=(u-x)/len,dz=(v-z)/len
  for(let t=.39;t<len;t+=.28+rand()*.63){
   const side=rand()<.5?1:-1,offset=(radius+.18+rand()*.41)*side
   const a=x+t*dx-dz*offset,b=z+t*dz+dx*offset
   if(a<558||a>604||b<513||b>621||!inside(a,b)||paving.clearance(a,b)<.14)continue
   if(occupied.some(([cx,cz,w,d])=>Math.abs(a-cx)<w*.5+.09&&Math.abs(b-cz)<d*.5+.09))continue
   const rock=rand()<.24,scale=.043+.098*rand()
   const tint=rock?[0x998e7c,0x928674,0xab9f86]:[0x798243,0x647334,0x657940,0x96a657,0x8c903f]
   for(let j=0;j<5;j++){
    const sx=a+(rand()-.5)*scale*2.7,sz=b+(rand()-.5)*scale*2.7,s=scale*(.44+rand()*.76)
    const col=tint[Math.floor(rand()*tint.length)]
    draw('Leaves',sx,sz,base(sx,sz)+s*.012,s,rock?s*.43:s*(.58+rand()*.99),s*.8,rand()*3,col)
   }
  }
 }
 const surface=new T.CanvasTexture(canvas);surface.flipY=false;surface.colorSpace=T.SRGBColorSpace;surface.anisotropy=4
 countryside({trade,base,box,draw,cs,rand,markTree})
 // A rough, partly collapsed opening low in the turf between the two mounds.
 // The dark throat is an opaque portal. The city terrain remains intact.
 {
  const geo=new T.BufferGeometry(),pts=[],colors=[],index=[],n=30
  const rings=[[.001,.001,-.82,.04,0x080606],[.33,.21,-.32,.12,0x100c08],[.5,.38,.12,.23,0x322014],[.55,.43,.23,.23,0x805735],[.72,.52,.15,.24,0xa87c4d],[.86,.64,-.13,.19,0x697135],[1.34,.79,-.65,.09,0x788343],[2.21,.9,-1.61,-.08,0x6a7738],[2.28,1.1,-2.23,-1.25,0x637038]]
  rings.forEach(([rx,ry,d,h,tint],j)=>{
   for(let i=0;i<n;i++){
    const a=2*Math.PI*i/n,s=Math.sin(a),r=1+.067*Math.sin(5*a+.52*j)+.038*Math.cos(a*9)
    const x=rx*r*Math.cos(a),y=h+ry*r*s,z=d+.024*Math.sin(7*a+j)
    pts.push(x*.08182,y*.082,z*.08312)
    colors.push(...new T.Color(tint).multiplyScalar(.94+.12*Math.cos(11*a+j)))
    if(j){
     const b=j*n+i,c=j*n+(i+1)%n
     index.push(b-n,b,c,c,c-n,b-n)
    }
   }
  })
  geo.setAttribute('position',new T.Float32BufferAttribute(pts,3))
  geo.setAttribute('color',new T.Float32BufferAttribute(colors,3))
  geo.setIndex(index);geo.computeVertexNormals()
  const hole=new T.Mesh(geo,new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide}))
  hole.position.copy(world([752,503.69]));hole.position.y=base(752,503.69)
  hole.name='马王堆 · 盗洞';hole.castShadow=hole.receiveShadow=true;group.add(hole)
  for(let i=0;i<26;i++){
   const x=752+Math.sin(i*5.5)*(.61+.036*i),z=504.06+.39*Math.sin(i*3.3)
   const r=.058+.077*Math.abs(Math.sin(i*2))
   draw('Leaves',x,z,base(x,z)+.001,r*1.33,r*.82,r,i,[0x8d6946,0x785037,0x795d3b,0x614730][i%4])
  }
 }
 const stats={}
 for(const [key,instances] of batches){
  if(!instances.length)continue
  const {g,vertex}=templates.get(key)
  const mat=new T.MeshLambertMaterial({vertexColors:vertex,side:T.DoubleSide})
  const obj=new T.InstancedMesh(g,mat,instances.length)
  if(key==='Stone')obj.userData.trunks=trunks
  obj.name=key;stats[key]=instances.length
  obj.userData.yard=new Set()
  instances.forEach(([m,c,special],i)=>{
   obj.setMatrixAt(i,m);obj.setColorAt(i,c)
   if(special)obj.userData.yard.add(i)
  })
  obj.castShadow=true;obj.receiveShadow=true
  group.add(obj)
 }
 group.userData.stats=stats
 return {group,surface,base,paving,streets:roads,trees,crowns}
}
