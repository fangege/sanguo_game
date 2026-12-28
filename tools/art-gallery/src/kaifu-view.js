import * as T from 'three'
import {OrbitControls} from 'three/addons/controls/OrbitControls.js'
import {kaifu} from './kaifu.js'
import {campus} from './yuelu.js'
import {destinations as kaifuStops} from './kaifu-plan.js'
import {actions,actionKey} from './scholar-motion.js'
import {traveler} from './cast.js'

const style=`
.kf{position:absolute;inset:0;isolation:isolate;overflow:hidden;z-index:7;container-type:size;color:#fff4d9;font:14px/1.45 system-ui,sans-serif;text-align:left;background:#bccfd0;user-select:none}
.kf canvas{display:block;touch-action:none;position:absolute;inset:0}
.view-surface:has(.kf)~.top,.view-surface:has(.kf)~.foot,.view-surface:has(.kf)~.wall-eras,.view-surface:has(.kf.embedded)~.side,body:has(#land .kf)>header,body:has(#land .kf)>footer{display:none!important}
.view-surface:has(.kf)~.side{z-index:9}
.kf .kt,.kf .kb{display:flex;align-items:center;position:absolute;left:16px;right:16px;gap:8px;pointer-events:none;flex-wrap:wrap}
.kf .kt{top:15px}.kf .kb{bottom:16px}
.kf .kt>* , .kf .kb>*{pointer-events:auto}
.kf .kname,.kf button,.kf select,.kf .ktip{background:#122e2de8;color:#fff5dd;border:1px solid #e7c48563;border-radius:6px;letter-spacing:.5px;font:inherit;padding:8px 12px;cursor:pointer;min-height:36px}
.kf button:hover,.kf button[aria-pressed=true]{background:#ead1a0;color:#183331}
.kf .kname{font:600 19px/1.35 "Noto Serif CJK SC",serif;letter-spacing:3px;margin-right:auto;cursor:default;border-left:3px solid #eac27f}
.kf select{max-width:37cqw}.kf .ktip{max-width:min(530px,85cqw);cursor:default;font-size:13px;line-height:1.7;pointer-events:none}
.kf .ktip b{font-size:15px;color:#ffe0a0;margin-right:10px}
.kf .stick{position:absolute;bottom:18px;left:18px;border:2px solid #fff9;background:#18332e66;touch-action:none;display:none;width:90px;height:90px;border-radius:100%}
.kf .stick i{display:block;background:#ffe7bc;border-radius:50%;width:32px;height:32px;position:absolute;top:27px;left:27px}
@media(pointer:coarse){.kf.walk .stick{display:block}.kf.walk .kb{left:120px}}
@container (max-width:690px){.kf .kt{left:7px;right:7px;top:7px;gap:4px}.kf .kname,.kf button,.kf select{font-size:12px;letter-spacing:0;padding:5px 7px;min-height:30px}.kf .ktip{font-size:12px;padding:5px 8px}.kf .kname{display:none}}
`
const limit=T.MathUtils.clamp
export function templeViewer(el,cam,exit,stage=10){
 const site=stage===10?null:campus(stage),destinations=site?.guide||kaifuStops
 const title=site?.name||'古開福寺',tour=stage===8?'院内导览':'逐殿导览'
 const nested=typeof exit==='function',ui=document.createElement('div')
 ui.className='kf'+(nested?' embedded':'')
 ui.innerHTML='<style>'+style+'</style><div class="kt"><div class="kname">'+title+'</div><button data-view="0">鸟瞰</button><button data-view="1">'+(stage===8?'大门':'山门')+'</button><button data-view="2">漫游</button><select aria-label="'+(site?.name||'开福寺')+'导览"><option value="">'+tour+'</option>'+destinations.map(([name],i)=>'<option value="'+i+'">'+name+'</option>').join('')+'</select>'+(nested?'<button class="return">返回长沙府</button>':'')+'</div><div class="stick"><i></i></div><div class="kb"><div class="ktip"></div></div>'
 el.append(ui)
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(48,1,.06,640)
 scene.background=new T.Color(0xc4e0ef);scene.fog=new T.FogExp2(0xcfdfe5,.00172)
 const renderer=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true})
 renderer.setPixelRatio(Math.min(1.5,devicePixelRatio))
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap;renderer.shadowMap.autoUpdate=false
 const canvas=renderer.domElement
 ui.prepend(canvas)
 const ctl=new OrbitControls(camera,canvas),abort=new AbortController()
 Object.assign(ctl,{minDistance:3,maxDistance:320,maxPolarAngle:Math.PI*.487,screenSpacePanning:false})
 const {root,plan,water,apply,rows}=kaifu(site),hero=traveler(),sun=new T.DirectionalLight(0xffedcf,2.1)
 const hemi=new T.HemisphereLight(0xe2f4ff,0xf7d6b6,1.56)
 scene.add(root,hero.root,sun,sun.target,hemi);hero.root.scale.setScalar(.96)
 sun.castShadow=true
 const maxTex=Math.min(nested||ui.clientWidth<800?2048:4096,renderer.capabilities.maxTextureSize)
 sun.shadow.mapSize.set(maxTex,maxTex)
 Object.assign(sun.shadow.camera,{near:2,far:450})
 sun.shadow.bias=-.00012;sun.shadow.normalBias=.048
 hero.root.traverse(o=>{if(o.isMesh)o.castShadow=false})
 const shadowPoint=new T.Vector3(0,0,1000)
 let currentView=0,flip=1,walking=false,pan=0,pitch=.165,distance=5.8,actual=0,last=0,frame=0,dead=false,pressed=false,down,point,info=-1
 let paused=false,spinning=false,changed=true,stick=[0,0],time=0
 const motion=actions()
 const keys=new Set(),pos=new T.Vector3(0,0,91),way=new T.Vector3(),target=new T.Vector3()
 const find=q=>ui.querySelector(q),menu=find('select'),tip=find('.ktip'),pad=find('.stick')
 function on(o,k,f){o.addEventListener(k,f,{signal:abort.signal})}
 function shadows(force){
  const center=walking?pos:new T.Vector3(18,0,-3)
  if(!force&&shadowPoint.distanceTo(center)<24)return
  const r=walking?53:145
  shadowPoint.copy(center);sun.target.position.copy(center)
  sun.position.copy(center).add(new T.Vector3(-94*flip,162,107))
  Object.assign(sun.shadow.camera,{left:-r,right:r,top:r,bottom:-r})
  sun.shadow.camera.updateProjectionMatrix();renderer.shadowMap.needsUpdate=true
 }
 function draw(){
  if(dead)return
  shadows(false)
  renderer.render(scene,camera)
  cam.angle=Math.round(ctl.getAzimuthalAngle()*180/Math.PI);cam.zoom=Math.round(100*(walking?5.8:170)/ctl.getDistance())
  changed=false
 }
 function size(){
  const w=Math.max(ui.clientWidth,1),h=Math.max(ui.clientHeight,1)
  renderer.setSize(w,h);camera.aspect=w/h;camera.updateProjectionMatrix();changed=true
 }
 const observer=new ResizeObserver(size);observer.observe(ui)
 function describe(){
  let id=-1,d=Infinity
  destinations.forEach(([,x,z],i)=>{const a=Math.hypot(pos.x-x,pos.z-z);if(a<d){d=a;id=i}})
  if(info===id)return
  info=id
  const [name,,,note]=destinations[id]
  tip.innerHTML='<b>'+name+'</b>'+note+'<br>WASD / 方向键行走　拖动转向　滚轮缩放　Shift 快走'
  menu.value=''
  menu.options[0].textContent=tour+' · '+name
 }
 function walk(dt){
  const dx=+keys.has('d')+keys.has('arrowright')-keys.has('a')-keys.has('arrowleft')+stick[0]
  const dz=+keys.has('s')+keys.has('arrowdown')-keys.has('w')-keys.has('arrowup')+stick[1]
  const l=Math.hypot(dx,dz),r=dt*(keys.has('shift')?8:4.6)/Math.max(l,1)
  const u=dx*Math.cos(pan)+dz*Math.sin(pan),v=-dx*Math.sin(pan)+dz*Math.cos(pan)
  const x=pos.x,z=pos.z
  if(l>.01){
   plan.move(pos,u*r,v*r);hero.root.rotation.y=Math.atan2(u,v)
  }
  const a=motion.advance(dt,Math.hypot(pos.x-x,pos.z-z)>1e-6,keys.has('shift'))
  hero.pose(a.phase,a.move>0,time,a)
  pos.y=plan.floor(pos.x,pos.z)
  hero.root.position.copy(pos)
  target.copy(pos);target.y+=1.42
  const orient=a=>way.set(Math.sin(pan)*Math.cos(a),Math.sin(a),Math.cos(pan)*Math.cos(a))
  const angle=Math.max(pitch,-Math.asin(Math.min(1,1.05/distance)))
  let safe=plan.camera(target,orient(angle),distance)
  if(safe<2.8){
   let a=angle
   for(const b of [.68,1.16,1.54]){
    if(b<=pitch)continue
    const test=plan.camera(target,orient(b),Math.min(distance,4))
    if(test>safe){a=b;safe=test}
    if(safe>2.8)break
   }
   orient(a)
  }
  actual=actual&&safe>actual?T.MathUtils.lerp(actual,safe,1-Math.exp(-dt*11)):safe
  hero.root.visible=actual>.68
  ctl.target.copy(target);camera.position.copy(target).addScaledVector(way,actual);camera.lookAt(target)
  camera.rotateX(.085*Math.min(1,actual/4))
  describe()
 }
 // Keep the approach and the camera on the inner side of the threshold.
 const arrival=stage===8?7.7:stage===9?56:65
 function setView(i,index){
  currentView=i;camera.zoom=1;camera.updateProjectionMatrix()
  motion.reset();walking=i===2;ctl.enabled=!walking;hero.root.visible=walking;keys.clear();stick=[0,0];actual=0;info=-1;down=null
  ui.classList.toggle('walk',walking)
  ui.querySelectorAll('[data-view]').forEach(b=>b.setAttribute('aria-pressed',Number(b.dataset.view)===i))
  if(walking){
   if(nested&&index==null){
    pos.set(0,0,arrival);pan=0;pitch=.185;distance=5.7
   }else{
    index??=0
    const [,x,z,,heading,elevation]=destinations[index]
    pos.set(x,0,z)
    pan=site?(heading||0):index===destinations.length-2?-Math.PI/2:(index===4||index===5)?.29:0
    pitch=elevation??-.042;distance=6.35
   }
   hero.root.rotation.y=Math.PI+pan
   walk(0)
  }else{
   menu.value='';menu.options[0].textContent=tour
   const factor=Math.max(1,1.17/camera.aspect)
   if(i===0){
    ctl.target.set(site?0:14,stage===9?5:1,site?8:-3)
    camera.position.set(site?18:39,site?129:119,site?145:160).sub(ctl.target).multiplyScalar(.99*factor).add(ctl.target)
    tip.innerHTML=site?'<b>'+title+'</b>'+site.intro:'<b>寺院全景</b>南起山门，北至毗卢殿。拖动环看，选择「逐殿导览」步行入殿。'
   }else{
    if(stage===8){
     ctl.target.set(0,3.71,31);camera.position.set(0,2.68,42.8)
     camera.zoom=.82/Math.min(1.9,factor);camera.updateProjectionMatrix()
    }else if(site){
     ctl.target.set(0,5.2,64)
     camera.position.set(.36,3.76,64+22.1*factor)
    }else{ctl.target.set(0,5.4,75);camera.position.set(1,4.6,75+19*factor)}
    tip.innerHTML='<b>'+title+'</b>参照现状复原，建筑比例与室内陈设为示意。'
   }
   ctl.update()
  }
  shadows(true);changed=true
 }
 const resize=()=>{size();setView(0)}
 function tick(t){
  if(dead)return
  frame=requestAnimationFrame(tick)
  if(t-last<31&&!changed)return
  const dt=Math.min(.08,(t-last)/1000);last=t
  if(!paused){time+=dt;water.uniforms.time.value=time}
  if(walking)walk(dt)
  else if(spinning){ctl.autoRotate=true;ctl.update(dt);ctl.autoRotate=false}
  if(changed||spinning||walking||(!paused&&t-(point||0)>78)){point=t;draw()}
 }
 function zoom(f){if(walking)distance=limit(distance/f,2.2,14);else{camera.position.lerp(ctl.target,1-1/f);ctl.update()}changed=true}
 on(ctl,'change',()=>{changed=true})
 on(menu,'change',()=>{if(menu.value!=='')setView(2,+menu.value);menu.blur()})
 ui.querySelectorAll('[data-view]').forEach(b=>on(b,'click',()=>{setView(+b.dataset.view);b.blur()}))
 if(nested)on(find('.return'),'click',exit)
 on(canvas,'pointerdown',e=>{if(walking){menu.blur();canvas.setPointerCapture(e.pointerId);down=e}})
 on(canvas,'pointermove',e=>{if(down&&e.pointerId===down.pointerId){pan-=(e.clientX-down.clientX)*.006;pitch=limit(pitch+(e.clientY-down.clientY)*.006,-.16,1.32);down=e}})
 on(canvas,'lostpointercapture',()=>down=null)
 on(canvas,'wheel',e=>{if(walking){e.preventDefault();zoom(Math.exp(-e.deltaY*.001))}})
 const drag=e=>{
  const b=pad.getBoundingClientRect(),x=e.clientX-b.left-b.width/2,z=e.clientY-b.top-b.height/2,n=Math.max(28,Math.hypot(x,z))
  stick=[x/n,z/n];pad.firstChild.style.transform='translate('+stick[0]*28+'px,'+stick[1]*28+'px)'
 }
 on(pad,'pointerdown',e=>{pad.setPointerCapture(e.pointerId);pressed=true;drag(e)})
 on(pad,'pointermove',e=>{if(pressed)drag(e)})
 on(pad,'lostpointercapture',()=>{pressed=false;stick=[0,0];pad.firstChild.style.transform=''})
 const keyName=e=>/^Key[WASD]$/.test(e.code)?e.code.slice(-1).toLowerCase():e.key.toLowerCase()
 on(window,'keydown',e=>{
  if(e.target.matches?.('input,textarea,select')||e.ctrlKey||e.metaKey)return
  const pane=el.closest('.model-pane')
  if(pane&&document.querySelectorAll('.model-pane').length>1&&!pane.classList.contains('active'))return
  const k=keyName(e)
  if(walking&&actionKey(k)){e.preventDefault();if(!e.repeat)motion.start(actionKey(k));return}
  if(k==='escape'){if(nested)exit();else setView(0)}
  if(walking&&/^(w|a|s|d|shift|arrowup|arrowdown|arrowleft|arrowright)$/.test(k)){keys.add(k);e.preventDefault()}
 })
 on(window,'keyup',e=>keys.delete(keyName(e)));on(window,'blur',()=>keys.clear())
 function snapshot(){return {valley:true,kaifu:true,stage,currentView,walking,pos:pos.toArray(),pan,pitch,distance,camera:camera.position.toArray(),aim:ctl.target.toArray()}}
 function restore(s){
  if(!s?.kaifu||(s.stage??10)!==stage)return
  setView(s.walking?2:s.currentView||0)
  if(s.walking){pos.fromArray(s.pos);pan=s.pan;pitch=s.pitch;distance=s.distance;actual=0;walk(0)}
  else{camera.position.fromArray(s.camera);ctl.target.fromArray(s.aim);ctl.update()}
  changed=true
 }
 function show(item={}){
  size();setView(nested?2:0);draw()
  if(nested){canvas.tabIndex=-1;canvas.focus({preventScroll:true})}
  else{
   item.tris=renderer.info.render.triangles.toLocaleString('en-US');item.dim='独立院落';item.img=canvas.toDataURL('image/webp',.8)
  }
  frame=requestAnimationFrame(tick)
  return true
 }
 function destroy(){
  dead=true;abort.abort();observer.disconnect();cancelAnimationFrame(frame);ctl.dispose();hero.dispose()
  root.traverse(o=>{o.dispose?.();o.geometry?.dispose();o.material?.map?.dispose();o.material?.dispose()})
  sun.shadow.dispose();renderer.dispose();renderer.forceContextLoss();ui.remove()
 }
 return {init:size,show,destroy,snapshot,restore,mode:setView,isValley:true,zoom,look:resize,reset:resize,
  clips:()=>[],paletteRows:()=>rows,applyPalette(v){changed=true;return apply(v)},
  pause(){cam.paused=paused=!paused},spin(){return spinning=!spinning},light(){flip*=-1;shadows(true);changed=true},
  edges(){cam.wire=!cam.wire;root.traverse(m=>{if(m.isMesh)m.material.wireframe=cam.wire});changed=true}}
}
