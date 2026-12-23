const { Miniflare }=require('miniflare')
const { chromium }=require('playwright')
const assert=require('node:assert/strict')
const fs=require('node:fs')
async function test(){
 const mf=new Miniflare({compatibilityDate:'2026-08-06',d1Databases:['DB'],modules:[
  {type:'ESModule',path:'worker.mjs',contents:fs.readFileSync('out/worker.mjs','utf8')},
  ...['index.html.gz','gallery.js.gz',...new Set(require('./catalog.json').map(m=>(m.model||m.id)+'.glb.gz'))].map(path=>({type:'Data',path,contents:fs.readFileSync('out/'+path)}))
 ]})
 let browser
 try{
  const db=await mf.getD1Database('DB')
  await db.exec(fs.readFileSync('schema.sql','utf8').trim())
  browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']})
  const p=await browser.newPage({viewport:{width:1280,height:780}})
  p.setDefaultTimeout(45000)
  const errors=[]
  p.on('response',r=>{if(r.url().includes('history-v2'))console.log('API',r.request().method(),r.status())})
  p.on('pageerror',e=>errors.push(e.message))
  p.on('dialog',d=>d.accept())
  let failure=process.env.REPRO?'invalid':null
  // All requests handled in memory. Never use or authorize a live device.
  await p.route('**/*',async route=>{
   const r=route.request(),u=new URL(r.url())
   if(u.hostname!=='art.huashuogrp.com')return route.abort()
   if(failure && ['/api/reviews','/_gallery/history-v2'].includes(u.pathname)){
    if(failure==='invalid')return route.fulfill({json:{error:'unexpected'}})
    if(failure==='wrapper')return route.fulfill({json:{results:[]}})
    return route.fulfill({status:503,body:'unavailable'})
   }
   const headers=await r.allHeaders()
   delete headers['accept-encoding']
   const res=await mf.dispatchFetch(r.url(),{method:r.method(),headers,body:r.postDataBuffer()||undefined})
   const h=Object.fromEntries(res.headers)
   delete h['content-length']
   return route.fulfill({status:res.status,headers:h,body:Buffer.from(await res.arrayBuffer())})
  })
  const url='https://art.huashuogrp.com/'
  await p.goto(url)
  const code=await p.locator('code').innerText()
  await db.prepare("INSERT INTO devices VALUES('isolated',?,unixepoch()+300,1)").bind(code).run()
  await p.reload()
  if(process.env.REPRO){
   await p.getByText(/filter is not a function/).waitFor()
   console.log('Reproduced:',await p.innerText('.loading'));return
  }
  await p.waitForSelector('.side')
  await p.context().grantPermissions(['clipboard-read','clipboard-write'])
  const find=p.getByLabel('搜索模型')
  const selectModel=async id=>{await find.fill(id);await p.locator('.tree-model[data-model="'+id+'"]').first().click()}
  const modelId=()=>p.innerText('#model-id')
  await p.getByText('移动',{exact:true}).waitFor()
  await selectModel('CITY-002')
  assert.equal(await modelId(),'CITY-002')
  assert.equal(await p.locator('.tree-model').count(),1)
  await selectModel('CITY-003')
  assert.equal(await modelId(),'CITY-003')
  await p.getByLabel('复制模型 ID').click()
  assert.equal(await p.evaluate(()=>navigator.clipboard.readText()),'CITY-003')
  await find.fill('CITY-999')
  await p.getByText('清除筛选').click()
  assert.match(await p.locator('.tree-heading').innerText(),new RegExp(require('./catalog.json').length))
  await find.fill('城门');await p.locator('.tree-model[data-model="CITY-001"]').first().click()
  assert.equal(await modelId(),'CITY-001')
  await find.fill('')
  await p.goto(url+'#CITY-002')
  await p.waitForFunction(()=>document.querySelector('#model-id').textContent==='CITY-002')
  await p.goto(url+'#CITY-001')
  await p.waitForFunction(()=>document.querySelector('#model-id').textContent==='CITY-001')
  console.log('PASS folders, copy, ID and Chinese lookup, direct links')
  const approve=p.getByRole('button',{name:'审核通过'})
  await p.waitForSelector('.side')
  await p.waitForSelector('.id .pending')
  await p.waitForSelector('.side')
  await p.fill('textarea','测试意见')
  await p.getByRole('button',{name:'需修改'}).click()
  await p.waitForSelector('.id .revise')
  await p.waitForSelector('.side')
  await p.getByText('移动',{exact:true}).click()
  await p.locator('.move input').fill('测试/城防')
  await p.getByRole('button',{name:'确认移动'}).click()
  await p.getByText('测试 / 城防',{exact:true}).waitFor()
  await p.reload()
  await p.getByText('测试 / 城防',{exact:true}).waitFor()
  assert.equal(await modelId(),'CITY-001')
  console.log('PASS new path persisted with same ID')
  await p.waitForSelector('.id .revise')
  await p.waitForSelector('.side')
  assert.equal(await p.inputValue('textarea'),'测试意见')
  await approve.click();await p.waitForSelector('.id .approved')
  await p.waitForSelector('.side')
  await p.reload();await p.waitForSelector('.id .approved')
  await p.waitForSelector('.side')
  console.log('PASS empty history, save, reload and approve')
  for(const fault of ['invalid','unavailable']){
   failure=fault;await p.reload()
   await p.waitForSelector('.side')
   await p.getByText('重试',{exact:true}).waitFor()
   assert.equal(await approve.isDisabled(),true)
   await selectModel('CITY-002')
   assert.equal(await p.innerText('h1'),'雉堞城墙')
   failure=fault==='invalid'?'wrapper':null
   await p.getByText('重试',{exact:true}).click()
   await p.waitForSelector('.id .pending')
  await p.waitForSelector('.side')
   assert.equal(await approve.isEnabled(),true)
   await selectModel('CITY-001')
   if(!failure)await p.waitForSelector('.id .approved')
  await p.waitForSelector('.side')
  }
  const dbFolder=await db.prepare('SELECT revision FROM gallery_folders WHERE model_id=?').bind('CITY-001').first()
  assert.equal(dbFolder.revision,1)
  assert.deepEqual(errors,[])
  console.log('PASS invalid JSON shape, HTTP 503, switching, retry, wrapped response, real history restored')
 }finally{await browser?.close();await mf.dispose()}
}
test().catch(e=>{console.error(e);process.exitCode=1})
