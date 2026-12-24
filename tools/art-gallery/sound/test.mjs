import {DatabaseSync} from 'node:sqlite'
import {readFileSync as read} from 'node:fs'
import {gzipSync} from 'node:zlib'
import {strict as assert} from 'node:assert'
import {chromium} from 'playwright'
import worker from '../out/static-worker.mjs'

const host='https://art.huashuogrp.com'
const db=new DatabaseSync(':memory:')
db.exec(read('schema.sql','utf8'))
const DB={
  prepare(sql){
    const stmt=db.prepare(sql)
    return {bind(...args){return {
      first:()=>stmt.get(...args),
      run:()=>({meta:stmt.run(...args)}),
      exec:()=>sql.startsWith('SELECT')?{results:stmt.all(...args)}:{meta:stmt.run(...args)}
    }},all:()=>({results:stmt.all()})}
  },
  batch:list=>list.map(a=>a.exec())
}
const ASSETS={fetch(request){
  const path=new URL(request.url).pathname
  assert.match(path,/^\/_private\/[\w.-]+\.gz$/)
  const html='<html><title>三国美术馆 · 模型库</title><div id="app"><header><strong>三国美术馆</strong><span class="sub">模型库</span></header></div></html>'
  return new Response(gzipSync(path.endsWith('index.html.gz')?html:path))
}}
let cookie=''
const run=(path,body,origin=host)=>worker.fetch(new Request(host+path,{
  method:body?'POST':'GET',headers:{Cookie:cookie,Origin:origin,'Content-Type':'application/json'},body
}),{DB,ASSETS})
const login=await run('/sounds')
const loginHTML=await login.text()
assert.match(loginHTML,/三国资源馆/)
assert.match(loginHTML,/href="\/sounds"/)
assert.match(await (await run('/')).text(),/三国资源馆/)
const code=loginHTML.match(/<code>([a-f0-9]{24})<\/code>/)[1]
const file='/sounds/file/SFX-001-v1.mp3'
for(const path of [file,'/sounds/catalog','/sounds/app.js','/sounds/reviews','/sounds/nav.js','/_private/index.html.gz'])assert.equal((await run(path)).status,401)
cookie=login.headers.get('set-cookie').split(';')[0]
assert.equal((await run(file)).status,401)
db.prepare("INSERT INTO devices VALUES('mock',?,unixepoch()+600,1)").run(code)
assert.equal((await run('/_private/index.html.gz')).status,404)
assert.equal((await run('/sounds/file/SFX-001-v2.mp3')).status,404)
assert.equal((await run('/sounds/reviews','{}','https://example.org')).status,403)
assert.equal((await run('/sounds/reviews','x'.repeat(4097))).status,413)
const catalog=await (await run('/sounds/catalog')).json()
for(const s of catalog){
  const f=s.id+'-v'+s.version+'.mp3'
  const res=await run('/sounds/file/'+f)
  assert.equal(res.headers.get('content-type'),'audio/mpeg')
  assert.deepEqual(Buffer.from(await res.arrayBuffer()),read('assets/sound/'+f))
}
const models=JSON.parse(read('catalog.json','utf8'))
let routes=0
for(const m of models)for(const id of new Set([m.id,...(m.references||[]).map(r=>r.id)])){
  assert.equal(await (await run('/models/'+id+'.glb')).text(),'/_private/'+(m.model||m.id)+'.glb.gz')
  routes++
}
const model=models[0].id+'@v'+models[0].version
const post=(asset,state='approved',note='',path='/sounds/reviews')=>run(path,JSON.stringify({asset,state,note,base:0}))
const item='SFX-001@v1'
assert.equal((await post(item,'revise')).status,400)
assert.equal((await post(item,'approved','','/api/reviews')).status,400)
assert.equal((await post(model)).status,400)
assert.equal((await post(model,'approved','','/_gallery/history-v2')).status,200)
assert.equal((await post(item)).status,200)
assert.equal((await post(item)).status,409)
assert.deepEqual((await (await run('/api/reviews')).json()).map(r=>r.asset),[model])
assert.deepEqual((await (await run('/sounds/reviews')).json()).reviews.map(r=>r.asset),[item])
db.exec('DELETE FROM reviews')
console.log('PASS auth, body limits, review isolation/conflict, MP3 equality and model routes',catalog.length,routes)
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH,args:['--no-sandbox']})
try {
  const page=await browser.newPage({viewport:{width:1366,height:820}})
  page.setDefaultTimeout(5000)
  const errors=[]
  page.on('pageerror',e=>errors.push(e.message))
  page.on('console',m=>{if(m.type()==='error'&&!/409/.test(m.text()))errors.push(m.text())})
  await page.route('**/*',async route=>{
    const req=route.request(),url=new URL(req.url())
    assert.equal(url.origin,host)
    const res=await run(url.pathname,req.postData())
    await route.fulfill({status:res.status,headers:Object.fromEntries(res.headers),body:Buffer.from(await res.arrayBuffer())})
  })
  await page.goto(host)
  await page.waitForSelector('a[href="/sounds"]')
  assert.match(await page.title(),/三国资源馆/)
  assert.equal(await page.innerText('header strong'),'三国资源馆')
  await page.click('a[href="/sounds"]')
  assert.equal(await page.innerText('header strong'),'三国资源馆')
  assert.match(await page.title(),/三国资源馆/)
  await page.waitForSelector('#play:enabled')
  assert.equal(await page.innerText('h1'),'重骑疾驰')
  if(process.env.CAPTURE)await page.screenshot({path:'../preview.png'})
  await page.click('#loop')
  await page.click('#play')
  await page.waitForFunction(()=>audio.currentTime>.05&&audio.loop&&!audio.paused)
  await page.click('#play')
  await page.locator('#seek').press('End')
  await page.waitForFunction(()=>audio.currentTime>3)
  await page.click('#next')
  await page.waitForFunction(()=>audio.paused&&active.id==='SFX-003')
  await page.click('#revise')
  assert.match(await page.innerText('#feedback'),/填写/)
  await page.fill('#note','<b>意见</b>')
  await page.click('#prev')
  await page.click('#next')
  assert.equal(await page.inputValue('#note'),'<b>意见</b>')
  await page.click('#revise')
  await page.waitForSelector('#badge.revise')
  await page.reload()
  await page.waitForSelector('#badge.revise')
  assert.equal(await page.innerText('#entries p'),'<b>意见</b>')
  await post('SFX-002@v1')
  await page.click('#prev')
  await page.click('#approved')
  await page.waitForFunction(()=>document.querySelector('#feedback').textContent.includes('核对'))
  await page.click('#approved')
  await page.waitForFunction(()=>document.querySelectorAll('#entries p').length===2)
  await page.fill('#search','sfx-006')
  assert.equal(await page.locator('nav button').count(),1)
  await page.fill('#search','')
  await page.selectOption('#category','兵种')
  assert.equal(await page.locator('nav button').count(),2)
  await page.selectOption('#status','revise')
  assert.equal(await page.locator('nav button').count(),1)
  await page.goto(host+'/sounds#SFX-006')
  await page.reload()
  await page.waitForSelector('#play:enabled')
  for(const width of [390,844,1024,1280]){
    await page.setViewportSize({width,height:800})
    assert.equal(await page.evaluate(()=>document.body.scrollWidth<=innerWidth),true)
    if(width===390&&process.env.CAPTURE)await page.screenshot({path:'../phone.png',fullPage:true})
  }
  for(const m of catalog){
    await page.locator('nav button').filter({hasText:m.id}).click()
    await page.waitForSelector('#play:enabled')
    await page.click('#play')
    await page.waitForFunction(()=>audio.currentTime>0)
    assert.ok(Math.abs(await page.evaluate(()=>audio.duration)-m.seconds)<.15)
  }
  const offline=await browser.newPage()
  offline.setDefaultTimeout(5000)
  await offline.route(/^https?:/,route=>{errors.push('Unexpected network access');return route.abort()})
  await offline.goto(new URL('../out/Sanguo-SFX-V1.13.1.html',import.meta.url).href)
  await offline.click('#play')
  await offline.waitForFunction(()=>audio.currentTime>0)
  await offline.click('#approved')
  await offline.waitForSelector('#badge.approved')
  await offline.reload()
  await offline.waitForSelector('#badge.approved')
  const download=offline.waitForEvent('download')
  await offline.click('#export')
  const record=JSON.parse(read(await (await download).path(),'utf8'))
  assert.equal(record.reviews[0].asset,'SFX-002@v1')
  console.log('PASS offline playback, persistence and export')
  assert.deepEqual(errors,[])
  console.log('PASS browser playback, duration, loop, seek, stop, drafts, review, conflict, filters and 4 widths')
} finally {await browser.close()}
db.exec('UPDATE devices SET active=0')
assert.equal((await run(file)).status,401)
assert.equal((await post(item)).status,401)
console.log('PASS revocation')
