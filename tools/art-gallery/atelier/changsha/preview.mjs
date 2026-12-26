import './prepare-cast.mjs'
import {cityAssets} from '../../src/changsha.js'
import {build} from 'esbuild'
import {readFileSync as read,writeFileSync as write} from 'node:fs'
const js=await build({entryPoints:['atelier/changsha/review.js'],bundle:true,minify:true,write:false,legalComments:'inline'})
const pack=Object.fromEntries(['SCENE-002',...cityAssets].map(id=>[id,read('out/'+id+'.glb.gz').toString('base64')]))
const content='<script>window.pack='+JSON.stringify(pack)+'</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script>'
write('out/长沙山水.html',read('atelier/changsha/review.html','utf8').replace('<!-- scene -->',()=>content))
