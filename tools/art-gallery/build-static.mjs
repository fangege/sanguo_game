import {assemble} from './src/assemble.mjs'
import {withSound} from './sound/build.mjs'
import {readFileSync as read,writeFileSync as write,mkdirSync} from 'node:fs'
import {withMawangdui} from './src/mawangdui-record.mjs'
const catalog=withMawangdui(JSON.parse(read('catalog.json','utf8')))
// Large scenes remain private. Upload two chunks and reconstruct only after authentication.
const sceneFile='SCENE-002.glb.gz'
const payload=read('out/'+sceneFile),mid=Math.ceil(payload.length/2)
write('out/'+sceneFile+'.1',payload.subarray(0,mid))
write('out/'+sceneFile+'.2',payload.subarray(mid))
let s=read('worker.mjs','utf8')
s=s.replace("import app from './gallery.js.gz'\nimport html from './index.html.gz'\n// @catalog","const models=new Map("+JSON.stringify(catalog.flatMap(m=>[[m.id,{key:m.id+'@v'+m.version,base:m.recipeBase,data:m.cast||m.procedural?undefined:(m.model||m.id)+'.glb.gz'}],...(m.references||[]).filter(r=>r.id!==m.id).map(r=>[r.id,{key:null,base:m.recipeBase,data:m.cast?undefined:(m.model||m.id)+'.glb.gz'}])]))+")")
 .replace("charset=utf-8',html]","charset=utf-8','index.html.gz']")
 .replace("charset=utf-8',app]","charset=utf-8','gallery.js.gz']")
 .replace('async fetch(request,{DB})','async fetch(request,{DB,ASSETS})')
 .replace('// @assemble',assemble.toString())
 .replace("async file=>new Blob([file]).stream().pipeThrough(new DecompressionStream('gzip'))",`async file=>{
   if(file==='SCENE-002.glb.gz'){
    const parts=await Promise.all(['.1','.2'].map(suffix=>ASSETS.fetch(new Request(new URL('/_private/'+file+suffix,url.origin)))))
    if(parts.some(a=>!a.ok||!a.body))return null
    const chunks=await Promise.all(parts.map(a=>a.arrayBuffer()))
    return new Blob(chunks).stream().pipeThrough(new DecompressionStream('gzip'))
   }
   const asset=await ASSETS.fetch(new Request(new URL('/_private/'+file,url.origin)))
   return asset.ok&&asset.body?asset.body.pipeThrough(new DecompressionStream('gzip')):null
  }`)
if(!s.includes('ASSETS.fetch')||s.includes('// @catalog')||s.includes('import app'))throw Error('Static Worker template mismatch')
mkdirSync('out',{recursive:true})
// Client-only releases reuse the existing private ASSETS binding unchanged.
// Serve the two compressed client files from the Worker after device checks.
if(process.argv.includes('--client-only')){
 const inline=Object.fromEntries(['index.html.gz','gallery.js.gz',...catalog.filter(m=>m.folder==='长沙乡村库'||m.id==='CS-123').map(m=>m.id+'.glb.gz')].map(f=>[f,read('out/'+f).toString('base64')]))
 s=s.replace("if(file==='SCENE-002.glb.gz')", `if(${JSON.stringify(Object.keys(inline))}.includes(file)){
    const text=atob((${JSON.stringify(inline)})[file])
    return new Blob([Uint8Array.from(text,c=>c.charCodeAt(0))]).stream().pipeThrough(new DecompressionStream('gzip'))
   }
   if(file==='SCENE-002.glb.gz')`)
}
write('out/static-worker.mjs',withSound(s))
