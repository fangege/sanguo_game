import {execFileSync} from 'node:child_process'
import {withSound} from './sound/build.mjs'
import {readFileSync as read,writeFileSync as write,mkdirSync} from 'node:fs'
import {gzipSync,gunzipSync} from 'node:zlib'
import {compile} from '@vue/compiler-dom'
import {build} from 'esbuild'
mkdirSync('out',{recursive:true})
write('src/template.js',compile(read('src/ui.html','utf8'),{mode:'module'}).code)
// Use a compact copy of the existing game foliage in the private bundle.
const leaves=execFileSync('convert',['../../art/hero_boughs.webp','-resize','768x384','-quality','85','webp:-'])
await build({entryPoints:['src/main.js'],bundle:true,minify:true,legalComments:'inline',outfile:'out/gallery.js',define:{__BOUGHS__:JSON.stringify('data:image/webp;base64,'+leaves.toString('base64')),'process.env.NODE_ENV':'"production"',__VUE_OPTIONS_API__:'false',__VUE_PROD_DEVTOOLS__:'false',__VUE_PROD_HYDRATION_MISMATCH_DETAILS__:'false'}})
const catalog=JSON.parse(read('catalog.json','utf8'))
const pack={}
const ids=new Set(),assets=new Map(),imports=[],records=[]
for(const [i,m] of catalog.entries()){
 if(!/^[A-Z]{2,12}-[0-9]{3,}$/.test(m.id)||ids.has(m.id)||!m.name?.trim()||!m.folder?.trim()||!Number.isSafeInteger(m.version)||m.version<1)throw Error('Invalid or duplicate catalog entry: '+m.id)
 ids.add(m.id)
 const asset=m.model||m.id
 if(!/^[A-Z]{2,12}-[0-9]{3,}$/.test(asset))throw Error('Invalid asset '+asset)
 if(!assets.has(asset)){
  assets.set(asset,'model'+i)
  imports.push("import model"+i+" from './"+asset+".glb.gz'")
 }
 records.push("[ '"+m.id+"', {key:'"+m.id+"@v"+m.version+"',data:"+assets.get(asset)+"} ]")
 for(const ref of m.references||[]){
  if(ref.id===m.id)continue
  if(!/^[A-Z]{2,12}-[0-9]{3,}$/.test(ref.id)||ids.has(ref.id))throw Error('Invalid legacy ID '+ref.id)
  ids.add(ref.id)
  records.push("[ '"+ref.id+"', {key:null,data:"+assets.get(asset)+"} ]")
 }

}
write('out/worker.mjs',withSound(read('worker.mjs','utf8')).replace('// @catalog',imports.join('\n')+'\nconst models=new Map(['+records.join(',')+'])'))

for(const id of assets.keys()){
 const bytes=process.env.REUSE_MODELS==='1'?read('out/'+id+'.glb.gz'):gzipSync(read('assets/'+id+'.glb'),{level:9})
 const raw=gunzipSync(bytes);if(raw.readUInt32LE(0)!==0x46546c67||raw.readUInt32LE(8)!==raw.length)throw Error('Invalid GLB: '+id)
 pack[id]=bytes.toString('base64')
 if(process.env.REUSE_MODELS!=='1')write('out/'+id+'.glb.gz',bytes)
}
const header='<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>三国资源馆 · 模型库</title><style>'+read('src/style.css')+'</style><div id="app"></div>'
write('out/index.html',header+'<script src="/gallery.js?v=1.16.0"></script></html>')
for(const f of ['index.html','gallery.js'])write('out/'+f+'.gz',gzipSync(read('out/'+f),{level:9}))
write('out/Sanguo-Gallery-V1.html',header+'<script>window.pack='+JSON.stringify(pack)+'</script><script>'+read('out/gallery.js','utf8').replaceAll(/<\/script/gi,'<\\/script')+'</script></html>')

