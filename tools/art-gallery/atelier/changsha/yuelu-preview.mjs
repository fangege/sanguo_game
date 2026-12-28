import {build} from 'esbuild'
import {writeFileSync,mkdirSync} from 'node:fs'
mkdirSync('out',{recursive:true})
for(const [stage,title] of [[8,'岳麓书院'],[9,'麓山寺']]){
 const source=`import {templeViewer} from './src/kaifu-view.js'
 const viewer=templeViewer(document.body,{},null,${stage});viewer.init();viewer.show();window.view=viewer`
 const js=(await build({stdin:{contents:source,resolveDir:process.cwd()},bundle:true,minify:true,write:false})).outputFiles[0].text
 writeFileSync('out/'+title+'.html','<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>'+title+' · 长沙府</title><body style="margin:0"><script>'+js.replaceAll(/<\/script/gi,'<\\/script')+'</script></html>')
}
