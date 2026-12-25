import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js'
import {OrbitControls} from 'three/addons/controls/OrbitControls.js'
async function setup(){
 const poster=location.hash==='#poster',buttons=[...document.querySelectorAll('button')]
 if(poster)document.body.classList.add('poster')
 const bytes=Uint8Array.from(atob(window.frost),c=>c.charCodeAt(0))
 const buf=await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
 const s=new T.Scene(),o=(await new GLTFLoader().parseAsync(buf,'')).scene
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
 const angles=[[1,.183,.68],[1,.04,0],[0,.09,1],[-.72,.22,-1],[.68,.16,1]]
 let mode=0,frame,prev=0,color=0
 function draw(){
  if(frame)return
  frame=requestAnimationFrame(t=>{
   if(ctl.autoRotate)ctl.update(Math.min(.05,(t-prev)/1000))
   r.render(s,c);prev=t;frame=0
   if(ctl.autoRotate)draw()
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
  const u=new V().crossVectors(c.up,dir).normalize(),v=new V().crossVectors(dir,u),p=new V()
  let left=Infinity,right=-Infinity,top=-Infinity,bottom=Infinity
  o.updateMatrixWorld()
  o.traverse(n=>{
   if(!n.isMesh)return
   const pos=n.geometry.attributes.position
   for(let j=0;j<pos.count;j++){
    p.fromBufferAttribute(pos,j).applyMatrix4(n.matrixWorld)
    const x=p.dot(u),y=p.dot(v)
    left=Math.min(left,x);right=Math.max(right,x)
    top=Math.max(top,y);bottom=Math.min(bottom,y)
   }
  })
  let height=Math.max((right-left)/(.92*a),(top-bottom)/(poster?.82:.75))
  ctl.target.copy(u).multiplyScalar((left+right)/2).addScaledVector(v,(top+bottom)/2)
  document.body.classList.toggle('zoom',i===4)
  if(i===4){height=Math.max(1.12,1.33/a);ctl.target.set(0,2.34,.525)}
  const floor=50-50*(top-bottom)/height
  document.querySelector('#ground').style.bottom=(floor-7)+'%'
  c.position.copy(ctl.target).addScaledVector(dir,16)
  Object.assign(c,{left:-a*height/2,right:a*height/2,top:height/2,bottom:-height/2,zoom:1})
  c.updateProjectionMatrix();ctl.update();draw()
 }
 buttons.slice(0,5).forEach((b,i)=>b.onclick=()=>select(i))
 buttons[5].onclick=()=>spin(!ctl.autoRotate)
 const sets=[['203b85','142043','416bc1'],['8b2035','410e1c','c34448'],['10686d','0e343f','28a69d']]
 buttons[6].onclick=()=>{
  color=(color+1)%sets.length
  o.traverse(n=>{
   if(!n.isMesh)return
   const k=['披风','内衬','绒里'].findIndex(s=>n.material.name.startsWith(s))
   if(k!==-1)n.material.color.set('#'+sets[color][k])
  })
  draw()
 }
 window.addEventListener('resize',()=>select(mode))
 select(0)
 document.querySelector('#err').remove()
}
setup().catch(e=>{
 console.error(e)
 document.querySelector('#err').textContent='请使用支持 WebGL 2 的新版浏览器打开'
})
