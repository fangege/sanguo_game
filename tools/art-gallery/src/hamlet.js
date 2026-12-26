import {wildlife} from './harvest.js'
import {skiff} from './county.js'
import {waymarks} from './waymarks.js'
import {tier} from './simulation.js'
import {blocksFor} from './stream.js'
import * as T from 'three'
import {approach,scholar,ferryX} from './ferry.js'
import {loc,gates,dist,stepX,stepZ} from './walk.js'
import {gateState,grain,goods} from './life.js'
const tone=[0x306763,0x59699a,0xd58449,0x598981,0x74648d,0x904537,0x4f5657,0x84775f]
const ink=0x302933,skin=0xe7a977,wood=0x70412a
export function hamlet(district,geo,people){
 const group=district.group,root=new T.Group()
 root.name='长沙府 · 人间烟火'
 group.add(root)
 const signs=waymarks(root,geo)
 const old=group.children.filter(o=>/^(Gown|Coat|Lamp|Sleeves|Straw|CS-0(18|19|20|21|22|62|63|64|65|66|67|68|69|70|71|72))$/.test(o.name))
 const cargo=group.getObjectByName('CS-023'),original=new T.Matrix4(),empty=new T.Matrix4().makeScale(0,0,0)
 cargo.getMatrixAt(0,original)
 const tmp=new T.Object3D()
 const chunks=blocksFor(district,old,cargo),nearby=chunks.update
 // Cull only individual leaves between the camera and its subject.
 const leaves=group.getObjectByName('Leaves'),leafData=leaves.instanceMatrix.array.slice(),occluded=[]
 function uncover(from,to){
  let dirty=occluded.length>0
  for(const i of occluded)leaves.instanceMatrix.array.set(leafData.subarray(i,i+16),i)
  occluded.length=0
  if(from){
   const ray=to.clone().sub(from),den=ray.lengthSq()||1
   for(let i=0;i<leafData.length;i+=16){
    if(leaves.userData.yard?.has(i/16))continue
    const x=leafData[i+12]-from.x,z=leafData[i+14]-from.z
    if(Math.abs(x)>1.65||Math.abs(z)>1.65)continue
    const y=leafData[i+13]-from.y,t=Math.max(0,Math.min(1,(x*ray.x+y*ray.y+z*ray.z)/den))
    const r=Math.max(Math.hypot(leafData[i],leafData[i+2]),leafData[i+5])+.027
    if((x-t*ray.x)**2+(y-t*ray.y)**2+(z-t*ray.z)**2<r*r){
     leaves.setMatrixAt(i/16,empty);occluded.push(i);dirty=true
    }
   }
  }
  if(dirty)leaves.instanceMatrix.needsUpdate=true
 }
 const shared=new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide})
 function asset(id,scale,p,r=0){
  const o=new T.Mesh(group.getObjectByName('CS-0'+id).geometry,shared)
  o.scale.setScalar(scale*.082);o.rotation.y=r;o.position.copy(loc(p));o.receiveShadow=true
  root.add(o);return o
 }
 const hero=scholar()
 root.add(hero.root)
 // A portable bamboo float for free exploration between scheduled crossings.
 const float=new T.Group(),pole=new T.CylinderGeometry(.0048,.0048,.16,8)
 const reed=new T.MeshLambertMaterial({color:0xc2a359}),rope=new T.MeshLambertMaterial({color:0x59432b})
 for(let i=-4;i<=4;i++){
  const stalk=new T.Mesh(pole,reed)
  stalk.rotation.x=Math.PI/2;stalk.position.set(i*.0097,-.0048,.002*Math.cos(i*3))
  float.add(stalk)
 }
 for(const z of [-.055,.055]){
  const tie=new T.Mesh(pole,rope)
  tie.scale.set(.55,.56,.55);tie.rotation.z=Math.PI/2;tie.position.set(0,-.001,z)
  float.add(tie)
 }
 root.add(float)
 const shuttle=asset(24,.399,[0,0])
 const boats=[0,1].map(i=>asset(24,.399,[0,0]))
 const hull=asset(23,.407,[0,0],-Math.PI/2),cow=asset(68,.35,[917,694]),cart=asset(27,.32,[565,584]),truck=asset(27,.3,[552,567])
 // Delete only the baked sacks from private copies of the hull and carts.
 // The original gallery geometries and the old exhibition stay intact.
 for(const mesh of [hull,truck,cart]){
  const g=mesh.geometry.clone(),index=g.index.array,p=g.attributes.position,keep=[]
  for(let i=0;i<index.length;i+=3){
   const mean=key=>(p[key](index[i])+p[key](index[i+1])+p[key](index[i+2]))/3
   const x=mean('getX'),y=mean('getY'),z=mean('getZ')
   const sack=mesh===hull?x> -2.37&&x<3.25&&Math.abs(z)<1&&y>.668+.493*(Math.abs(x)/5.57)**3:Math.abs(x)<.54&&Math.abs(z)<.95&&y>.827
   if(!sack)keep.push(index[i],index[i+1],index[i+2])
  }
  g.setIndex(keep);mesh.geometry=g
 }
 for(const [x,z,r] of [[552.1,629.56,-1.6],[496.56,632.67,3.14]])asset(38,.306,[x,z,geo.base(x,z)],r)
 approach(root,geo.trip,geo.base)
 const flat=new T.MeshLambertMaterial(),lit=new T.MeshBasicMaterial()
 function pool(g,n,material=flat){
  const mesh=new T.InstancedMesh(g,material,n)
  mesh.count=0;mesh.frustumCulled=false;mesh.receiveShadow=true;root.add(mesh)
  return mesh
 }
 const stones=pool(new T.BoxGeometry(),2800),blocks=pool(new T.BoxGeometry(),2700+people.length*14),lights=pool(new T.SphereGeometry(1,9,6),300,lit)
 const gowns=pool(new T.CylinderGeometry(.34,.5,1,10),8*people.length),round=pool(new T.SphereGeometry(.5,10,7),people.length*9)
 const hats=pool(new T.ConeGeometry(.5,1,14),people.length+16)
 const beam=(pool,p,w,h,d,c,yaw=0,tilt=0)=>{
  tmp.rotation.set(tilt,yaw,0,'YXZ');tmp.position.copy(p);tmp.scale.set(w,h,d);tmp.updateMatrix()
  pool.setMatrixAt(pool.count,tmp.matrix);pool.setColorAt(pool.count++,new T.Color(c))
 }
 const animateFields=wildlife(root,group,geo,blocks,beam)
 const hill=geo.hill
 for(let i=1;i<hill.length;i++){
  const a=hill[i-1],b=hill[i],p=loc(a).lerp(loc(b),.5)
  const angle=Math.atan2(b[0]-a[0],b[1]-a[1]),w=b[3]?.081:.068
  const depth=Math.max(.017,p.y-geo.base(b[0],b[1])+.015)
  beam(stones,p.clone().add(new T.Vector3(0,-depth/2-.003,0)),w*.94,depth,.016,0x777261,angle)
  beam(stones,p.clone().add(new T.Vector3(0,-.002,0)),w,.005,.0136,[0xc0b598,0xb7af97,0xb5a98e,0xcac1ab][i%4],angle)
  if(i<120||b[3])continue
  for(const s of [-1,1]){
   const q=p.clone().add(new T.Vector3(Math.cos(angle)*s*w*.49,.023,-Math.sin(angle)*s*w*.49))
   if(i%5===0)beam(stones,q.clone().add(new T.Vector3(0,-.012,0)),.004,.034,.004,wood,angle)
   beam(stones,q,.003,.003,.015,0x854d31,angle,-Math.atan2(b[2]-a[2],.013))
  }
 }
 const windows=new Set()
 for(const o of people){
  if(windows.has(o.house))continue
  windows.add(o.house)
  const [x,z]=o.home
  beam(lights,loc([x,z,geo.base(x,z)+.047]),.009,.013,.009,0xffb54a)
 }
 for(let i=12;i<hill.length;i+=33){
  const p=loc(hill[i]);p.x+=.035;p.y+=.018
  beam(stones,p,.007,.04,.007,wood)
  p.y+=.026;beam(lights,p,.009,.012,.009,0xffb24f)
 }
 const shadows=pool(new T.CircleGeometry(1,16),people.length+16,new T.MeshBasicMaterial({color:0x241e18,transparent:true,opacity:.22,depthWrite:false,side:T.DoubleSide}))
 const playerLamp=new T.PointLight(0xffc275,.028,.47,1.8)
 root.add(playerLamp)
 const pin=new T.Mesh(new T.RingGeometry(.018,.021,32),new T.MeshBasicMaterial({color:0xffdd8d,side:T.DoubleSide}))
 pin.rotation.x=-Math.PI/2;root.add(pin)
 const temp=new T.Vector3()
 function actor(o,pos,s,t,selected,lod){
  const guard=o.gate!=null,field=o.kind==='乡野',robe=guard?0x732f26:tone[o.i%8]
  const angle=s.yaw??(guard?Math.atan2(gates[o.gate].v,-gates[o.gate].u):o.i*2.39)
  const size=s.boat!=null?.02:o.job==='牧童'?.019:.027
  const c=Math.cos(angle),v=Math.sin(angle)
  const gait=s.walk?Math.sin(t*5+o.i):0
  function piece(pool,x,y,z,w,h,d,color,tilt=0){
   temp.set(pos.x+size*(x*c+z*v),pos.y+size*y,pos.z+size*(z*c-x*v))
   beam(pool,temp,size*w,size*h,size*d,color,angle,tilt)
  }
  if(lod===2){
   piece(gowns,0,.91,0,.58,1.08,.46,robe)
   piece(round,0,1.57,0,.37,.45,.37,skin)
   for(const k of [-1,1])piece(blocks,k*.12,.25,k*gait*.1,.14,.5,.16,ink,k*gait*.44)
   return
  }
  for(const k of [-1,1]){
   piece(gowns,k*.099,.286,k*gait*.094,.165,.54,.187,ink,k*gait*.46)
   const working=/锄草|整理|收拢|翻晒|拴马|理网|晾晒|采摘|清点|除草|卸货|锻铁|插秧|配药|烹饪|洒扫/.test(s.activity)
   const swing=working?-1+.53*Math.sin(t*4):k*gait*-.32
   piece(gowns,k*.23,1.05,working?.17:.015,.188,.51,.205,robe,swing)
   piece(round,k*.23,.81,working?.36:.015,.121,.136,.128,skin)
  }
  piece(gowns,0,.664,0,.59,.65,.46,robe)
  piece(gowns,0,1.14,0,.49,.45,.323,guard?0x38414d:robe)
  if(lod===1){
   piece(round,0,1.55,0,.36,.4,.36,skin)
   piece(hats,0,1.79,0,field?.73:.45,.26,field?.73:.45,field?0xc69656:ink)
   if(guard)piece(blocks,.324,1.08,.099,.042,2.13,.042,wood)
   return
  }
  piece(blocks,0,.973,0,.43,.075,.33,0x51341f)
  piece(blocks,-.04,1.24,.15,.043,.244,.019,0xf5ddb7,.07)
  piece(round,0,1.532,0,.302,.385,.31,skin)
  piece(round,0,1.643,-.015,.34,.264,.344,ink)
  for(const x of [-.06,.06])piece(blocks,x,1.546,.145,.032,.034,.027,ink)
  if(guard){
   piece(round,0,1.716,0,.428,.26,.427,0x404552)
   piece(hats,0,1.927,0,.12,.258,.12,0xc53b22)
   piece(blocks,.324,1.08,.099,.042,2.13,.042,0x633827)
   piece(hats,.324,2.233,.099,.1,.24,.1,0x9ca6a8)
  }else if(field||o.i%4===2||o.job==='渡工')piece(hats,0,1.76,0,.773,.21,.773,0xc69656)
  else piece(gowns,0,1.755,-.029,.25,.16,.24,ink)
  if(o.i<5){
   piece(blocks,0,1.154,-.245,.399,.52,.2,wood)
   piece(blocks,0,1.425,-.24,.466,.084,.173,0xecc78a)
  }
  if(/负粮|提肉/.test(s.activity))piece(round,0,1.22,-.355,.683,.81,.52,0xc39755)
  if(/锄草|除草|锻铁|撑篙/.test(s.activity)){
   piece(blocks,.3,.85,.39,.044,s.boat!=null?3.9:1.75,.044,wood,.37)
   if(s.boat==null)piece(blocks,.3,.11,.122,.27,.12,.15,0x414244)
  }
  if(s.boat==null)beam(shadows,pos.clone().add(new T.Vector3(0,.0013,0)),.011,.008,1,0xffffff,0,-Math.PI/2)
  if(selected){pin.visible=true;pin.position.copy(pos);pin.position.y+=.004}
 }
 function position(p){
  const [x,z,y]=p
  return loc([x,z,y??geo.track(x,z)??geo.base(x,z)+.0023])
 }
 function render(t,state,poses,focus,night){
  signs.update(focus);nearby(focus);district.forest?.update(focus)
  const target=position(focus),freight=grain(t)
  for(const o of [blocks,gowns,round,hats,shadows])o.count=0
  animateFields(state,focus)
  lights.visible=night>.28;playerLamp.visible=night>.18;playerLamp.position.copy(target);playerLamp.position.y+=.112
  shuttle.position.copy(loc(skiff(t,state.stop)))
  boats.forEach((o,i)=>{
   o.position.copy(loc([ferryX(i,state.stop?0:t),630.46,0]))
   if(!state.stop&&t>=356&&t<1074&&((t%30)>=23||(t%30)>=8&&(t%30)<=15)){
    const p=o.position.clone();p.x-=.07;p.y+=.022;p.z+=.04
    beam(blocks,p,.032,.002,.049,0xac7646)
   }
  })
  for(const g of gates){
   if(gateState(g,t,state.player,state.hold)!=='闭')continue
   const p=loc(g.p);p.y=geo.base(...g.p)+.052
   const angle=Math.atan2(-g.v,g.u)
   beam(blocks,p,.148,.135,.015,0x762d21,angle)
   beam(blocks,p,.151,.009,.021,0x482f22,angle)
  }
  hero.root.visible=state.follow<0
  hero.root.position.copy(position(state.player));hero.root.rotation.y=state.yaw
  if(state.follow<0)beam(shadows,hero.root.position.clone().add(new T.Vector3(0,.0018,0)),.013,.009,1,0xffffff,0,-Math.PI/2)
  float.visible=hero.root.visible&&!state.ride&&geo.afloat(...state.player)
  if(float.visible){float.position.copy(hero.root.position);float.rotation.y=state.yaw}
  hero.pose(state.moving&&!float.visible?Math.sin(state.phase):0)
  pin.visible=false
  for(const o of people){
   const s=poses[o.i]
   const lod=state.follow===o.i?0:tier(dist(s.p,focus))
   if(s.inside||lod===3)continue
   actor(o,position(s.p),s,t,o.i===state.follow,lod)
  }
  for(const a of people)if(a.load){
   const f=poses[a.i],route=a.load
   if(t<route.begin||t>=route.end*2-route.begin+31||dist(f.p,focus)>60)continue
   const p=position(f.p),r=f.yaw??.63,c=Math.cos(r),v=Math.sin(r)
   p.x-=v*.042;p.z-=c*.042;p.y+=.018
   beam(blocks,p,.045,.009,.063,wood,r)
   for(const k of [-1,1]){
    beam(round,p.clone().add(new T.Vector3(c*k*.023,-.004,-v*k*.023)),.007,.03,.03,ink,r)
    beam(blocks,p.clone().add(new T.Vector3(v*.036+c*k*.014,.003,c*.036-v*k*.014)),.003,.003,.055,wood,r)
   }
   if(t<route.end)for(const k of [-1,1])beam(round,p.clone().add(new T.Vector3(k*v*.014,.013,k*c*.014)),.043,.023,.032,route.cargo==='青菜'?0x829949:0xd9ad6a,r)
  }
  const cattle=poses[30]
  cow.position.copy(position(cattle.inside?[917.8,693.87]:cattle.p));cow.position.x+=.036
  const butcher=poses[8]
  cart.visible=!butcher.inside
  if(cart.visible){
   cart.position.copy(position(butcher.p));cart.rotation.y=butcher.yaw??0
   cart.translateZ(.045)
   for(let i=0;i<goods(t).cart;i++){
    const p=new T.Vector3((i%3-1)*.008,.028,Math.floor(i/3)*.011-.018)
    beam(blocks,cart.localToWorld(p.divideScalar(.32*.082)),.008,.01,.01,0xb64938,cart.rotation.y)
   }
   if(t>=477&&t<900){
    const p=position([564.74,583.88])
    p.y+=.018;beam(blocks,p,.053,.036,.115,wood)
    for(let i=0;i<goods(t).market;i++)beam(blocks,p.clone().add(new T.Vector3(i%3*.013-.014,.021,Math.floor(i/3)*.024-.04)),.012,.007,.019,i%3===0?0xc36154:0xa8392f)
   }
  }
  truck.visible=!poses[25].inside
  if(truck.visible){truck.position.copy(position(poses[25].p));truck.position.z+=.042}
  hull.visible=!freight.gone
  if(hull.visible)hull.position.copy(loc(freight.p))
  for(let i=0;i<24;i++){
   const inside=i<freight.boat
   if(inside&&freight.gone||!inside&&i>=freight.boat+freight.quay)continue
   const p=inside?hull.position.clone():loc([551.4,567.53,.047])
   p.x+=(i%3-1)*.021;p.y+=inside?.031+.014*Math.floor(i/15):.014;p.z+=inside?(Math.floor(i%15/3)-2)*.031:(Math.floor(i/3)-3.5)*.022
   beam(round,p,.02,.016,.03,0xcfab6f)
  }
  for(const o of [blocks,gowns,round,hats,shadows]){
   o.instanceMatrix.needsUpdate=true
   if(o.instanceColor)o.instanceColor.needsUpdate=true
  }
  return target
 }
 function show(enable){
  if(!enable){uncover();nearby();district.forest?.update()}
  for(const i of leaves.userData.yard||[]){
   if(enable)leaves.setMatrixAt(i,empty)
   else leaves.instanceMatrix.array.set(leafData.subarray(i*16,i*16+16),i*16)
  }
  leaves.instanceMatrix.needsUpdate=true
  root.visible=enable
  for(const o of old)o.visible=!enable
  cargo.setMatrixAt(0,enable?empty:original);cargo.instanceMatrix.needsUpdate=true
 }
 return {show,render,root,position,uncover,chunks,signs,hero:hero.root}
}
