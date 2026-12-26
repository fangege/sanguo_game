// All times are minutes after midnight. Route vertices use the same survey grid
// as changsha.js. Each landing uses a waterline berth, not a landmark's centre.
import * as T from 'three'
export const legs=[
 [[559.83,591.45],[559.45,591.63],[557.72,591.52]],
 [[557.72,591.52],[555.52,591.38],[554.91,594],[555.11,598.8],[554.85,602.13],[553.38,607.71],[553.73,611.4],[552.72,616],[552.77,621.3],[551.63,625.9],[551.28,629.97],[550.47,631.23]],
 [[498.45,631.23],[496.83,631.28],[495.86,630.37],[493.25,630.59],[491.4,630.12],[487.6,629.26],[484,628],[467,626],[461,625.31],[459.93,625]]
]
export const berths=[547.58,528.97,520.26,501.48]
export const crossings=[[berths[0],berths[1]],[berths[3],berths[2]]]
const Z=630.46, pierZ=631.23
const deck=.0226,passenger=-.859
const x=i=>berths[i]+passenger
const walkEnds=[[x(0),pierZ,deck],[x(1),pierZ,deck],[x(2),pierZ,deck],[x(3),pierZ,deck]]
const clamp=t=>Math.max(0,Math.min(1,t))
const mix=(a,b,t)=>a+(b-a)*t
export const stops=[
 [350,'学舍出门'],[354,'城门内等候'],[360,'开门出城'],[363,'德润门'],[380,'文津候渡'],[387,'走上栈桥'],[388,'登船'],[390,'东汊西行'],
 [398,'橘子洲换乘'],[405,'西汊西行'],[413,'道岸下船'],[416,'书院古道'],[450,'岳麓书院 · 晨读'],
 [540,'岳麓书院 · 听讲'],[700,'岳麓书院 · 用斋'],[780,'岳麓书院 · 习字'],
 [950,'离院返程'],[980,'道岸候渡'],[988,'登船'],[990,'西汊东行'],[998,'橘子洲换乘'],
 [1005,'东汊东行'],[1013,'文津下船'],[1016,'沿江回城'],[1038,'德润门'],[1042,'学舍门前'],[1070,'回到学舍']
]
export const stamp=m=>[Math.floor(m/60),Math.floor(m%60)].map(n=>String(n).padStart(2,'0')).join(':')
export const now=t=>stops.filter(([m])=>m<=t).at(-1)?.[1]||'学舍'
export function ferryX(i,t){
 const [a,b]=crossings[i]
 if(t<360||t>=1073)return a
 const p=(t-360)%30
 // Both boats reach opposite sides of the island together. Reverse by sculling.
 const u=clamp(p/8)-clamp((p-15)/8)
 return mix(a,b,u*u*(3-2*u))
}
export function clearWay(u,v){
 if(u>548&&u<557.1&&v>589&&v<635)return true
 if(v<621||v>636||u<455||u>532)return false
 if(u>497)return Math.abs(v-pierZ)<3.9
 const route=legs[2]
 return route.slice(1).some(([x,z],i)=>{
  const [a,b]=route[i],s=x-a,t=z-b,f=clamp(((u-a)*s+(v-b)*t)/(s*s+t*t))
  return Math.hypot(u-a-s*f,v-b-t*f)<3.45
 })
}
const point=(x,z,y)=>new T.Vector3((x-576)*.08182,y,(z-540)*.08312)
const foot=([a,b,c])=>point(a,b,c)
export function itinerary(base){
 // Resample against the graded exhibit surface. A wooden approach uses explicit Y.
 function line(plan,terrain=true){
  const grid=[]
  for(let i=1;i<plan.length;i++){
   const [a,b,h]=plan[i-1],[x,z,y]=plan[i],n=Math.ceil(Math.hypot(x-a,z-b)/.093)
   for(let j=i===1?0:1;j<=n;j++){
    const u=mix(a,x,j/n),v=mix(b,z,j/n)
    grid.push([u,v,terrain?base(u,v)+.0023:mix(h,y,j/n)])
   }
  }
  return grid
 }
 const home=line(legs[0]),bank=line(legs[1]),west=line(legs[2])
 const [e,a,b,w]=walkEnds
 const eastPier=line([bank.at(-1),e],false),westPier=line([w,west[0]],false)
 const island=line([a,[526.61,pierZ,deck],[525.29,pierZ,.052],[524,pierZ,.063],[522.6,pierZ,.025],b],false)
 const ramp=i=>[[...walkEnds[i]],[x(i),Z,deck]]
 const rev=arr=>arr.slice().reverse()
 const over=[[x(0),Z,deck],[x(1),Z,deck]],across=[[x(2),Z,deck],[x(3),Z,deck]]
 const tracks=[]
 function link(from,to,points,boat=-1){
  const v=points.map(foot),dist=[0]
  for(let i=1;i<v.length;i++)dist.push(dist.at(-1)+v[i-1].distanceTo(v[i]))
  const len=dist.at(-1)
  tracks.push({from,to,v,dist,len,boat})
 }
 const corner=home.findIndex(([,z])=>z>591.55)
 link(350,354,home.slice(0,corner+1));link(354,360,[home[corner],home[corner]]);link(360,363,home.slice(corner))
 link(363,380,bank);link(380,387,[bank.at(-1),bank.at(-1)]);link(387,388,eastPier);link(388,390,ramp(0))
 link(390,398,over,0);link(398,405,[...rev(ramp(1)),...island.slice(1),ramp(2)[1]])
 link(405,413,across,1);link(413,416,[...rev(ramp(3)),...westPier.slice(1)])
 link(416,450,west);link(450,950,[west.at(-1),west.at(-1)])
 link(950,980,rev(west));link(980,985,[west[0],west[0]])
 link(985,990,[...rev(westPier),ramp(3)[1]])
 link(990,998,rev(across),1);link(998,1005,[...rev(ramp(2)),...rev(island).slice(1),ramp(1)[1]])
 link(1005,1013,rev(over),0);link(1013,1016,[...rev(ramp(0)),...rev(eastPier).slice(1)])
 link(1016,1038,rev(bank));link(1038,1042,rev(home));link(1042,1070,[home[0],home[0]])
 function sample(t){
  const tr=tracks.find(o=>t<o.to)||tracks.at(-1)
  const {v,dist,len,boat}=tr,offset=clamp((t-tr.from)/(tr.to-tr.from))*len
  let i=1
  while(i<v.length-1&&dist[i]<offset)i++
  const p=v[i-1].clone().lerp(v[i],(offset-dist[i-1])/(dist[i]-dist[i-1]||1))
  const d=v[i].clone().sub(v[i-1])
  if(boat>=0)p.x=point(ferryX(boat,t)+passenger,Z,deck).x
  const yaw=len?Math.atan2(d.x,d.z):t>=1042?Math.PI/2:-Math.PI/2
  return {p,yaw,boat,offset,walking:len>0&&boat<0,activity:now(t)}
 }
 return {tracks,sample,roads:[home,bank,west],piers:[eastPier,island,westPier]}
}

