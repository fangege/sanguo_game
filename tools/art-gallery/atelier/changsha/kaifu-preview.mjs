// Build the independent page without requiring a private gallery catalog.
import {build} from 'esbuild'
import {writeFileSync,mkdirSync} from 'node:fs'
const source=`import {templeViewer} from './src/kaifu-view.js'
const viewer=templeViewer(document.body,{});viewer.init();viewer.show();window.view=viewer`
const js=(await build({stdin:{contents:source,resolveDir:process.cwd()},bundle:true,minify:true,write:false})).outputFiles[0].text
mkdirSync('out',{recursive:true})
writeFileSync('out/古开福寺.html','<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>古开福寺 · 长沙府</title><body style="margin:0"><script>'+js.replaceAll(/<\/script/gi,'<\\/script')+'</script></html>')
