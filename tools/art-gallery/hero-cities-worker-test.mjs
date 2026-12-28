import assert from 'node:assert/strict'
import {DatabaseSync} from 'node:sqlite'
import {readFileSync as read} from 'node:fs'
import {gunzipSync} from 'node:zlib'
import worker from './out/static-worker.mjs'
let db=new DatabaseSync(':memory:')
db.exec("CREATE TABLE devices(digest TEXT PRIMARY KEY, code TEXT UNIQUE,expires INTEGER,active INTEGER);CREATE TABLE reviews(seq INTEGER PRIMARY KEY AUTOINCREMENT,asset TEXT,state TEXT,note TEXT,updated TEXT DEFAULT CURRENT_TIMESTAMP);CREATE TABLE gallery_folders(model_id TEXT PRIMARY KEY,folder TEXT,revision INTEGER)")
const DB={prepare(sql){return{bind(...params){return {first:()=>db.prepare(sql).get(...params),run:()=>({meta:db.prepare(sql).run(...params)}),stmt:()=>sql.startsWith('SELECT')?{results:db.prepare(sql).all(...params)}:{meta:db.prepare(sql).run(...params)}}},all:()=>({results:db.prepare(sql).all()})}},batch(s){return s.map(x=>x.stmt())}}
let access=0;const ASSETS={fetch(req){access++;const p=new URL(req.url).pathname;assert.match(p,/^\/_private\/[A-Za-z0-9.-]+\.gz(?:\.[12])?$/);return new Response(read('out/'+p.split('/').pop()))}}
const host='https://art.huashuogrp.com', get=(path,cookie='')=>worker.fetch(new Request(host+path,{headers:cookie?{Cookie:cookie}:{}}),{DB,ASSETS})
const root=await get('/');assert.equal(root.status,200);const code=(await root.text()).match(/<code>([0-9a-f]{24})<\/code>/)[1],cookie=root.headers.get('set-cookie').split(';')[0]
for(const path of ['/models/HEX-042.glb','/_private/HEX-042.glb.gz','/models/HEX-039.glb','/models/HEX-040.glb','/models/HEX-041.glb','/_private/HEX-041.glb.gz','/models/HEX-037.glb','/models/HEX-038.glb','/_private/HEX-038.glb.gz','/gallery.js','/models/MAP-145.glb','/_private/MAP-145.glb.gz','/_gallery/history-v2'])assert.equal((await get(path)).status,401)
for(let n=43;n<=49;n++)for(const path of ["/models/HEX-0"+n+".glb","/_private/HEX-0"+n+".glb.gz"])assert.equal((await get(path)).status,401)
assert.equal(access,0);db.prepare('INSERT INTO devices VALUES(?,?,unixepoch()+900,1)').run('local-test',code)
assert.match(await (await get('/',cookie)).text(),/gallery.js\?v=1.57.0/)
const cat=JSON.parse(read('catalog.json','utf8')).filter(m=>!m.cast&&!m.procedural);assert.equal(cat.length,358)
for(const m of cat){const r=await get('/models/'+m.id+'.glb',cookie);assert.equal(r.status,200);const b=Buffer.from(await r.arrayBuffer());assert.deepEqual(b,read('assets/'+(m.model||m.id)+'.glb'));}
assert.equal((await get('/_private/MAP-145.glb.gz',cookie)).status,404)
const js=await (await get('/gallery.js',cookie)).text();for(const id of ['HEX-042','HEX-039','HEX-040','HEX-041','HEX-037','HEX-038','MAP-145','gallery-palette-v1','sanguo.gallery.color-schemes.v1'])assert.ok(js.includes(id))
const history=await worker.fetch(new Request(host+'/_gallery/history-v2',{method:'POST',headers:{Cookie:cookie,'Content-Type':'application/json',Origin:host},body:JSON.stringify({asset:'MAP-145@v1',state:'approved',note:'isolated test',base:0})}),{DB,ASSETS});assert.equal(history.status,200)
db.exec('UPDATE devices SET active=0');assert.equal((await get('/models/MAP-145.glb',cookie)).status,401)
console.log('PASS: 358 unique model routes byte-exact, prototypes online review keys, private assets and authorization preserved')
