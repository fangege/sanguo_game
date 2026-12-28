import {unpackModel} from './assemble.mjs'
import {finish,scenery} from './finish.js'
import * as T from 'three'
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
import {exhibit} from './exhibit.js'
import {makePalette} from './palette.js'
import {OrbitControls} from 'three/examples/jsm/controls/OrbitControls.js'
export function viewer(el,cam){
 const scene=new T.Scene(),camera=new T.OrthographicCamera(-7,7,7,-7,.1,160)
 const renderer=new T.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true})
 const canvas=renderer.domElement
 el.append(canvas);renderer.setPixelRatio(Math.min(2,devicePixelRatio))
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap
 const ctl=new OrbitControls(camera,canvas)
 Object.assign(ctl,{minZoom:.42,maxZoom:4,enablePan:false,maxPolarAngle:Math.PI*.4999,autoRotateSpeed:1.8})
 const sun=new T.DirectionalLight(0xfff0d7,2.7),rim=new T.DirectionalLight(0xddeeff,1.15)
 sun.position.set(-7,13,8);rim.position.set(3,6,-7)
 sun.castShadow=true;sun.shadow.mapSize.set(2048,2048)
 Object.assign(sun.shadow.camera,{left:-11,right:11,bottom:-11,top:11,near:.1,far:55})
 Object.assign(sun.shadow,{normalBias:.018,bias:-.00035,radius:3})
 const floor=new T.Mesh(new T.PlaneGeometry(100,100),new T.ShadowMaterial({color:0x45351a,opacity:.24}))
 floor.rotation.x=-Math.PI/2;floor.receiveShadow=true;floor.position.y=-.015
 const env=new T.Group(),hex=new T.Group()
 scene.add(sun,rim,new T.HemisphereLight(0xfff7e9,0xe1d9d3,1.75),floor,env)
 function put(g,color,x,y,z){
  const o=new T.Mesh(g,new T.MeshStandardMaterial({color,flatShading:true}))
  o.position.set(x,y,z);o.receiveShadow=true;o.castShadow=y>0;env.add(o);return o
 }
 put(new T.PlaneGeometry(200,200),0x94a571,0,-.05,0).rotation.x=-Math.PI/2
 put(new T.PlaneGeometry(3.3,90),0xd9b882,0,-.03,0).rotation.x=-Math.PI/2
 for(let i=0;i<42;i++){
  const x=(i%2?1:-1)*(6.5+(i*19%31)/2),z=(i*37%45)-24,h=1.1+(i%6)*.32
  put(new T.CylinderGeometry(.12,.2,h,6),0x664c35,x,h/2,z)
  put(new T.DodecahedronGeometry(h*.54),[0x4b7661,0x386158,0x96a34f,0x50745a][i%4],x,h,z)
 }
 env.add(hex);env.visible=false
 const ring=new T.BufferGeometry().setFromPoints(Array.from({length:6},(_,n)=>new T.Vector3(5.7*Math.sin(n*Math.PI/3),0,5.7*Math.cos(n*Math.PI/3))))
 const line=new T.LineBasicMaterial({color:0xfff4d6,transparent:true,opacity:.7})
 for(let j=-5;j<=5;j++)for(let i=-5;i<=5;i++){
  const o=new T.LineLoop(ring,line);o.position.set(5.7*Math.sqrt(3)*(i+.5*(j%2)),.02,j*8.55);hex.add(o)
 }
 let mixer,action,animations=[],live
 function sample(index,progress){
  if(live){live.sample(index,progress);draw();return}
  if(!mixer||!animations[index])return
  const clip=animations[index]
  if(action?.getClip()!==clip){
   mixer.stopAllAction()
   action=mixer.clipAction(clip)
   action.reset().setLoop(T.LoopOnce,1).play()
   action.clampWhenFinished=true
  }
  action.paused=true
  action.time=clip.duration*progress
  mixer.update(0)
  draw()
 }
 function release(){
  if(mixer){mixer.stopAllAction();mixer.uncacheRoot(model)}
  mixer=action=null;animations=[]
  if(live){live.dispose();live=null;return}
  const skins=new Set()
  model?.traverse(o=>{if(o.skeleton)skins.add(o.skeleton)})
  skins.forEach(o=>o.dispose())
 }
 let palette,model,frame,last=0,stage=0,disposed=false
 const loader=new GLTFLoader()
 let generation=0, targetY=4.05, fit=1, previewDirection
 let portrait=false,head=null
 const focus=new T.Vector3()
 function draw(){
  if(disposed)return
  if(portrait){
   head.localToWorld(live?.portraitBone?focus.set(0,.19,.04):focus.set(0,.195,.073))
   camera.position.sub(ctl.target).add(focus)
   ctl.target.copy(focus)
  }
  renderer.render(scene,camera)
  cam.angle=Math.round(ctl.getAzimuthalAngle()*180/Math.PI);cam.zoom=Math.round(camera.zoom*100)}
 function redraw(){if(disposed)return;if(!frame)frame=requestAnimationFrame(t=>{frame=0;if(ctl.autoRotate){ctl.update(Math.min((t-last)/1000,.05));redraw()}last=t;draw()})}
 ctl.addEventListener('change',redraw)
 function size(){
  if(disposed)return
  const w=el.clientWidth||1,h=el.clientHeight||1,a=w/h,r=Math.max(7.08,7.25/a)
  renderer.setSize(w,h)
  Object.assign(camera,{left:-r*a,right:r*a,top:r,bottom:-r})
  camera.updateProjectionMatrix();redraw()
 }
 const observer=new ResizeObserver(size);observer.observe(el)
 function look(i=0){
  portrait=i===5&&!!head
  if(i===5&&!portrait)i=0
  ctl.maxZoom=portrait?fit*21:fit*4
  const p=[previewDirection||[.61,.48,1],[0,.001,1],[1,.001,0],[0,1,.001],[-.72,.52,-1],[.39,.045,1]][i]
  ctl.target.set(0,stage===2?targetY*.5:targetY,0)
  camera.position.copy(ctl.target).add(new T.Vector3(...p).normalize().multiplyScalar(36))
  camera.zoom=portrait?Math.min(camera.top*2/.774,camera.right*2/.625):fit*[1,.89,.46,.73][stage];camera.updateProjectionMatrix();ctl.update();draw()
 }
 function zoom(d){camera.zoom=T.MathUtils.clamp(camera.zoom*d,fit*.42,ctl.maxZoom);camera.updateProjectionMatrix();redraw()}
 function mode(i){stage=i;env.visible=i!==0;floor.visible=!env.visible;hex.visible=i===3;look()}
 function spin(){ctl.autoRotate=!ctl.autoRotate;redraw();return ctl.autoRotate}
 function edges(){cam.wire=!cam.wire;model?.traverse(o=>{if(o.isMesh)[].concat(o.material||[]).forEach(m=>m.wireframe=cam.wire)});redraw()}
 async function show(it,lod=0,member=0){
  const request=++generation
  let buf
  const exhibitModel=it.cast?exhibit(it.cast,lod,member,redraw,n=>cam.tris=n.toLocaleString('en-US')):null
  if(!exhibitModel&&window.pack){
   buf=await unpackModel(window.pack,it)
  }else if(!exhibitModel){
   const r=await fetch('/models/'+it.id+'.glb')
   if(!r.ok)throw Error('无法读取模型，请刷新登录')
   buf=await r.arrayBuffer()
  }
  if(disposed||request!==generation)return false
  const gltf=exhibitModel||await loader.parseAsync(buf,''),obj=gltf.scene;obj.updateMatrixWorld(true);const b=new T.Box3().setFromObject(obj)
  function dispose(o){const gs=new Set(),ms=new Set(),ts=new Set();o.traverse(n=>{if(n.geometry)gs.add(n.geometry);for(const m of [].concat(n.material||[])){ms.add(m);for(const v of Object.values(m))if(v?.isTexture)ts.add(v)}});gs.forEach(g=>g.dispose());ms.forEach(m=>m.dispose());ts.forEach(t=>t.dispose())}
  if(!exhibitModel)await scenery(obj,it.model||it.id,b)
  if(disposed||request!==generation){dispose(obj);return false}
  if(!exhibitModel)finish(obj,it.model||it.id,b)
  const center=b.getCenter(new T.Vector3()),d=b.getSize(new T.Vector3())
  obj.position.set(-center.x,-b.min.y,-center.z)
  targetY=d.y/2;fit=it.cast?.species?10.7/Math.max(d.y,Math.hypot(d.x,d.z)):12/Math.max(d.x,d.y,d.z,1)
  // Include the apex of the jump and the raised blade in the initial frame.
  if(exhibitModel?.actionHeight){targetY=exhibitModel.actionHeight/2;fit=12/exhibitModel.actionHeight}
  ctl.minZoom=.42*fit;ctl.maxZoom=4*fit
  let count=0
  obj.traverse(o=>{if(o.isMesh){o.castShadow=o.receiveShadow=true;[].concat(o.material||[]).forEach(m=>m.wireframe=!!cam.wire);count+=(o.geometry.index?.count||o.geometry.attributes.position.count)/3}})
  const oldLive=live
  release()
  if(model){scene.remove(model);if(!oldLive)dispose(model)}
  live=exhibitModel
  animations=gltf.animations
  if(animations.length){
   if(!live)mixer=new T.AnimationMixer(obj)
   obj.traverse(o=>{if(o.isSkinnedMesh)o.frustumCulled=false})
   fit*=.91
  }
  head=live?.portraitBone||(it.portrait?obj.getObjectByName('J_gaze'):null)
  previewDirection=it.previewDirection;model=obj;palette=live?.palette||makePalette(model,redraw,it.paletteLabels);scene.add(model);look()
  const thumb=document.createElement('canvas'),len=Math.min(canvas.width,canvas.height)
  thumb.width=336;thumb.height=288
  thumb.getContext('2d').drawImage(canvas,(canvas.width-len)/2,(canvas.height-len*.86)/2,len,len*.86,0,0,336,288)
  it.img=thumb.toDataURL('image/webp',.85)
  cam.tris=count.toLocaleString('en-US')
  cam.dim=[d.x,d.z,d.y].map(v=>v.toFixed(2)).join(' × ')
  if(live)return true
  it.tris=cam.tris;it.mb=(buf.byteLength/1048576).toFixed(2)
  it.dim=[d.x,d.z,d.y].map(v=>v.toFixed(1)).join(' × ')
  return true
 }
 function init(){size()}
 function snapshot(){return {portrait,direction:camera.position.clone().sub(ctl.target).normalize().toArray(),zoom:camera.zoom/fit,stage,wire:!!cam.wire,spin:!!ctl.autoRotate,light:sun.position.x}}
 function restore(state,viewOnly=false){
  if(!state||disposed)return
  if(!viewOnly){mode(state.stage||0);cam.wire=!!state.wire;model?.traverse(o=>{if(o.isMesh)[].concat(o.material||[]).forEach(m=>m.wireframe=cam.wire)});ctl.autoRotate=!!state.spin;cam.spin=ctl.autoRotate;sun.position.x=state.light}
  if(state.portrait&&head)look(5)
  else if(portrait)look(0)
  camera.position.copy(ctl.target).add(new T.Vector3(...state.direction).multiplyScalar(36))
  camera.zoom=T.MathUtils.clamp((state.portrait&&!head)?fit:fit*state.zoom,fit*.42,ctl.maxZoom);camera.updateProjectionMatrix();ctl.update();redraw()
 }
 function reset(){ctl.autoRotate=false;cam.spin=false;cam.wire=false;sun.position.x=-7;mode(0)}
 function destroy(){
  if(disposed)return
  if(live)scene.remove(model)
  release();disposed=true;generation++;observer.disconnect();ctl.dispose()
  if(frame)cancelAnimationFrame(frame)
  const geometries=new Set(),materials=new Set(),textures=new Set()
  scene.traverse(o=>{if(o.geometry)geometries.add(o.geometry);for(const m of [].concat(o.material||[])){materials.add(m);for(const v of Object.values(m))if(v?.isTexture)textures.add(v)}})
  geometries.forEach(g=>g.dispose());materials.forEach(m=>m.dispose());textures.forEach(t=>t.dispose())
  sun.shadow.map?.dispose();renderer.dispose();renderer.forceContextLoss();canvas.remove()
 }

 return {sample,clips:()=>animations.map(({name,duration})=>({name,duration})),init,show,look,zoom,mode,spin,edges,snapshot,restore,reset,destroy,paletteRows:()=>palette?.rows||[],applyPalette:colors=>palette?.apply(colors)||{},light(){sun.position.x*=-1;redraw()}}
}

