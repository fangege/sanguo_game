const { Miniflare }=require('miniflare')
const { chromium }=require('playwright')
const assert=require('node:assert/strict')
const fs=require('node:fs')
async function test(){
 const mf=new Miniflare({compatibilityDate:'2026-08-06',d1Databases:['DB'],modules:[
  {type:'ESModule',path:'worker.mjs'},
  ...['index.html.gz','gallery.js.gz','CITY-001.glb.gz','CITY-002.glb.gz','CITY-003.glb.gz'].map(path=>({type:'Data',path,contents:fs.readFileSync('out/'+path)}))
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
  const approve=p.getByRole('button',{name:'审核通过'})
  await p.waitForSelector('.id .pending')
  await p.fill('textarea','测试意见')
  await p.getByRole('button',{name:'需修改'}).click()
  await p.waitForSelector('.id .revise')
  await p.reload()
  await p.waitForSelector('.id .revise')
  assert.equal(await p.inputValue('textarea'),'测试意见')
  await approve.click();await p.waitForSelector('.id .approved')
  await p.reload();await p.waitForSelector('.id .approved')
  console.log('PASS empty history, save, reload and approve')
  for(const fault of ['invalid','unavailable']){
   failure=fault;await p.reload()
   await p.waitForSelector('.side')
   await p.getByText('重试',{exact:true}).waitFor()
   assert.equal(await approve.isDisabled(),true)
   await p.locator('nav button').nth(1).click()
   assert.equal(await p.innerText('h1'),'雉堞城墙')
   failure=fault==='invalid'?'wrapper':null
   await p.getByText('重试',{exact:true}).click()
   await p.waitForSelector('.id .pending')
   assert.equal(await approve.isEnabled(),true)
   await p.locator('nav button').first().click()
   if(!failure)await p.waitForSelector('.id .approved')
  }
  assert.deepEqual(errors,[])
  console.log('PASS invalid JSON shape, HTTP 503, switching, retry, wrapped response, real history restored')
 }finally{await browser?.close();await mf.dispose()}
}
test().catch(e=>{console.error(e);process.exitCode=1})
