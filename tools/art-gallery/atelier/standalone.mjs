import {readFileSync as read,writeFileSync as write} from 'node:fs'
import {gzipSync} from 'node:zlib'
import {build} from 'esbuild'
const js=await build({entryPoints:['atelier/view.js'],bundle:true,minify:true,write:false,legalComments:'inline'})
const template=read('atelier/view.html','utf8')
for(const {id,name} of JSON.parse(read('catalog.json')).filter(x=>x.portrait&&!x.recipeBase)){
 const [hero,title]=name.split(' · ')
 const bytes=gzipSync(read('assets/'+id+'.glb'),{level:9}).toString('base64')
 write('out/'+id+'.html',template.replaceAll('HERO-401',id).replaceAll('霜锋',hero).replaceAll('银甲枪将',title)
  .replace('<!-- scene -->',()=>'<script>window.heroId="'+id+'";window.frost="'+bytes+'"</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script>'))
}
