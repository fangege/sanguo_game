import {readFileSync as read,writeFileSync as write,mkdirSync} from 'node:fs'
import {gzipSync} from 'node:zlib'
import {compile} from '@vue/compiler-dom'
import {build} from 'esbuild'
mkdirSync('out',{recursive:true})
write('src/template.js',compile(read('src/ui.html','utf8'),{mode:'module'}).code)
await build({entryPoints:['src/main.js'],bundle:true,minify:true,legalComments:'inline',outfile:'out/gallery.js',define:{'process.env.NODE_ENV':'"production"',__VUE_OPTIONS_API__:'false',__VUE_PROD_DEVTOOLS__:'false',__VUE_PROD_HYDRATION_MISMATCH_DETAILS__:'false'}})
const pack={}
for(const id of ['CITY-001','CITY-002','CITY-003']){
 const bytes=gzipSync(read('assets/'+id+'.glb'),{level:9})
 pack[id]=bytes.toString('base64')
 write('out/'+id+'.glb.gz',bytes)
}
const header='<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>三国美术馆 · 城防建筑</title><style>'+read('src/style.css')+'</style><div id="app"></div>'
write('out/index.html',header+'<script src="/gallery.js?v=1.0.1"></script></html>')
for(const f of ['index.html','gallery.js'])write('out/'+f+'.gz',gzipSync(read('out/'+f),{level:9}))
write('out/Sanguo-Gallery-V1.html',header+'<script>window.pack='+JSON.stringify(pack)+'</script><script>'+read('out/gallery.js','utf8').replaceAll(/<\/script/gi,'<\\/script')+'</script></html>')
