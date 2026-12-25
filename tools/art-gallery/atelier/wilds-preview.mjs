// Build the private review file from the same code and gzip assets as the gallery.
import {readFileSync as read,writeFileSync as write} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {build} from 'esbuild'
const all=JSON.parse(read('catalog.json'))
const list=['045','046','001','026','038','039'].map(n=>all.find(m=>m.id==='ENV-'+n))
const pack=Object.fromEntries(list.map(m=>[m.id,read('out/'+m.id+'.glb.gz').toString('base64')]))
const leaves=execFileSync('convert',['../../art/hero_boughs.webp','-resize','768x384','-quality','85','webp:-'])
const js=await build({
 entryPoints:['src/main.js'],bundle:true,minify:true,legalComments:'inline',write:false,
 define:{__BOUGHS__:JSON.stringify('data:image/webp;base64,'+leaves.toString('base64')),
 'process.env.NODE_ENV':'"production"',__VUE_OPTIONS_API__:'false',
 __VUE_PROD_DEVTOOLS__:'false',__VUE_PROD_HYDRATION_MISMATCH_DETAILS__:'false'},
 plugins:[{name:'preview',setup(b){b.onLoad({filter:/[/\\]catalog\.json$/},()=>({contents:JSON.stringify(list),loader:'json'}))}}]
})
const header=read('out/index.html','utf8').split('<script src=')[0]
write('out/古樟与牧马.html',header+'<script>window.pack='+JSON.stringify(pack)+'</script><script>'+
 js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script></html>')