export function scholar(){
 const root=new T.Group(),body=new T.Group(),limbs=[]
 root.name='CSN-001';root.add(body)
 const blue=0x1e5359,trim=0x93c6b7,ink=0x262831,paper=0xffe6ae,skin=0xe6a16c
 const tube=(a,b,h)=>new T.CylinderGeometry(a,b,h,14)
 function shape(holder,g,c,x,y,z){
  const o=new T.Mesh(g,new T.MeshLambertMaterial({color:c}))
  holder.add(o);o.position.set(x,y,z);o.castShadow=true;return o
 }
 const box=(h,x,y,z,w,a,d,c)=>shape(h,new T.BoxGeometry(w,a,d),c,x,y,z)
 const ball=(h,x,y,z,w,a,d,c)=>{const s=shape(h,new T.SphereGeometry(1,14,9),c,x,y,z);s.scale.set(w,a,d)}
 shape(body,tube(.178,.255,.455),blue,0,.795,0).scale.z=.723
 shape(body,tube(.209,.182,.384),blue,0,1.173,0).scale.z=.705
 shape(body,tube(.186,.202,.075),0x6d3925,0,.99,0).scale.z=.775
 shape(body,tube(.151,.204,.091),blue,0,1.384,0).scale.z=.73
 box(body,.007,1.254,.149,.042,.335,.021,paper).rotation.z=-.582
 box(body,-.066,1.321,.14,.037,.199,.023,trim).rotation.z=.624
 ball(body,0,1.548,0,.152,.19,.15,skin)
 ball(body,0,1.637,-.022,.162,.137,.16,ink)
 shape(body,tube(.128,.17,.124),ink,0,1.733,-.02)
 shape(body,tube(.166,.174,.035),trim,0,1.693,-.018)
 box(body,0,1.698,.155,.037,.039,.012,paper)
 box(body,0,1.161,-.232,.373,.488,.182,0x964e24)
 for(let i=0;i<4;i++)box(body,0,1.283+i*.054,-.24,.386,.034,.182,i%2?paper:0x98603b)
 shape(body,tube(.043,.043,.481),paper,0,1.512,-.23).rotation.z=Math.PI/2
 for(const s of [-1,1]){
  ball(body,s*.061,1.564,.138,.014,.011,.012,ink)
  box(body,s*.152,1.182,.096,.035,.43,.048,0xc3894e)
  const arm=new T.Group(),leg=new T.Group()
  body.add(arm);root.add(leg);limbs.push({s,arm,leg})
  arm.position.set(.211*s,1.318,0);arm.rotation.z=s*.124;leg.position.set(.103*s,.697,0)
  shape(arm,tube(.094,.112,.449),blue,0,-.181,0)
  shape(arm,tube(.114,.112,.038),trim,0,-.41,0)
  ball(arm,0,-.47,.026,.057,.083,.061,skin)
  shape(leg,tube(.099,.066,.57),0x3e4543,0,-.278,0)
  ball(leg,0,-.63,.045,.089,.065,.145,ink)
 }
 root.scale.setScalar(.03)
 return {root,pose(step){
  for(const {s,arm,leg} of limbs){
   leg.rotation.x=.446*s*step;arm.rotation.x=-.324*s*step-.079
   leg.position.y=.697-.059*step*step
  }
  body.position.y=.031*step*step;body.rotation.y=.059*step
 }}
}

