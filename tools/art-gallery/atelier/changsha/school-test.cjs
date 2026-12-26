const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
 const gallery=process.argv.includes('--gallery')
 const p=await b.newPage({viewport:gallery?{width:1280,height:855}:{width:1060,height:660},deviceScaleFactor:gallery?.72:1})
 const err=[]
 p.on('pageerror',e=>{err.push(e.message);console.log(String(e.stack).slice(0,440))})
 p.on('console',m=>{if(m.type()==='error'){err.push(m.text());console.log(m.text().slice(-460))}})
 p.setDefaultTimeout(410000)
 if(gallery){
  await p.route('http://localhost/**',async route=>{
   const path=new URL(route.request().url()).pathname
   if(path==='/')return route.fulfill({path:'out/index.html'})
   if(path==='/gallery.js')return route.fulfill({path:'out/gallery.js'})
   if(/^\/models\/[A-Z]+-\d+\.glb$/.test(path))return route.fulfill({path:'assets/'+path.split('/').pop()})
   return route.fulfill({json:path==='/_gallery/folders'?{entries:[]}:[]})
  })
  await p.goto('http://localhost/#SCENE-002')
  await p.waitForSelector('.side',{state:'attached'})
 }else{
  await p.goto('file://'+process.cwd()+'/out/长沙山水.html')
  await p.waitForSelector('body.ready #play')
 }
 const menu=p.locator('select[aria-label="访古地点"]').first()
 const dispatch=(l,v)=>l.evaluate((e,v)=>{e.value=v;e.dispatchEvent(new Event('change',{bubbles:true}))},String(v))
 await p.waitForFunction(()=>document.querySelector('select[aria-label=访古地点]:enabled'))
 if(gallery)await p.getByRole('button',{name:'暂停动态',exact:true}).first().evaluate(e=>e.click())
 await dispatch(menu,25)
 const panel=p.locator('.school-panel').first(),steps=panel.locator('select')
 await panel.waitFor()
 const snap=async n=>{
  await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))))
  await p.screenshot({path:'out/'+(gallery?'live26':'day26')+'-'+n+'.jpg',quality:94})
  console.log('PASS',n)
 }
 console.log('ready')
 for(let n of (gallery?[394,401,450]:[350,363,450,394,401,380,429,994,1038,1070])){
  await dispatch(steps,n)
  assert.equal(await panel.locator('time').textContent(),[Math.floor(n/60),n%60].map(s=>String(s).padStart(2,'0')).join(':'))
  await snap(n)
 }
 await panel.locator('button').first().click();await snap('overview')
 if(gallery){
  await p.setViewportSize({width:390,height:844});await snap('mobile')
  await panel.locator('button').first().click();await dispatch(steps,409)
  await p.setViewportSize({width:860,height:390})
  await p.getByRole('button',{name:'全屏',exact:true}).first().click()
  await snap('wide')
 }
 await dispatch(steps,394);await panel.locator('button').last().click()
 await p.waitForFunction(()=>+document.querySelector('.school-panel input').value>394.02)
 await dispatch(steps,1070)
 assert.equal(await panel.locator('button').last().textContent(),'重播')
 await panel.locator('button').last().evaluate(e=>e.click())
 await p.waitForFunction(()=>+document.querySelector('.school-panel input').value<360)
 await panel.locator('button').last().evaluate(e=>e.click())
 assert.equal(await panel.locator('button').last().textContent(),'继续')
 await dispatch(menu,6);assert(await panel.isHidden())
 assert.deepEqual(err,[])
 console.log('PASS play and exit')
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
