import {build} from 'esbuild'
import {writeFileSync,mkdirSync} from 'node:fs'
const source=`import {mawangdui} from './src/mawangdui.js'
const viewer=mawangdui(document.body,{});viewer.show();window.view=viewer`
const js=(await build({stdin:{contents:source,resolveDir:process.cwd()},bundle:true,minify:true,write:false})).outputFiles[0].text
mkdirSync('out',{recursive:true})
writeFileSync('out/马王堆一号汉墓.html','<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>马王堆一号汉墓</title><body style="margin:0"><script>'+js.replaceAll(/<\/script/gi,'<\\/script')+'</script></body></html>')
