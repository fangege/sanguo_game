import {roadside} from './roadside.js'
import {brook} from './aiwan.js'
import {pass} from './pass.js'
import {wardrobe} from './cast.js'
import {wildlife} from './harvest.js'
import {skiff} from './county.js'
import {waymarks} from './waymarks.js'
import {tier} from './simulation.js'
import {blocksFor} from './stream.js'
import * as T from 'three'
import {approach,scholar,ferryX} from './ferry.js'
import {loc,gates,dist,stepX,stepZ} from './walk.js'
import {gateState,grain,goods} from './life.js'
const ink=0x302933,wood=0x70412a
export function hamlet(district,geo,people){
 const group=district.group,root=new T.Group()
 root.name='长沙府 · 人间烟火'
 group.add(root)
 const signs=waymarks(root,geo),verges=roadside(root,geo)
 const old=group.children.filter(o=>/^(Gown|Coat|Lamp|Sleeves|Straw|CS-0(18|19|20|21|22|62|63|64|65|66|67|68|69|70|71|72))$/.test(o.name))
 const cargo=group.getObjectByName('CS-023'),original=new T.Matrix4(),empty=new T.Matrix4().makeScale(0,0,0)
 cargo.getMatrixAt(0,original)
 const tmp=new T.Object3D()
 const chunks=blocksFor(district,old,cargo),nearby=chunks.update
 // Cull only individual leaves between the camera and its subject.
 const leaves=group.getObjectByName('Leaves'),leafData=leaves.instanceMatrix.array.slice(),occluded=[]
 const hidden=new Set([...leaves.userData.yard,...district.crowns])
 function uncover(from,to){
  if(from)district.forest?.sight(from)
  let dirty=occluded.length>0
  for(const i of occluded)leaves.instanceMatrix.array.set(leafData.subarray(i,i+16),i)
  occluded.length=0
  if(from){
   const ray=to.clone().sub(from),den=ray.lengthSq()||1
   for(let i=0;i<leafData.length;i+=16){
    if(hidden.has(i/16))continue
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
 const kit=wardrobe(),hero=scholar()
 const cast=people.map(o=>{
  const actor=kit.person(o)
  root.add(actor.root)
  return actor
 })
 const cattleModel=kit.beast('Buffalo')
 const cow=cattleModel.mesh
 root.add(cow);cow.scale.setScalar(.35*.082)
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
 const hull=asset(23,.407,[0,0],-Math.PI/2),cart=asset(27,.32,[565,584]),truck=asset(27,.3,[552,567])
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
 const stones=pool(new T.BoxGeometry(),4200),blocks=pool(new T.BoxGeometry(),2700),lights=pool(new T.SphereGeometry(1,9,6),300,lit)
 const round=pool(new T.SphereGeometry(.5,10,7),people.length*3)
 const beam=(pool,p,w,h,d,c,yaw=0,tilt=0)=>{
  tmp.rotation.set(tilt,yaw,0,'YXZ');tmp.position.copy(p);tmp.scale.set(w,h,d);tmp.updateMatrix()
  pool.setMatrixAt(pool.count,tmp.matrix);pool.setColorAt(pool.count++,new T.Color(c))
 }
 const animateFields=wildlife(root,group,geo,blocks,beam,kit)
 const hill=geo.hill
 const water=brook(root,geo,stones,beam)
 for(let i=1;i<hill.length;i++){
  const a=hill[i-1],b=hill[i],p=loc(a).lerp(loc(b),.5)
  const angle=Math.atan2(b[0]-a[0],b[1]-a[1]),kind=b[4]
  const long=dist(a,b)*.083,steps=kind==='stairs',bridge=kind==='bridge'
  const width=bridge?.084:kind==='court'?.098:kind==='look'?.14:.078+.003*Math.cos(i)
  if(kind!=='earth'&&kind!=='look'&&kind!=='court'){
   const h=bridge?.011:steps?.015:.009
   beam(stones,p.clone().add(new T.Vector3(0,-h/2,0)),width,h,long+.002,
    [0xa1977f,0x999780,0xb5a98e,0xbcb59d][i%4],angle,steps?0:-Math.atan2(b[2]-a[2],long))
  }
  if((steps&&i%14===0)||i===27||i===50){
   const x=a[0]+.59*Math.cos(angle),z=a[1]-.59*Math.sin(angle),v=loc([x,z,geo.base(x,z)])
   for(const [w,h,y,c] of [[.021,.009,.003,0x615e4c],[.009,.029,.019,0x797764],[.018,.004,.034,0x594e3c],[.021,.004,.048,0x3c453d],[.013,.004,.052,0x5d6452]]){
    beam(stones,v.clone().add(new T.Vector3(0,y,0)),w,h,w,c,angle)
   }
   beam(lights,v.clone().add(new T.Vector3(0,.041,0)),.011,.011,.011,0xffc553)
  }
 }
 for(const [x,z,y,w,d] of [[450.65,618.29,.851,7,2],[449.45,633.6,1.34,4,5]]){
  for(let i=0;i<w;i++)for(let j=0;j<d;j++){
   const a=x+(i-(w-1)/2)*.431,b=z+(j-(d-1)/2)*.403
   const h=Math.max(.016,y-geo.base(a,b)+.029)
   beam(stones,loc([a,b,y+.002-h/2]),.03515,h,.0333,[0x948a74,0xa69884,0xaea489][(i+j*2)%3])
  }
 }
 for(let j=-2;j<=2;j++){
  const v=loc([450.35,633.6+j*.4,1.34])
  beam(stones,v.clone().add(new T.Vector3(0,.003,0)),.009,.073,.009,wood)
  if(j<2)for(const y of [.014,.033])beam(stones,v.clone().add(new T.Vector3(0,y,.0166)),.005,.005,.034,wood)
 }
 // Short runs of worn stones at the quay and academy approach. The
 // intervening road is bare earth, written directly into the terrain.
 const approachRoad=geo.trip.roads[2]
 for(let i=2;i<approachRoad.length;i+=2){
  const a=approachRoad[i-2],b=approachRoad[i]
  if(a[0]<495.3&&(a[0]>466.9||a[0]<463.4))continue
  const p=loc(a).lerp(loc(b),.5),yaw=Math.atan2(b[0]-a[0],b[1]-a[1])
  p.y-=.005
  beam(stones,p,.071+.004*Math.cos(i),.015,dist(a,b)*.083+.001,
   [0x968975,0xb7aa8d,0xa6967f][i%3],yaw+.019*Math.cos(i))
 }
 pass(geo,stones,beam)
 const windows=new Set()
 for(const o of people){
  if(windows.has(o.house))continue
  windows.add(o.house)
  const [x,z]=o.home
  beam(lights,loc([x,z,geo.base(x,z)+.047]),.009,.013,.009,0xffb54a)
 }
 const shadows=pool(new T.CircleGeometry(1,16),people.length+16,new T.MeshBasicMaterial({color:0x241e18,transparent:true,opacity:.22,depthWrite:false,side:T.DoubleSide}))
 const playerLamp=new T.PointLight(0xffc275,.028,.47,1.8)
 root.add(playerLamp)
 const pin=new T.Mesh(new T.RingGeometry(.018,.021,32),new T.MeshBasicMaterial({color:0xffdd8d,side:T.DoubleSide}))
 pin.rotation.x=-Math.PI/2;root.add(pin)
 function actor(o,pos,s,t,selected,lod){
  const guard=o.gate!=null,unit=cast[o.i],mesh=unit.root
  const heading=s.yaw??(guard?Math.atan2(gates[o.gate].v,-gates[o.gate].u):o.i*2.39)
  if(!mesh.parent)root.add(mesh)
  mesh.position.copy(pos);mesh.rotation.y=heading
  mesh.scale.setScalar(s.boat!=null?.02:o.job==='牧童'?.019:.027)
  unit.pose(lod,t*.5+o.i,t*3.4+o.i,!!s.walk,s.activity)
  if(s.boat==null)beam(shadows,pos.clone().add(new T.Vector3(0,.0013,0)),.011,.008,1,0xffffff,0,-Math.PI/2)
  if(selected){pin.visible=true;pin.position.copy(pos);pin.position.y+=.004}
 }
 function position(p){
  const [x,z,y]=p
  return loc([x,z,y??geo.track(x,z)??geo.base(x,z)+.0023])
 }
 function render(t,state,poses,focus,night,motion){
  water.tick(t);signs.update(focus);verges.update(focus);nearby(focus);district.forest?.update(focus)
  const target=position(focus),freight=grain(t)
  for(const o of [blocks,round,shadows])o.count=0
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
  hero.pose(motion?.phase??state.phase,state.moving&&!float.visible,motion?.clock??t*.5,motion)
  pin.visible=false
  for(const o of people){
   const s=poses[o.i]
   const d=dist(s.p,focus)
   const lod=state.follow===o.i||d<5?0:d<19?1:Math.max(2,tier(d))
   if(s.inside||lod===3){cast[o.i].root.removeFromParent();continue}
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
  // The calf follows on the right, with its muzzle behind the herder.
  // Offsets are in scene units. Sample the ground under its own hooves.
  const a=cattle.yaw??-1.42,c=Math.cos(a),v=Math.sin(a)
  const ox=(.027*c-.047*v)/stepX,oz=(-.027*v-.047*c)/stepZ
  const pasture=cattle.inside?[917.857,693.84]:[cattle.p[0]+ox,cattle.p[1]+oz]
  cow.position.copy(position(pasture))
  cow.visible=cow.position.distanceToSquared(target)<5.4
  cow.rotation.y=a
  cattleModel.pose(t*.5,!cattle.inside&&cattle.walk)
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
  for(const o of [blocks,round,shadows]){
   o.instanceMatrix.needsUpdate=true
   if(o.instanceColor)o.instanceColor.needsUpdate=true
  }
  return target
 }
 function show(enable){
  if(!enable){uncover();nearby();district.forest?.update()}
  for(const i of hidden){
   if(enable)leaves.setMatrixAt(i,empty)
   else leaves.instanceMatrix.array.set(leafData.subarray(i*16,i*16+16),i*16)
  }
  leaves.instanceMatrix.needsUpdate=true
  root.visible=enable
  for(const o of old)o.visible=!enable
  cargo.setMatrixAt(0,enable?empty:original);cargo.instanceMatrix.needsUpdate=true
 }
 return {show,render,root,position,uncover,chunks,signs,hero:hero.root,dispose(){verges.dispose();water.dispose();kit.dispose();hero.dispose()}}
}
