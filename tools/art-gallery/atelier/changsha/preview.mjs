import {build} from 'esbuild'
import {readFileSync as read,writeFileSync as write} from 'node:fs'
const js=await build({entryPoints:['atelier/changsha/review.js'],bundle:true,minify:true,write:false,legalComments:'inline'})
const pack=Object.fromEntries(['SCENE-002','CITY-001','CITY-002','CITY-003','SCENE-001','ENV-032','ENV-012'].map(id=>[id,read('out/'+id+'.glb.gz').toString('base64')]))
const content='<script>window.pack='+JSON.stringify(pack)+'</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script>'
write('out/长沙山水.html',read('atelier/changsha/review.html','utf8').replace('<!-- scene -->',()=>content))
