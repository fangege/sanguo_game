import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js'
import {OrbitControls} from 'three/addons/controls/OrbitControls.js'
async function setup(){
 const poster=location.hash==='#poster',buttons=[...document.querySelectorAll('nav button')]
 if(poster)document.body.classList.add('poster')
 const bytes=Uint8Array.from(atob(window.frost),c=>c.charCodeAt(0))
 const buf=await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
 const s=new T.Scene(),{scene:o,animations}=await new GLTFLoader().parseAsync(buf,'')
 const r=new T.WebGLRenderer({antialias:true,alpha:true})
 r.setPixelRatio(Math.min(devicePixelRatio,2))
 const stage=document.querySelector('#stage')
 stage.append(r.domElement)
 const pm=new T.PMREMGenerator(r),room=new RoomEnvironment()
 s.environment=pm.fromScene(room,.04).texture
 room.dispose();pm.dispose()
 s.environmentIntensity=.48
 s.add(o,new T.HemisphereLight(0xfaf6ff,0xc3b6af,.59))
 for(const [x,y,z,p,t] of [[4,8,5,2.15,0xffecd4],[-4,4,-4,3.35,0xc3d9ff],[2,2,-6,.86,0xffce9a]]){
  let l=new T.DirectionalLight(t,p);l.position.set(x,y,z);s.add(l)
 }
 const V=T.Vector3,c=new T.OrthographicCamera(-1,1,1,-1,.02,90),ctl=new OrbitControls(c,r.domElement)
 ctl.enablePan=false;ctl.minZoom=.4;ctl.maxZoom=6;ctl.autoRotateSpeed=1.6
 const mixer=new T.AnimationMixer(o)
 const gaze=o.getObjectByName('J_gaze'),focus=new T.Vector3(),offset=new T.Vector3()
 const [clip,play,seek,speed]=['clip','play','seek','speed'].map(id=>document.getElementById(id))
 let playing=!poster,action,time=0
 o.traverse(n=>{if(n.isSkinnedMesh)n.frustumCulled=false})
 animations.forEach((a,i)=>clip.add(new Option(a.name,i)))
 function setPlaying(on){
  playing=on;play.textContent=on?'暂停':'播放';prev=0;draw()
 }
 function change(){
  mixer.stopAllAction()
  const anim=animations[Number(clip.value)]
  action=mixer.clipAction(anim).reset().setLoop(T.LoopOnce,1).play()
  action.clampWhenFinished=true;action.paused=true
  time=0
  action.time=time;mixer.update(0)
  setPlaying(!poster)
  select(mode)
 }
 play.onclick=()=>setPlaying(!playing)
 clip.onchange=change
 seek.oninput=()=>{
  setPlaying(false)
  time=Number(seek.value)/1000*action.getClip().duration
 }
 document.addEventListener('visibilitychange',()=>{prev=0})
 const scholar=window.heroId==='HERO-403',warrior=window.heroId==='HERO-402'
 const angles=[scholar?[-1,.148,.325]:[1,.156,.68],[1,.04,0],[0,.09,1],[-.72,.22,-1],[.38,.035,1]]
 let mode=window.heroId==='HERO-401'?4:0,frame,prev=0,color=0
 function draw(){
  if(frame)return
  frame=requestAnimationFrame(t=>{
   const dt=prev?Math.min(.1,(t-prev)/1000):0
   const len=action.getClip().duration
   if(playing)time=(time+dt*Number(speed.value))%len
   action.time=time;mixer.update(0)
   seek.value=Math.round(1000*time/len)
   if(mode===4){
    gaze.getWorldPosition(focus)
    focus.y+=.225;focus.z+=.048
    offset.subVectors(focus,ctl.target)
    c.position.add(offset);ctl.target.copy(focus)
   }
   if(ctl.autoRotate)ctl.update(dt)
   r.render(s,c);prev=t;frame=0
   if(playing||ctl.autoRotate)draw()
  })
 }
 ctl.addEventListener('change',draw)
 function spin(on){
  ctl.autoRotate=on
  buttons[5].setAttribute('aria-pressed',String(on));draw()
 }
 ctl.addEventListener('start',()=>spin(false))
 function select(i){
  spin(false);mode=i
  buttons.slice(0,5).forEach((b,k)=>b.setAttribute('aria-pressed',String(i===k)))
  const w=stage.clientWidth,h=stage.clientHeight,a=w/h,dir=new V(...angles[i]).normalize()
  r.setSize(w,h)
  // Keep all hooves and the lance in frame across each clip, including the apex.
  const pose=animations[Number(clip.value)].name
  const rear=pose==='扬蹄',hit=pose==='受击',stab=pose==='突刺'
  const span=scholar?(rear?4.05:3.12):warrior?(rear?5:4.16):rear?4.55:hit?3.95:3.34
  const ui=poster?0:document.querySelector('#playback').getBoundingClientRect().height+
   h-document.querySelector('#playback').getBoundingClientRect().bottom
  const usable=Math.max(.5,1-ui/h)
  let height=Math.max((i===2?3.32:scholar?5.23:warrior?6.92:rear?5.76:6.39)/(.96*a),span/((poster ? .855:.88)*usable))
  ctl.target.set(0,span/2-height*(1-usable)*.49,scholar?-.12:rear?0:stab ? .475:.345)
  document.body.classList.toggle('zoom',i===4)
  if(i===4)height=Math.max((poster ? .875 : .99)/usable,.705/a)
  const floor=50-100*ctl.target.y/height
  document.querySelector('#ground').style.bottom=(floor-5)+'%'
  c.position.copy(ctl.target).addScaledVector(dir,16)
  Object.assign(c,{left:-a*height/2,right:a*height/2,top:height/2,bottom:-height/2,zoom:1})
  c.updateProjectionMatrix();ctl.update();draw()
 }
 buttons.slice(0,5).forEach((b,i)=>b.onclick=()=>select(i))
 buttons[5].onclick=()=>spin(!ctl.autoRotate)
 const sets=[scholar?['193545','183339','24747a']:warrior?['911619','2a161a','d63f22']:['203b85','142043','416bc1'],['8b2035','410e1c','c34448'],['10686d','0e343f','28a69d']]
 buttons[6].onclick=()=>{
  color=(color+1)%sets.length
  o.traverse(n=>{
   if(!n.isMesh)return
   const k=(scholar?['纶巾 · 深黛','云边','衣带']:['披风','内衬','绒里']).findIndex(s=>n.material.name.startsWith(s))
   if(k!==-1)n.material.color.set('#'+sets[color][k])
  })
  draw()
 }
 window.addEventListener('resize',()=>select(mode))
 if(location.hash==='#run'){mode=0;clip.value='2'}
 change()
 document.querySelector('#err').remove()
}
setup().catch(e=>{
 console.error(e)
 document.querySelector('#err').textContent='请使用支持 WebGL 2 的新版浏览器打开'
})
