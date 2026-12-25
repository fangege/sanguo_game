// Build a standalone file using the same viewer and private gzip models as production.
import {readFileSync as read,writeFileSync as write} from 'node:fs'
import {build} from 'esbuild'
const list=JSON.parse(read('catalog.json','utf8')).filter(m=>/^ENV-0(?:49|5[0-4])$/.test(m.id))
if(list.length!==6)throw Error('Missing karst catalog records')
const pack=Object.fromEntries(list.map(m=>[m.id,read('out/'+m.id+'.glb.gz').toString('base64')]))
const js=await build({entryPoints:['src/main.js'],bundle:true,minify:true,legalComments:'inline',write:false,define:{__BOUGHS__:JSON.stringify(''),'process.env.NODE_ENV':'"production"',__VUE_OPTIONS_API__:'false',__VUE_PROD_DEVTOOLS__:'false',__VUE_PROD_HYDRATION_MISMATCH_DETAILS__:'false'},plugins:[{name:'karst-preview',setup(b){b.onLoad({filter:/[/\\]catalog\.json$/},()=>({contents:JSON.stringify(list),loader:'json'}))}}]})
const header=read('out/index.html','utf8').split('<script src=')[0]
write('out/喀斯特六峰.html',header+'<script>window.pack='+JSON.stringify(pack)+'</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script></html>')