export function approach(parts,path,base){
 // Surface ribbons share their centre samples with the walking track.
 const xyz=[],rgb=[],idx=[]
 function strip(pts,w,planks){
  const pos=i=>foot(pts[Math.max(0,Math.min(pts.length-1,i))])
  function vertex(p,c){
   xyz.push(...p.toArray());rgb.push(...c.toArray())
  }
  for(let i=0;i<pts.length;i++){
   const p=pos(i),d=pos(i+1).sub(pos(i-1)),n=new T.Vector3(-d.z,0,d.x).normalize()
   for(const k of [-1,-.77,0,.77,1]){
    const q=p.clone().addScaledVector(n,w*k)
    if(!planks&&k)q.y=base(q.x/.08182+576,q.z/.08312+540)+.002
    const c=new T.Color(planks?(Math.abs(k)===1?0x673b25:0xb27844):Math.abs(k)===1?0x898058:0xc2a675)
    c.multiplyScalar(.94+.092*Math.cos(i*(planks?2.36:.31)+k))
    vertex(q,c)
    if(i>0&&k>-1){
     let a=xyz.length/3-1;idx.push(a-6,a-5,a-1,a-1,a-5,a)
    }
   }
  }
 }
 for(const r of path.roads)strip(r,.032,false)
 for(const r of path.piers)strip(r,.034,true)
 const geo=new T.BufferGeometry()
 geo.setAttribute('position',new T.Float32BufferAttribute(xyz,3))
 geo.setAttribute('color',new T.Float32BufferAttribute(rgb,3));geo.setIndex(idx);geo.computeVertexNormals()
 const skin=new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide})
 const road=new T.Mesh(geo,skin);road.receiveShadow=true;parts.add(road)
 // Batch mooring piles, plank seams and riparian plants by geometry.
 const beams=[],leaves=[]
 function part(batch,p,w,h,d,c,rot=0,tilt=0){
  batch.push([new T.Matrix4().makeRotationFromEuler(new T.Euler(0,rot,tilt)).scale(new T.Vector3(w,h,d)).setPosition(p),new T.Color(c)])
 }
 for(const pier of path.piers)for(let i=0;i<pier.length;i++){
  const p=foot(pier[i])
  if(i%2===0)part(beams,p.clone().add(new T.Vector3(0,.0001,0)),.00054,.0003,.067,0x68472d)
  if(i%9)continue
  for(const s of [-1,1]){
   const pos=p.clone();pos.z+=s*.03;pos.y-=.051
   if(s>0||i>8&&i<pier.length-10){
    part(beams,pos,.007,.137,.007,0x68422b)
    for(const dy of [.061,.063])part(beams,pos.clone().add(new T.Vector3(0,dy,0)),.008,.0013,.008,0xcba368)
   }
  }
 }
 let seed=501
 const r=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
 for(const [a,b] of [[522.65,526.21],[549.7,551.38],[495.3,498.5]]){
  for(let j=0;j<68;j++){
   const x=mix(a,b,r()),z=pierZ+(j%2?1:-1)*(.69+2.17*r()),y=base(x,z)
   if(y<-.004||x<500&&z<pierZ||x>530&&z<pierZ)continue
   const p=point(x,z,y)
   if(j%3===0)part(leaves,p,.013,.008,.009,0x7d7a63,r()*5)
   for(let k=0;k<8;k++){
    const c=p.clone().add(new T.Vector3(.025*(r()-.5),0,.029*(r()-.5)))
    c.y+=.004
    part(leaves,c,.002+.003*r(),.007+r()*.02,.002,[0x6a853a,0x52763b,0x8caa42,0xc1a951][k%4],6*r(),r()*1.25-.625)
   }
  }
 }
 for(const [instances,g] of [[beams,new T.BoxGeometry()],[leaves,new T.DodecahedronGeometry(1,0)]]){
  const mesh=new T.InstancedMesh(g,new T.MeshLambertMaterial(),instances.length)
  instances.forEach(([m,c],i)=>{mesh.setMatrixAt(i,m);mesh.setColorAt(i,c)})
  mesh.castShadow=mesh.receiveShadow=true;parts.add(mesh)
 }
}
export function schoolRun(district){
 const {base,group}=district,path=itinerary(base)
 const root=new T.Group(),map=new T.Group(),youth=scholar()
 root.name='朱张渡 · 书生一日';group.add(root)
 approach(root,path,base)
 root.add(map,youth.root)
 const shared=new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide})
 const ferries=crossings.map((pair,i)=>{
  const o=new T.Group()
  function mount(id,s,x,y){
   const part=new T.Mesh(group.getObjectByName(id).geometry,shared)
   part.position.set(x,y,0);part.scale.setScalar(s*.082)
   part.castShadow=true;part.receiveShadow=true;o.add(part)
  }
  mount('CS-024',.36,0,0);mount('CS-021',.325,.078,.024)
  // The short board is only laid while tied up. It spans hull rail to pier.
  const board=new T.Mesh(new T.BoxGeometry(.031,.002,.038),new T.MeshLambertMaterial({color:0xc4915c}))
  board.position.set(passenger*.08182,deck-.0008,.037);board.name='跳板'
  o.add(board)
  o.name=i?'西汊客渡':'东汊客渡';root.add(o);return o
 })
 const glow=new T.MeshBasicMaterial({color:0xffe8a6,depthTest:false,depthWrite:false,transparent:true})
 const pin=new T.Mesh(new T.RingGeometry(.021,.025,40),glow)
 pin.rotation.x=-Math.PI/2;pin.renderOrder=10;root.add(pin)
 const cursor=new T.Mesh(new T.SphereGeometry(.129,16,12),new T.MeshBasicMaterial({color:0xdf4927,depthTest:false,depthWrite:false,transparent:true}))
 cursor.renderOrder=12;map.add(cursor)
 for(const t of path.tracks.filter(t=>t.from<450&&t.len)){
  const chain=new T.CurvePath()
  for(let j=1;j<t.v.length;j++)chain.add(new T.LineCurve3(t.v[j-1],t.v[j]))
  const g=new T.TubeGeometry(chain,Math.max(3,Math.floor(t.len*18)),.035,6,false)
  const line=new T.Mesh(g,new T.MeshBasicMaterial({color:t.boat<0?0xffde82:0xf9fff8,depthTest:false,depthWrite:false,transparent:true}))
  line.renderOrder=10;map.add(line)
 }
 const stops3=[['学舍',legs[0][0]],['文津',legs[1].at(-1)],['橘子洲',[524.4,pierZ]],['道岸',legs[2][0]],['岳麓书院',legs[2].at(-1)]]
 const labels=stops3.map(([name,[u,v]])=>[name,point(u,v,base(u,v)+.09)])
 function update(t,overview=false){
  const state=path.sample(t)
  map.visible=overview
  for(let i=0;i<2;i++){
   const u=ferryX(i,t)
   ferries[i].position.copy(point(u,Z,0))
   ferries[i].getObjectByName('跳板').visible=crossings[i].some(x=>Math.abs(x-u)<.00001)
  }
  const parent=state.boat<0?root:ferries[state.boat]
  const actor=youth.root
  if(parent!==actor.parent)parent.add(actor)
  actor.position.copy(state.p)
  if(parent!==root)actor.position.sub(parent.position)
  actor.rotation.y=state.yaw
  youth.pose(state.walking?Math.sin(state.offset*168):0)
  cursor.position.copy(state.p);pin.position.copy(state.p);pin.position.y+=.004
  pin.visible=!overview
  return state
 }
 return {path,root,labels,ferries,actor:youth.root,update}
}
