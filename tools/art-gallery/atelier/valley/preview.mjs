import {build} from 'esbuild'
import {readFileSync as read,writeFileSync as write} from 'node:fs'
const js=await build({entryPoints:['atelier/valley/review.js'],bundle:true,minify:true,write:false,legalComments:'inline'})
const pack={'SCENE-001':read('out/SCENE-001.glb.gz').toString('base64')}
const content='<script>window.pack='+JSON.stringify(pack)+'</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script>'
write('out/青溪谷-青绿沙盘2.0.html',read('atelier/valley/review.html','utf8').replace('<!-- scene -->',()=>content))
