// Run after the client build. This portable edition contains only the 45 live exhibits.
import {build} from 'esbuild'
import {readFileSync as read,writeFileSync as write} from 'node:fs'
const catalog=JSON.parse(read('catalog.json')).filter(m=>m.cast)
if(catalog.length!==45)throw Error('Check exhibit count')
const assets={name:'cast-only',setup(ctx){
 ctx.onLoad({filter:/template\.js$/},args=>({contents:read(args.path,'utf8').replace('href: "#SCENE-002"', 'title: "SCENE-002"'),loader:'js'}))
 ctx.onLoad({filter:/catalog\.json$/},()=>({contents:JSON.stringify(catalog),loader:'json'}))
}}
const result=await build({entryPoints:['src/main.js'],bundle:true,write:false,plugins:[assets],minify:true,legalComments:'inline',
 define:{__BOUGHS__:'""','process.env.NODE_ENV':'"production"',__VUE_OPTIONS_API__:'false',__VUE_PROD_DEVTOOLS__:'false',__VUE_PROD_HYDRATION_MISMATCH_DETAILS__:'false'}})
const header=read('out/index.html','utf8').split('<script src=')[0]
write('out/长沙府人物与动物.html',header+'<script>window.pack={}</script><script>'+result.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script></html>')
