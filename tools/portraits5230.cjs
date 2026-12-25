// Usage: CHROME=/path/to/chromium node tools/portraits5230.cjs /private/gallery
const {chromium}=require('playwright'),fs=require('node:fs'),path=require('node:path')
const directory=path.resolve(process.argv[2])
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader','--disable-dev-shm-usage']})
 try{
 const p=await b.newPage()
 await p.route('http://local/**',route=>{
  const file=new URL(route.request().url()).pathname
  if(file==='/')return route.fulfill({contentType:'text/html',body:'<script type="importmap">{"imports":{"three":"/node_modules/three/build/three.module.js","three/addons/":"/node_modules/three/examples/jsm/"}}</script>'})
  if(!/^\/(node_modules\/three\/[\w./-]+\.js|assets\/HERO-\d+\.glb)$/.test(file))return route.abort()
  return route.fulfill({path:path.join(directory,file)})
 })
 await p.goto('http://local/')
 await p.evaluate(async()=>{
  const T=await import('three'),{GLTFLoader}=await import('three/addons/loaders/GLTFLoader.js'),{RoomEnvironment}=await import('three/addons/environments/RoomEnvironment.js')
  const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true})
  r.setSize(320,320)
  const room=new T.PMREMGenerator(r).fromScene(new RoomEnvironment(),.04).texture
  const canvas=document.createElement('canvas');canvas.width=canvas.height=320
  const ctx=canvas.getContext('2d'),grad=ctx.createRadialGradient(160,130,15,160,160,226)
  grad.addColorStop(0,'#706054');grad.addColorStop(1,'#172131')
  window.renderPortrait=async id=>{
   const glb=await new GLTFLoader().loadAsync('/assets/'+id+'.glb')
   const scene=new T.Scene(),civil=glb.animations.length===10
   scene.environment=room;scene.environmentIntensity=.46
   ctx.fillStyle=grad;ctx.fillRect(0,0,320,320)
   scene.background=new T.CanvasTexture(canvas);scene.background.colorSpace=T.SRGBColorSpace
   scene.add(glb.scene,new T.HemisphereLight(0xfaf6ff,0xc3b6af,.65))
   for(const [x,y,z,p,t] of [[4,6,5,2.25,0xffeedc],[-4,3,-4,3.42,0xb0d9ff],[2,4,-5,1.65,0xffcb90],[.4,.1,6,.57,0xffe9d9]]){
    let l=new T.DirectionalLight(t,p);l.position.set(x,y,z);scene.add(l)
   }
   const mixer=new T.AnimationMixer(glb.scene)
   mixer.clipAction(glb.animations[0]).play();mixer.update(0)
   glb.scene.updateMatrixWorld(true)
   const pos=glb.scene.getObjectByName('J_gaze').localToWorld(new T.Vector3(0,.18,.057))
   const c=new T.OrthographicCamera(-.391,.391,.391,-.391,.01,50)
   c.position.copy(pos).add(new T.Vector3(civil?3.6:5,.6,11));c.lookAt(pos)
   r.render(scene,c)
   const url=r.domElement.toDataURL('image/jpeg',.93)
   glb.scene.traverse(n=>{n.geometry?.dispose();n.material?.map?.dispose();n.material?.dispose()})
   scene.background.dispose()
   return url.split(',')[1]
  }
 })
 for(const {id} of JSON.parse(fs.readFileSync(path.join(directory,'catalog.json')))){
  if(!id.startsWith('HERO-'))continue
  const data=await p.evaluate(id=>window.renderPortrait(id),id)
  fs.writeFileSync('game/gallery/'+id+'-portrait.bin',Buffer.from(data,'base64'));console.log(id)
 }
 }finally{await b.close()}
})()
