import {assemble} from './src/assemble.mjs'
import {withSound} from './sound/build.mjs'
import {readFileSync as read,writeFileSync as write,mkdirSync} from 'node:fs'
const catalog=JSON.parse(read('catalog.json','utf8'))
let s=read('worker.mjs','utf8')
s=s.replace("import app from './gallery.js.gz'\nimport html from './index.html.gz'\n// @catalog","const models=new Map("+JSON.stringify(catalog.flatMap(m=>[[m.id,{key:m.id+'@v'+m.version,base:m.recipeBase,data:(m.model||m.id)+'.glb.gz'}],...(m.references||[]).filter(r=>r.id!==m.id).map(r=>[r.id,{key:null,base:m.recipeBase,data:(m.model||m.id)+'.glb.gz'}])]))+")")
 .replace("charset=utf-8',html]","charset=utf-8','index.html.gz']")
 .replace("charset=utf-8',app]","charset=utf-8','gallery.js.gz']")
 .replace('async fetch(request,{DB})','async fetch(request,{DB,ASSETS})')
 .replace('// @assemble',assemble.toString())
 .replace("async file=>new Blob([file]).stream().pipeThrough(new DecompressionStream('gzip'))",`async file=>{
   const asset=await ASSETS.fetch(new Request(new URL('/_private/'+file,url.origin)))
   return asset.ok&&asset.body?asset.body.pipeThrough(new DecompressionStream('gzip')):null
  }`)
if(!s.includes('ASSETS.fetch')||s.includes('// @catalog')||s.includes('import app'))throw Error('Static Worker template mismatch')
mkdirSync('out',{recursive:true})
write('out/static-worker.mjs',withSound(s))
