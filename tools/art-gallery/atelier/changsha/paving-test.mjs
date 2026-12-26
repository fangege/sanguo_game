import {build} from 'esbuild'
import {chromium} from 'playwright'
import {readFileSync as read, writeFileSync as write} from 'node:fs'
import {cityAssets} from '../../src/changsha.js'
import assert from 'node:assert/strict'
// Each render uses exactly the same projection, weather, paused scene and terrain.
const poses={
 cross:[577.3,570.4,.022,1.022,.939,.03],
 lane:[582.3,557.5,-.295,.58,.68,.054],
 court:[578,585,.25,1.5,1.24,.04],
 street:[565.45,580.6,-.23,.56,.78,.062],
 shop:[566.9,578.92,-.136,.122,.355,.072],
 port:[553.6,570.6,-1.03,.62,.48,.06],
 east:20,west:21,north:22,tombs:23,village:24,
 herb:19,smith:15,food:16,grain:17,sail:18,
 town:0,river:2,hill:3
}
const prefix=process.argv[2]||'paved'
const code=await build({stdin:{resolveDir:process.cwd(),contents:`
import {valleyViewer} from './src/valley.js'
import {visits} from './src/changsha.js'
const v=valleyViewer(document.body,{},'SCENE-002')
v.init();v.reset();v.pause()
v.show({id:'SCENE-002'}).then(()=>{
 window.pose=p=>{
  if(typeof p==='number')v.mode(p)
  else {visits[0]=['太平街',...p];v.mode(6)}
 }
}).catch(e=>console.error(e))`},write:false,bundle:true,minify:true})
const pack=Object.fromEntries(['SCENE-002',...cityAssets].map(id=>[id,read('out/'+id+'.glb.gz').toString('base64')]))
const html='out/paving-'+prefix+'.html'
write(html,'<!doctype html><meta charset="UTF-8"><style>body{margin:0;width:100vw;height:100vh;overflow:hidden}</style><body><script>window.pack='+JSON.stringify(pack)+'</script><script>'+code.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script>')
const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
try{
 const p=await b.newPage({viewport:{width:1092,height:691}}),errs=[]
 p.setDefaultTimeout(155000)
 p.on('pageerror',e=>{errs.push(e.message);console.log(String(e).slice(0,320))})
 p.on('console',m=>{if(m.type()==='error'){errs.push(m.text());console.log(m.text().slice(-800))}})
 await p.goto('file://'+process.cwd()+'/'+html)
 await p.waitForFunction(()=>!!window.pose)
 for(const name of (process.argv.length>3?process.argv.slice(3):Object.keys(poses))){
  await p.evaluate(p=>{window.pose(p);return new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r())))},poses[name])
  await p.screenshot({path:'out/'+prefix+'-'+name+'.jpg',quality:96})
  console.log('PASS',name)
 }
 assert.deepEqual(errs,[])
}finally{await b.close()}
