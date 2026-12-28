import {cityAssets} from './src/changsha.js'
import {DatabaseSync} from 'node:sqlite'
import {readFileSync as read} from 'node:fs'
import {strict as assert} from 'node:assert'
import {default as worker} from './out/static-worker.mjs'
const db=new DatabaseSync(':memory:');db.exec(read('schema.sql','utf8'))
const DB={prepare(sql){return {bind(...args){return {run:()=>({meta:db.prepare(sql).run(...args)}),first:()=>db.prepare(sql).get(...args),stmt:()=>sql.startsWith('SELECT')?{results:db.prepare(sql).all(...args)}:{meta:db.prepare(sql).run(...args)}}},all:()=>({results:db.prepare(sql).all()})}},batch(list){return list.map(item=>item.stmt())}}
let accesses=0
const ASSETS={fetch(request){accesses++;const p=new URL(request.url).pathname;assert.match(p,/^\/_private\/[A-Z0-9a-z.-]+\.gz(?:\.[12])?$/);return new Response(read('out/'+p.split('/').pop()))}}
const host='https://art.huashuogrp.com';let cookie=''
const get=(path,origin=host)=>worker.fetch(new Request(origin+path,{headers:cookie?{Cookie:cookie}:{}}),{DB,ASSETS})
import {withMawangdui} from './src/mawangdui-record.mjs'
const catalog=withMawangdui(JSON.parse(read('catalog.json','utf8')))
const focus=process.argv.includes('--changsha')
const required=['SCENE-002','CS-123',...cityAssets]
const verify=focus?catalog.filter(m=>required.includes(m.id)):catalog.filter(m=>!m.cast&&!m.procedural)
if(focus)assert.equal(verify.length,required.length)
const login=await get('/')
assert.equal(login.status,200);const code=(await login.text()).match(/<code>([0-9a-f]+)<\/code>/)[1];cookie=login.headers.get('set-cookie').split(';')[0]
for(const path of ['/gallery.js','/models/HERO-025.glb','/_private/HERO-025.glb.gz','/_gallery/history-v2'])assert.equal((await get(path)).status,401)
for(const id of ['CS-014','CS-018','CS-023','CS-025','CS-027','CS-028','CS-052','CS-068','CS-072','CS-073','CS-122','CS-123','CITY-001','CITY-002','CITY-003','SCENE-001','SCENE-002','ENV-045','ENV-046','ENV-047','ENV-048','ENV-049','ENV-050','ENV-051','ENV-052','ENV-053','ENV-054','HERO-402','HERO-403','HERO-059','HERO-515','HERO-001']){
 for(const path of ['/models/'+id+'.glb','/_private/'+id+'.glb.gz'])assert.equal((await get(path)).status,401)
}
for(const part of [1,2])assert.equal((await get('/_private/SCENE-002.glb.gz.'+part)).status,401)
assert.equal(accesses,0)
db.prepare("INSERT INTO devices VALUES('test',?,unixepoch()+900,1)").run(code)
assert.match(await (await get('/')).text(),/gallery.js\?v=1.56.1/)
assert.deepEqual(Buffer.from(await (await get('/gallery.js')).arrayBuffer()),read('out/gallery.js'))
for(const m of verify){const res=await get('/models/'+m.id+'.glb');assert.equal(res.status,200);assert.deepEqual(Buffer.from(await res.arrayBuffer()),read('assets/'+(m.model||m.id)+'.glb'))}
for(const m of verify)for(const a of m.references||[]){if(a.id===m.id)continue;const res=await get('/models/'+a.id+'.glb');assert.equal(res.status,200);assert.deepEqual(Buffer.from(await res.arrayBuffer()),read('assets/'+m.id+'.glb'))}
db.prepare("INSERT INTO reviews(asset,state,note) VALUES(?,?,?)").run('PASS-061@v1','revise','旧虎牢关意见')
assert.equal((await (await get('/_gallery/history-v2')).json()).reviews[0].asset,'PASS-061@v1')
const post=(path,row)=>worker.fetch(new Request(host+path,{method:'POST',headers:{Cookie:cookie,Origin:host,'Content-Type':'application/json'},body:JSON.stringify(row)}),{DB,ASSETS})
for(const m of catalog.filter(m=>m.cast||m.procedural)){
 assert.equal((await get('/models/'+m.id+'.glb')).status,404)
 assert.equal((await post('/_gallery/history-v2',{asset:m.id+'@v'+m.version,state:'approved',note:'local review',base:0})).status,200)
 assert.equal((await post('/_gallery/folders',{id:m.id,folder:m.folder,base:0})).status,200)
}
assert.equal((await post('/_gallery/history-v2',{asset:'PASS-061@v1',state:'approved',note:'old',base:0})).status,400)
assert.equal((await post('/_gallery/history-v2',{asset:'PASS-004@v1',state:'approved',note:'shared',base:0})).status,200)
assert.equal((await post('/_gallery/folders',{id:'PASS-061',folder:'旧关隘',base:0})).status,400)
assert.equal((await get('/_private/HERO-025.glb.gz')).status,404)
assert.equal((await get('/models/HERO-025.glb','https://wrong.example')).status,404)
for(const part of [1,2])assert.equal((await get('/_private/SCENE-002.glb.gz.'+part)).status,404)
assert.equal((await get('/models/NOT-001.glb')).status,404)
db.exec('UPDATE devices SET active=0')
assert.equal((await get('/models/HERO-025.glb')).status,401)
console.log('PASS',verify.length,'private model routes byte equality, rejection of unauthenticated/direct asset requests, domain and revoked device checks')
