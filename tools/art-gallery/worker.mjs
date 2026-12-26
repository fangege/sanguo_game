import app from './gallery.js.gz'
import html from './index.html.gz'
// @catalog
// @assemble
// @sound
const soundKeys=new Set(sound.catalog.map(m=>m.id+'@v'+m.version))
const files=new Map([
 ['/',['text/html; charset=utf-8',html]],
 ['/gallery.js',['text/javascript; charset=utf-8',app]]
])
const reviewKeys=new Set()
for(const [id,m] of models){
 if(m.data)files.set('/models/'+id+'.glb',['model/gltf-binary',m.data,models.get(m.base)?.data])
 if(m.key)reviewKeys.add(m.key)
}
const headers={'Cache-Control':'private, no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer','X-Frame-Options':'DENY','Content-Security-Policy':"default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' data: blob:; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"}
const respond=(body,status=200,extra={})=>new Response(body,{status,headers:{...headers,...extra}})
const json=(o,status)=>respond(JSON.stringify(o),status,{'Content-Type':'application/json'})
const hex=b=>Array.from(new Uint8Array(b),n=>n.toString(16).padStart(2,'0')).join('')
const sha=async s=>hex(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(s)))
// Chunked requests may have no Content-Length. Limit bytes while reading either form.
async function readReview(request){
 const limit=4096
 if(Number(request.headers.get('Content-Length'))>limit)return {status:413}
 if(!request.body)return {status:400}
 const reader=request.body.getReader(),buf=new Uint8Array(limit)
 let size=0
 try{
  while(true){
   const {done,value}=await reader.read()
   if(done)break
   if(size+value.byteLength>limit){await reader.cancel();return {status:413}}
   buf.set(value,size);size+=value.byteLength
  }
  return {row:JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(buf.subarray(0,size)))}
 }catch{return {status:400}}
}
export default {
 async fetch(request,{DB}){
  const url=new URL(request.url),path=url.pathname
  if(url.hostname!=='art.huashuogrp.com'||url.protocol!=='https:')return respond('',404)
  const get=request.method==='GET'
  const folders=path==='/_gallery/folders'
  const entrance=path==='/'||path==='/sounds'
  const soundReviews=path==='/sounds/reviews'
  const v2=soundReviews||path==='/_gallery/history-v2'
  const history=v2||path==='/api/reviews'
  if(!get&&(request.method!=='POST'||(!history&&!folders)||request.headers.get('Origin')!==url.origin||request.headers.get('Content-Type')!=='application/json'))return respond('',403)
  const cookie=request.headers.get('Cookie')?.match(/(?:^|; *)__Host-gallery=([a-f0-9]{64})(?:;|$)/)?.[1]
  if(!cookie&&!entrance)return respond('',401)
  const token=cookie||hex(crypto.getRandomValues(new Uint8Array(32)))
  const digest=await sha(token), code=digest.slice(0,24)
  const allowed=cookie&&await DB.prepare("SELECT 1 FROM devices WHERE code=? AND active=1 AND expires>unixepoch()").bind(code).first()
  if(!allowed){
   if(!entrance)return respond('',401)
   const login='<!doctype html><html lang="zh-CN"><meta name="viewport" content="width=device-width,initial-scale=1"><title>三国资源馆 · 设备配对</title><style>body{background:#143c35;color:#f6ecd6;display:grid;place-items:center;min-height:95vh;font:16px/1.9 system-ui}main{max-width:400px;padding:26px}h1{font-family:serif;letter-spacing:5px}code{display:block;background:#0a2c27;text-align:center;padding:15px;font-size:clamp(15px,4.4vw,21px);color:#efd496;user-select:all}a{display:inline-block;color:#153e33;background:#e9d3a2;padding:9px 24px;text-decoration:none;border-radius:5px}</style><main>私人馆藏<h1>三国资源馆</h1><p>首次访问，请将下方设备编号发回项目对话。馆主确认后，使用当前浏览器刷新页面。</p><code>'+code+'</code><p>仅配对自己的浏览器。清除 Cookie 或更换设备后需重新配对。</p><a href="/">已配对，进入馆藏</a></main></html>'
   return respond(path==='/sounds'?login.replace('href="/"','href="/sounds"'):login,200,{'Content-Type':'text/html; charset=utf-8','Set-Cookie':'__Host-gallery='+token+'; Path=/; Max-Age=7776000; HttpOnly; Secure; SameSite=Lax'})
  }
  if(path==='/sounds')return respond(sound.html,200,{'Content-Type':'text/html; charset=utf-8',
   'Content-Security-Policy':headers['Content-Security-Policy']+"; media-src blob:"})
  if(path==='/sounds/catalog')return json(sound.catalog)
  if(path==='/sounds/app.js'||path==='/sounds/nav.js')
   return respond(path.endsWith('app.js')?sound.app:sound.nav,200,{'Content-Type':'text/javascript; charset=utf-8'})
  if(Object.hasOwn(sound.clips,path))
   return respond(Uint8Array.from(atob(sound.clips[path]),c=>c.charCodeAt(0)),200,{'Content-Type':'audio/mpeg'})
  if(folders){
   if(get)return json({entries:(await DB.prepare('SELECT model_id, folder, revision FROM gallery_folders').all()).results})
   const {row,status}=await readReview(request)
   if(status)return respond('',status)
   if(!models.get(row?.id)?.key||!Number.isSafeInteger(row.base)||row.base<0||typeof row.folder!=='string'||row.folder.length>80||row.folder.split('/').some(s=>!s.trim()||s!==s.trim()||s==='.'||s==='..'||/[\\\x00-\x1f]/.test(s)))return respond('',400)
   const stmt=row.base===0
    ?DB.prepare('INSERT OR IGNORE INTO gallery_folders(model_id,folder,revision) VALUES(?,?,1)').bind(row.id,row.folder)
    :DB.prepare('UPDATE gallery_folders SET folder=?, revision=revision+1 WHERE model_id=? AND revision=?').bind(row.folder,row.id,row.base)
   const saved=await stmt.run()
   return saved.meta.changes?json({model_id:row.id,folder:row.folder,revision:row.base+1}):respond('',409)
  }
  if(history){
   function send(rows){
    if(!Array.isArray(rows))return json({error:'history_unavailable'},503)
    return json(v2?{reviews:rows}:rows)
   }
   if(get)return send((await DB.prepare(soundReviews?
    "SELECT * FROM reviews WHERE asset GLOB 'SFX-*' ORDER BY seq DESC":
    "SELECT * FROM reviews WHERE asset NOT GLOB 'SFX-*' ORDER BY seq DESC").all()).results)
   const {row,status}=await readReview(request)
   if(status)return respond('',status)
   if(!row||!(soundReviews?soundKeys:reviewKeys).has(row.asset)||!['revise','approved'].includes(row.state)||typeof row.note!=='string'||row.note.length>500||(!row.note.trim()&&row.state==='revise')||!Number.isSafeInteger(row.base))return respond('',400)
   const [result,h]=await DB.batch([
    DB.prepare('INSERT INTO reviews(asset,state,note) SELECT ?,?,? WHERE COALESCE((SELECT MAX(seq) FROM reviews WHERE asset=?),0)=?').bind(row.asset,row.state,row.note,row.asset,row.base),
    DB.prepare('SELECT * FROM reviews WHERE asset=? ORDER BY seq DESC').bind(row.asset)])
   return result.meta.changes?send(h.results):respond('',409)
  }
  const entry=files.get(path)
  if(!entry)return respond('',404)
  const load=async file=>new Blob([file]).stream().pipeThrough(new DecompressionStream('gzip'))
  let stream=await load(entry[1])
  if(!stream)return respond('',503)
  if(entry[2]){
   const core=await load(entry[2])
   if(!core)return respond('',503)
   stream=assemble(await new Response(core).arrayBuffer(),await new Response(stream).arrayBuffer())
  }
  const body=path==='/'?(await new Response(stream).text()).replaceAll('三国美术馆','三国资源馆').replace('</html>','<script src="/sounds/nav.js"></script></html>'):stream
  return respond(body,200,{'Content-Type':entry[0]})
 }
}
