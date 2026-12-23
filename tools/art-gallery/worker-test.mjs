// Isolated SQLite and synthetic browser. Does not touch the deployed account.
import {DatabaseSync} from 'node:sqlite'
import {readFileSync} from 'node:fs'
import {strict as assert} from 'node:assert'
const read=f=>readFileSync(f,'utf8')
const db=new DatabaseSync(':memory:')
db.exec(read('schema.sql'))
const DB={prepare(sql){return {bind(...args){return {first:()=>db.prepare(sql).get(...args),stmt:()=>sql.startsWith('SELECT')?{results:db.prepare(sql).all(...args)}:{meta:db.prepare(sql).run(...args)}}},all:()=>({results:db.prepare(sql).all()})}},batch(list){return list.map(item=>item.stmt())}}
const source=read('out/worker.mjs').replace(/^import (\w+) from '\.\/(.+)'/gm,(_,name,file)=>'const '+name+'=Buffer.from("'+readFileSync('out/'+file).toString('base64')+'","base64")')
const {default:worker}=await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'))
const root='https://art.huashuogrp.com'
let cookie=''
function fetchLocal(route,body,origin=root){
 const raw=JSON.stringify(body)
 return worker.fetch(new Request(root+route,{method:body?'POST':'GET',headers:{Cookie:cookie,Origin:origin,'Content-Type':'application/json','Content-Length':String(Buffer.byteLength(raw||''))},body:raw}),{DB})
}
const api='/api/reviews',v2='/_gallery/history-v2'
const login=await fetchLocal('/')
const code=(await login.text()).match(/<code>([0-9a-f]+)<\/code>/)[1]
cookie=login.headers.get('set-cookie').split(';')[0]
for(const file of ['/gallery.js',api,v2,'/_gallery/folders','/models/CITY-001.glb','/models/CITY-002.glb','/models/CITY-003.glb'])assert.equal((await fetchLocal(file)).status,401)
db.prepare("INSERT INTO devices VALUES('local',?,unixepoch()+30,1)").run(code)
for(const file of ['CITY-001.glb','CITY-002.glb','CITY-003.glb']){
 assert.deepEqual(Buffer.from(await (await fetchLocal('/models/'+file)).arrayBuffer()),readFileSync('assets/'+file))
}
assert.deepEqual(await (await fetchLocal(v2)).json(),{reviews:[]})
function postWithoutLength(body){
 return worker.fetch(new Request(root+v2,{method:'POST',headers:{Origin:root,Cookie:cookie,'Content-Type':'application/json'},body}),{DB})
}
assert.equal((await postWithoutLength('中'.repeat(1500))).status,413)
assert.equal((await postWithoutLength('{')).status,400)
const row={asset:'CITY-001@v1',note:'调整屋顶',state:'revise',base:0}
assert.equal((await fetchLocal(api,row,'https://invalid.example')).status,403)
assert.equal((await fetchLocal(api,{...row,note:''})).status,400)
assert.equal((await postWithoutLength(JSON.stringify(row))).status,200)
assert.equal((await fetchLocal(api,row)).status,409)
assert.equal((await fetchLocal(api,{...row,base:1,state:'approved'})).status,200)
assert.deepEqual((await (await fetchLocal(api)).json()).map(i=>i.state),['approved','revise'])
assert.deepEqual((await (await fetchLocal(v2)).json()).reviews.map(i=>i.state),['approved','revise'])
db.exec('UPDATE devices SET expires=0')
assert.equal((await fetchLocal(api)).status,401)
console.log('PASS private delivery, binary equality, review history, conflict, cross-origin rejection, expiry')
