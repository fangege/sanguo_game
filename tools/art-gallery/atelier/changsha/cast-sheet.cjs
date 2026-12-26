// Render the live meshes with their in-game skinning, without a terrain load.
const {chromium}=require('playwright')
const {build}=require('esbuild')
const assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
 const p=await b.newPage({viewport:{width:1680,height:1260}})
 const errors=[]
 p.on('pageerror',e=>errors.push(e.message))
 await p.setContent(`<style>body{margin:0;background:#f6f2e7;color:#213e3d;font-family:sans-serif}canvas{display:block;width:100%;height:100%}header{box-sizing:border-box;height:94px;padding:24px 48px;display:flex;align-items:center;gap:25px}b{font:600 36px serif;letter-spacing:3px}i{font:18px sans-serif;color:#866135;letter-spacing:3px}small{margin-left:auto;font:18px monospace}section{display:flex;padding:0 40px;height:345px}article{flex:1;position:relative;text-align:center}label{position:absolute;bottom:2px;left:0;right:0;font:24px serif;letter-spacing:3px}hr{border:none;border-top:1px solid #dcd5c1;margin:13px 44px}#scene{position:absolute;inset:0;pointer-events:none}</style><header><b>长沙府 · 街巷与田野</b><i>人物与动物选览</i><small>SCENE-002　 /　 V1.47.0</small></header><hr><section></section><hr><section></section><hr><section></section><div id="scene"></div>`)
 const bundle=await build({stdin:{resolveDir:process.cwd(),contents:`
 import * as T from 'three'
 import {wardrobe} from './src/cast.js'
 const kit=wardrobe()
 const renderer=new T.WebGLRenderer({alpha:true,antialias:true,preserveDrawingBuffer:true})
 renderer.setSize(1680,1260);renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap
 renderer.setScissorTest(true)
 document.getElementById('scene').appendChild(renderer.domElement)
 const animals={水牛:'Buffalo',黄犬:'Dog',鸡:'Rooster',鸭:'Duck',鹅:'Goose'}
 const rows=[['旅人','书院学子','守兵','铁匠','跑堂','药师','街坊长者'],['菜农','插秧妇','牧童','樵夫','汲水人','脚夫','渡工'],Object.keys(animals)]
 window.paint=(direction=1,level=0)=>{
  rows.forEach((jobs,row)=>{
   const parent=document.querySelectorAll('section')[row]; parent.innerHTML=''
   for(const job of jobs)parent.insertAdjacentHTML('beforeend','<article><label>'+job+'</label></article>')
   jobs.forEach((job,i)=>{
    const scene=new T.Scene(),rect=parent.children[i].getBoundingClientRect()
    const animal=animals[job],guard=job==='守兵',boat=job==='渡工'
    const a=animal?kit.beast(animal):kit.person({job,i:[0,1,2,3,4,5,6][i]+row*14})
    if(animal)a.pose(.4+i*.52,true);else a.pose(level,.54,.42,i===1||i===3,job==='铁匠'?'锻铁':job==='渡工'?'撑篙':'')
    const o=a.mesh||a.root
    o.rotation.y=(animal?-.99:[-.52,.4,-.54,-.58,-.38,.42,-.34][i])+(direction===1?0:Math.PI)
    scene.add(o)
    const h=animal?[2.48,1.34,.88,.79,1.2][i]:boat?2.89:guard?2.63:job==='牧童'?2.43:2.13
    const width=h*rect.width/304
    const camera=new T.OrthographicCamera(-width/2,width/2,h/2,-h/2,.01,40)
    camera.position.set(0,h*.45+1.6,10);camera.lookAt(0,h*.45,0)
    const sun=new T.DirectionalLight(0xffedcf,2.4)
    sun.position.set(-4,7,5);sun.castShadow=true
    sun.shadow.mapSize.set(1024,1024);Object.assign(sun.shadow.camera,{left:-2,right:2,top:2,bottom:-2,near:.1,far:22})
    sun.shadow.normalBias=.007;sun.shadow.bias=-.0002
    const rim=new T.DirectionalLight(0xffe6c6,1.84);rim.position.set(3,5,-4)
    const g=new T.Mesh(new T.PlaneGeometry(40,40),new T.ShadowMaterial({opacity:.195,color:0x372217}))
    g.receiveShadow=true;g.rotation.x=-Math.PI/2
    scene.add(sun,rim,g,new T.HemisphereLight(0xfff8ea,0xf5ebdf,1.94))
    const x=Math.round(rect.left),y=Math.round(1260-rect.top-304)
    renderer.setViewport(x,y,Math.round(rect.width),304);renderer.setScissor(x,y,Math.round(rect.width),304)
    renderer.render(scene,camera)
    g.geometry.dispose();g.material.dispose();sun.shadow.dispose()
   })
  })
 }
 window.paint()
 `},bundle:true,write:false,minify:true})
 await p.addScriptTag({content:bundle.outputFiles[0].text})
 for(const [name,view,lod] of [['cast',1,0],['back',-1,0],['mid',1,1]]){
  if(name!=='cast')await p.evaluate(([v,l])=>window.paint(v,l),[view,lod])
  await p.screenshot({path:'out/'+name+'.png'})
 }
 assert.deepEqual(errors,[])
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
