import * as T from 'three'
import {traveler} from './cast.js'
import {move,blocked,station,top} from './mawangdui-path.js'

const clamp=T.MathUtils.clamp
export function pitWalk({canvas,root,scene,signal,redraw,inspect}){
 const ui=q=>root.querySelector(q),pad=ui('.md-pad'),keys=new Set()
 const camera=new T.PerspectiveCamera(61,1,.045,154),hero=traveler()
 const pos=new T.Vector3(),target=new T.Vector3(),ray=new T.Vector3(),fog=new T.FogExp2(0xe6eddd,.017)
 hero.root.scale.setScalar(.96)
 hero.root.traverse(o=>{if(o.isMesh)o.castShadow=false})
 const shadow=new T.Mesh(new T.CircleGeometry(.34,24),new T.MeshBasicMaterial({transparent:true,color:0x321907,opacity:.36,depthWrite:false}))
 shadow.rotation.x=-Math.PI/2
 scene.add(hero.root,shadow)
 let yaw=Math.PI,pitch=.55,distance=4.4,phase=0,actual=0,down,active=false,started=false,last=0,stick=[0,0],info=''
 function stop(){
  keys.clear();down=null;stick=[0,0];pad.firstChild.style.transform=''
 }
 const on=(el,name,fn)=>el.addEventListener(name,fn,{signal,passive:false})
 function place(atBase=false){
  stop();started=true;actual=0;phase=0
  pos.set(0,0,atBase?-4.3:top-.65)
  pitch=atBase?.68:.57;yaw=Math.PI;distance=atBase?3.25:4.45
  hero.root.rotation.y=0
  move(pos,0,0);redraw()
 }
 function activate(b){
  active=b;stop();last=0
  if(b&&!started)place()
  hero.root.visible=shadow.visible=b;root.classList.toggle('walking',b)
  scene.background=b?new T.Color(0xc6e4eb):null;scene.fog=b?fog:null
 }
 function tick(){
  const now=performance.now(),dt=last?Math.min(.09,(now-last)*.001):0;last=now
  const dx=+keys.has('d')+keys.has('arrowright')-keys.has('a')-keys.has('arrowleft')+stick[0]
  const dz=+keys.has('s')+keys.has('arrowdown')-keys.has('w')-keys.has('arrowup')+stick[1]
  const speed=dt*(keys.has('shift')?7.45:4.55)/Math.max(1,Math.hypot(dx,dz))
  const x=pos.x,z=pos.z
  move(pos,speed*(dx*Math.cos(yaw)+dz*Math.sin(yaw)),speed*(dz*Math.cos(yaw)-dx*Math.sin(yaw)))
  const travel=Math.hypot(pos.x-x,pos.z-z)
  if(travel>1e-6){phase+=travel*2.38;hero.root.rotation.y=Math.atan2(pos.x-x,pos.z-z)}
  hero.root.position.copy(pos);hero.pose(phase,travel>1e-6,now*.001)
  shadow.position.copy(pos);shadow.position.y+=.017
  shadow.visible=pos.z>=-5||pos.z<=top
  target.copy(pos);target.y+=1.36
  // Test the full camera boom against the actual ledges, stairs and timber case.
  function probe(a){
   ray.set(Math.sin(yaw)*Math.cos(a),Math.sin(a),Math.cos(yaw)*Math.cos(a))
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
  camera.lookAt(target);camera.rotateX(.055)
  hero.root.visible=actual>.77
  const [name]=station(pos.x,pos.z)
  if(info!==name){
   info=name
   ui('.md-point').textContent=info
   ui('.md-inspect').textContent=info==='北侧墓道'?'查看剖面':'近看'+info
   ui('.md-route').textContent=info==='北侧墓道'?'沿木阶下行 · 栈道为参观增设':'沿栈道绕行 · 按 E 近看'
  }
  if(dx||dz||Math.abs(actual-safe)>.005)redraw()
  return camera
 }
 function detail(){
  const [,c,i]=station(pos.x,pos.z);inspect(c,i)
 }
 const key=e=>/^Key[WASDE]$/.test(e.code)?e.code.slice(-1).toLowerCase():e.key.toLowerCase()
 function press(e){
  const k=key(e)
  if(k==='e'){if(!e.repeat)detail();e.preventDefault();return}
  if(/^(w|a|s|d|shift|arrowup|arrowdown|arrowleft|arrowright)$/.test(k)){
   keys.add(k);e.preventDefault();if(!e.repeat){last=performance.now();redraw()}
  }
 }
 on(window,'keyup',e=>{if(keys.delete(key(e)))redraw()})
 on(window,'blur',stop)
 on(canvas,'pointerdown',e=>{if(active){canvas.focus({preventScroll:true});canvas.setPointerCapture(e.pointerId);down=e}})
 on(canvas,'lostpointercapture',()=>down=null)
 on(canvas,'pointermove',e=>{
  if(!down||!active||e.pointerId!==down.pointerId)return
  yaw-=(e.clientX-down.clientX)*.006;pitch=clamp(pitch+(e.clientY-down.clientY)*.006,-.16,1.39)
  down=e;redraw()
 })
 function zoom(f){distance=clamp(distance/f,1.85,7);redraw()}
 on(canvas,'wheel',e=>{if(active){e.preventDefault();zoom(Math.exp(-e.deltaY*.001))}})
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
 ui('.md-center').onclick=()=>{yaw=Math.PI;pitch=.57;distance=4.45;redraw()}
 function snapshot(){return {walking:active,started,pos:pos.toArray(),yaw,pitch,distance,rotation:hero.root.rotation.y,camera:camera.position.toArray()}}
 function restore(s){
  if(!s.started)return
  started=true;pos.fromArray(s.pos);yaw=s.yaw;pitch=s.pitch;distance=s.distance;hero.root.rotation.y=s.rotation;actual=0
 }
 return {activate,press,tick,zoom,place,snapshot,restore,
  size(w,h){camera.aspect=w/h;camera.fov=w/h<1?76:60;camera.updateProjectionMatrix()},
  dispose(){hero.dispose();shadow.geometry.dispose();shadow.material.dispose()}}
}
