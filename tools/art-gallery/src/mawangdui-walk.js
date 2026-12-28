import {actions,actionKey} from './scholar-motion.js'
import {encounter} from './xinzhui-encounter.js'
import * as T from 'three'
import {traveler} from './cast.js'
import {move,blocked,station,level,landing,lamps,spawn} from './mawangdui-path.js'

const clamp=T.MathUtils.clamp
export function pitWalk({canvas,root,scene,outerLid,signal,redraw,inspect}){
 const ui=q=>root.querySelector(q),pad=ui('.md-pad'),keys=new Set()
 const camera=new T.PerspectiveCamera(61,1,.045,154),hero=traveler()
 const pos=new T.Vector3(),target=new T.Vector3(),ray=new T.Vector3(),fog=new T.FogExp2(0x1f120f,.046)
 hero.root.scale.setScalar(.96)
 hero.root.traverse(o=>{if(o.isMesh)o.castShadow=false})
 const shadow=new T.Mesh(new T.CircleGeometry(.34,24),new T.MeshBasicMaterial({transparent:true,color:0x321907,opacity:.36,depthWrite:false}))
 shadow.rotation.x=-Math.PI/2
 scene.add(hero.root,shadow)
 const flameGroup=new T.Group(),lights=[]
 const texture=document.createElement('canvas');texture.width=texture.height=96
 const ctx=texture.getContext('2d'),halo=ctx.createRadialGradient(48,48,0,48,48,48)
 for(const [r,a] of [[0,1],[.09,.74],[.29,.21],[.63,.058],[1,0]])halo.addColorStop(r,'rgba(255,139,34,'+a+')')
 ctx.fillStyle=halo;ctx.fillRect(0,0,96,96)
 const glow=new T.CanvasTexture(texture)
 const bronzeGlow=new T.SpriteMaterial({map:glow,blending:T.AdditiveBlending,transparent:true,depthWrite:false})
 const outer=new T.MeshBasicMaterial({color:0xffa126}),inner=new T.MeshBasicMaterial({color:0xfff5c6})
 const flame=new T.LatheGeometry([[0,0],[.037,.024],[.049,.074],[.032,.134],[0,.243]].map(a=>new T.Vector2(...a)),9)
 for(const [x,z] of lamps){
  const y=level(z)+.99,wick=new T.Mesh(flame,outer),core=new T.Mesh(flame,inner)
  wick.position.set(x,y,z);core.position.set(x,y+.007,z);core.scale.set(1.06,.68,1.06)
  const aura=new T.Sprite(bronzeGlow);aura.position.set(x,y+.092,z);aura.scale.setScalar(1.17)
  const tunnel=z<landing
  const light=new T.PointLight(0xffb65f,1,tunnel?5.4:7.1,1.82)
  light.position.set(x*.9,y+.23,z*.998)
  flameGroup.add(wick,core,aura,light);lights.push({wick,light,aura,power:tunnel?5.3:12})
 }
 scene.add(flameGroup)
 let timer=0
 function flicker(t){
  lights.forEach(({wick,light,aura,power},i)=>{
   const r=1+.048*Math.sin(t*.0061+i*21)+.037*Math.sin(t*.0122+i*5)
   wick.scale.y=r;wick.rotation.z=.087*Math.cos(t*.006+i*2)
   light.intensity=power*r;aura.scale.setScalar(1.25*r)
  })
  if(!timer)timer=setTimeout(()=>{timer=0;if(active&&!signal.aborted&&!document.hidden)redraw()},155)
 }
 let yaw=Math.PI,pitch=.55,distance=4.4,actual=0,down,active=false,started=false,last=0,stick=[0,0],info=''
 function stop(){
  motion.reset();keys.clear();down=null;stick=[0,0];pad.firstChild.style.transform=''
 }
 const motion=actions()
 const guest=encounter(root,scene,redraw,stop,outerLid)
 const on=(el,name,fn)=>el.addEventListener(name,fn,{signal,passive:false})
 function place(atBase=false){
  guest.reset();stop();started=true;actual=0
  pos.set(0,0,atBase?-4.3:spawn)
  pitch=atBase?.28:.29;yaw=Math.PI;distance=atBase?3.25:2.65
  hero.root.rotation.y=0
  move(pos,0,0);redraw()
 }
 function activate(b){
  active=b;guest.reset();stop();last=0
  if(b&&!started)place()
  flameGroup.visible=hero.root.visible=shadow.visible=b;root.classList.toggle('walking',b)
  scene.background=b?new T.Color(0x160d09):null;scene.fog=b?fog:null
 }
 function tick(){
  const now=performance.now(),dt=last?Math.min(.09,(now-last)*.001):0;last=now
  flicker(now)
  const shot=guest.update(pos,dt)
  if(shot){hero.root.visible=shadow.visible=false;return shot}
  const dx=+keys.has('d')+keys.has('arrowright')-keys.has('a')-keys.has('arrowleft')+stick[0]
  const dz=+keys.has('s')+keys.has('arrowdown')-keys.has('w')-keys.has('arrowup')+stick[1]
  const speed=dt*(keys.has('shift')?7.45:4.55)/Math.max(1,Math.hypot(dx,dz))
  const x=pos.x,z=pos.z
  move(pos,speed*(dx*Math.cos(yaw)+dz*Math.sin(yaw)),speed*(dz*Math.cos(yaw)-dx*Math.sin(yaw)))
  const travel=Math.hypot(pos.x-x,pos.z-z)
  if(travel>1e-6){hero.root.rotation.y=Math.atan2(pos.x-x,pos.z-z)}
  const aMotion=motion.advance(dt,travel>1e-6,keys.has('shift'))
  hero.root.position.copy(pos);hero.pose(aMotion.phase,travel>1e-6,now*.001,aMotion)
  shadow.position.copy(pos);shadow.position.y+=.017
  shadow.rotation.x=-Math.PI/2+(pos.z<landing?Math.atan(.29):0)
  target.copy(pos);target.y+=1.36
  // Ease over the shoulder at the tunnel mouth so the traveler does not mask the coffin.
  const approach=T.MathUtils.smoothstep(pos.z,-6.1,-4.4)*(1-T.MathUtils.smoothstep(pos.z,-3.7,-3.3))
  const shoulder=.29*approach*(1-T.MathUtils.smoothstep(Math.abs(pos.x),.08,.72))*T.MathUtils.smoothstep(-Math.cos(yaw),.85,1)
  const boom=yaw+shoulder
  // Test the full camera boom against the tunnel walls, ceiling and timber case.
  function probe(a){
   ray.set(Math.sin(boom)*Math.cos(a),Math.sin(a),Math.cos(boom)*Math.cos(a))
   let r=.12
   for(;r<distance+.1;r+=.05){
    if(blocked(target.x+ray.x*r,target.y+ray.y*r,target.z+ray.z*r))break
   }
   return Math.min(distance,Math.max(.1,r-.12))
  }
  let a=pitch,safe=probe(a)
  if(safe<2.35){
   for(const candidate of [.79,1.07,1.31,1.48]){
    if(candidate<=a)continue
    const r=probe(candidate)
    if(r>safe){a=candidate;safe=r}
    if(safe>=2.35)break
   }
   probe(a)
  }
  actual=actual&&safe>actual?T.MathUtils.lerp(actual,safe,1-Math.exp(-dt*12)):safe
  camera.position.copy(target).addScaledVector(ray,actual)
  camera.lookAt(target);camera.rotateY(-shoulder*.32);camera.rotateX(.055)
  hero.root.visible=actual>1.03
  const [name]=station(pos.x,pos.z)
  if(info!==name){
   info=name
   ui('.md-point').textContent=info
   ui('.md-inspect').textContent=info==='盗洞'?'查看剖面':'近看'+info
   ui('.md-route').textContent=info==='盗洞'?'循长明灯下行 · 虚构探索':'绕井椁探索 · 按 E 近看'
  }
  if(motion.busy||dx||dz||Math.abs(actual-safe)>.005)redraw()
  return camera
 }
 function detail(){
  const [,c,i]=station(pos.x,pos.z);inspect(c,i)
 }
 const key=e=>/^Key[WASDEF]$/.test(e.code)?e.code.slice(-1).toLowerCase():e.key.toLowerCase()
 function press(e){
  const k=key(e)
  if(guest.press(e,k))return
  if(actionKey(k)){e.preventDefault();if(!e.repeat){motion.start(actionKey(k));last=performance.now();redraw()}return}
  if(k==='e'){if(!e.repeat)detail();e.preventDefault();return}
  if(/^(w|a|s|d|shift|arrowup|arrowdown|arrowleft|arrowright)$/.test(k)){
   keys.add(k);e.preventDefault();if(!e.repeat){last=performance.now();redraw()}
  }
 }
 on(document,'visibilitychange',()=>{if(active&&!document.hidden)redraw()})
 on(window,'keyup',e=>{if(keys.delete(key(e)))redraw()})
 on(window,'blur',stop)
 on(canvas,'pointerdown',e=>{if(active&&!guest.talking){canvas.focus({preventScroll:true});canvas.setPointerCapture(e.pointerId);down=e}})
 on(canvas,'lostpointercapture',()=>down=null)
 on(canvas,'pointermove',e=>{
  if(!down||!active||e.pointerId!==down.pointerId)return
  yaw-=(e.clientX-down.clientX)*.006;pitch=clamp(pitch+(e.clientY-down.clientY)*.006,-.16,1.39)
  down=e;redraw()
 })
 function zoom(f){distance=clamp(distance/f,1.85,7);redraw()}
 on(canvas,'wheel',e=>{if(active&&!guest.talking){e.preventDefault();zoom(Math.exp(-e.deltaY*.001))}})
 function steer(e){
  const b=pad.getBoundingClientRect(),x=e.clientX-b.left-b.width/2,z=e.clientY-b.top-b.height/2,n=Math.max(27,Math.hypot(x,z))
  stick=[x/n,z/n];pad.firstChild.style.transform='translate('+stick[0]*26+'px,'+stick[1]*26+'px)';redraw()
 }
 on(pad,'pointerdown',e=>{pad.setPointerCapture(e.pointerId);last=performance.now();steer(e)})
 on(pad,'pointermove',e=>{if(pad.hasPointerCapture(e.pointerId))steer(e)})
 on(pad,'lostpointercapture',()=>{stick=[0,0];pad.firstChild.style.transform='';redraw()})
 ui('.md-inspect').onclick=detail
 ui('.md-top').onclick=()=>place()
 ui('.md-bottom').onclick=()=>place(true)
 ui('.md-center').onclick=()=>{yaw=Math.PI;pitch=pos.z<landing?.29:.28;distance=pos.z<landing?2.65:3.25;redraw()}
 function snapshot(){return {underground:true,walking:active,started,xinzhui:guest.position.toArray(),pos:pos.toArray(),yaw,pitch,distance,rotation:hero.root.rotation.y,camera:camera.position.toArray()}}
 function restore(s){
  if(!s.started||!s.underground)return
  started=true;pos.fromArray(s.pos);yaw=s.yaw;pitch=s.pitch;distance=s.distance;hero.root.rotation.y=s.rotation;actual=0
 }
 return {activate,closeDialog:guest.close,press,tick,zoom,place,snapshot,restore,
  size(w,h){guest.size(w,h);camera.aspect=w/h;camera.fov=w/h<1?76:60;camera.updateProjectionMatrix()},
  dispose(){guest.dispose();clearTimeout(timer);flame.dispose();outer.dispose();inner.dispose();bronzeGlow.dispose();glow.dispose();hero.dispose();shadow.geometry.dispose();shadow.material.dispose()}}
}
