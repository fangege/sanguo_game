// Local review copies never call the hosted review API.
import {readFileSync as read,writeFileSync as write,mkdirSync} from 'node:fs'
import {withSound} from './build.mjs'

const bundle=JSON.parse(withSound('// @sound').slice('const sound='.length))
function offlineAPI(bundle){
  const store='sanguo-sound-reviews-v1'
  const readHistory=()=>JSON.parse(localStorage.getItem(store)||'[]')
  return async (path,opts)=>{
    if(path==='catalog')return Response.json(bundle.catalog)
    if(path.startsWith('file/')){
      const bytes=Uint8Array.from(atob(bundle.clips['/sounds/'+path]),c=>c.charCodeAt(0))
      return new Response(bytes)
    }
    const reviews=readHistory()
    if(opts){
      const row=JSON.parse(opts.body)
      if((reviews.find(r=>r.asset===row.asset)?.seq||0)!==row.base)throw Object.assign(Error('记录已更新'),{code:409})
      reviews.unshift({...row,seq:(reviews[0]?.seq||0)+1,updated:new Date().toISOString().slice(0,19)})
      localStorage.setItem(store,JSON.stringify(reviews))
      return Response.json({reviews:reviews.filter(r=>r.asset===row.asset)})
    }
    return Response.json({reviews})
  }
}
const data=JSON.stringify({catalog:bundle.catalog,clips:bundle.clips}).replaceAll('<','\\u003c')
const standalone='window.localSoundAPI=('+offlineAPI.toString()+')('+data+');\n'+bundle.app
const html=bundle.html.replace('<a href="/">模型库</a>','')
  .replace('href="/sounds"','href="#"')
  .replace('私有馆藏','离线试听')
  .replace('音效审核','本机审核')
  .replace('<div class="panel">','<div class="panel"><p>离线试听 · 审核仅存本机浏览器，可导出备份。</p>')
  .replace('<script src="/sounds/app.js"></script>',()=>'<script>'+standalone.replaceAll(/<\/script/gi,'<\\/script')+'</script>')
mkdirSync('out',{recursive:true})
write('out/Sanguo-SFX-V1.13.1.html',html)
