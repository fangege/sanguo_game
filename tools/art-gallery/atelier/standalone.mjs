import {readFileSync as read,writeFileSync as write} from 'node:fs'
import {gzipSync} from 'node:zlib'
import {build} from 'esbuild'
const bytes=gzipSync(read('assets/HERO-401.glb'),{level:9}).toString('base64')
const js=await build({entryPoints:['atelier/view.js'],bundle:true,minify:true,write:false,legalComments:'inline'})
write('out/HERO-401.html',read('atelier/view.html','utf8').replace('<!-- scene -->',()=>
 '<script>window.frost="'+bytes+'"</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script>'))
