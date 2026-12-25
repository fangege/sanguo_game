// Build the standalone review edition after the normal gallery build.
import fs from 'node:fs'
import {build} from 'esbuild'
const models=JSON.parse(fs.readFileSync('catalog.json','utf8')).filter(m=>/^HEX-04[3-9]$/.test(m.id))
if(models.length!==7)throw Error('Expected all seven medium units')
const pack=Object.fromEntries(models.map(m=>[m.id,fs.readFileSync('out/'+m.id+'.glb.gz','base64')]))
const {outputFiles:[bundle]}=await build({
 entryPoints:['src/main.js'],bundle:true,write:false,minify:true,legalComments:'inline',
 define:{'process.env.NODE_ENV':'"production"',__VUE_OPTIONS_API__:'false',__VUE_PROD_DEVTOOLS__:'false',__VUE_PROD_HYDRATION_MISMATCH_DETAILS__:'false'},
 plugins:[{name:'seven-units',setup(b){b.onLoad({filter:/[/]catalog[.]json$/},()=>({contents:JSON.stringify(models),loader:'json'}))}}]
})
const header=fs.readFileSync('out/index.html','utf8').split('<script src=')[0].replace('三国资源馆 · 模型库','英雄纪元 · 中精度兵种')
const source=bundle.text.replaceAll(/<\/script/gi,'<\\/script').replaceAll('sanguo.gallery.','sanguo.medium.')
fs.writeFileSync('out/HeroEra-Medium.html',header+'<script>window.pack='+JSON.stringify(pack)+'</script><script>'+source+'</script></html>')
