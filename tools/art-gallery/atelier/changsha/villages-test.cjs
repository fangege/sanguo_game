const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
 const gallery=process.argv.includes('--gallery')
 const p=await b.newPage({viewport:gallery?{width:1280,height:855}:{width:1100,height:670},deviceScaleFactor:gallery?.72:1})
 const err=[],requests=new Set()
 p.on('pageerror',e=>{err.push(e.message);console.log(String(e.stack).slice(0,440))})
 p.on('console',m=>{if(m.type()==='error'){err.push(m.text());console.log(m.text().slice(-460))}})
 p.setDefaultTimeout(410000)
 if(gallery){
  await p.route('http://localhost/**',async route=>{
   const path=new URL(route.request().url()).pathname
   if(path.startsWith('/models/'))requests.add(path)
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

 await p.waitForFunction(()=>document.querySelector('select[aria-label=访古地点]:enabled'))
 if(gallery)await p.getByRole('button',{name:'暂停动态',exact:true}).first().evaluate(e=>e.click())
 const screen=p.locator('.cs-life').first()
 const run=k=>screen.locator('[data-cmd="'+k+'"]').evaluate(e=>e.click())
 await menu.evaluate(e=>{
  e.value='26';e.dispatchEvent(new Event('change',{bubbles:true}))
  document.querySelector('.cs-life [data-cmd="pause"]').click()
 })
 const first=requests.size
 console.log('entered',first)
 if(gallery)assert(first<70&&!requests.has('/models/CS-040.glb'))
 const snap=async n=>{
  await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))))
  await p.screenshot({path:'out/'+(gallery?'museum37':'life37')+'-'+n+'.jpg',quality:94})
  console.log(n,await screen.locator('.task').textContent())
 }
 if(gallery){
  await p.setViewportSize({width:860,height:390})
  await p.getByRole('button',{name:'全屏',exact:true}).first().evaluate(e=>e.click())
 }
 const names=['东屯渡','鸭子铺','柏树下','鹅湖']
 for(const [i,n] of names.entries()){
  const visible=await screen.evaluate((e,i)=>{
   const click=k=>e.querySelector('[data-cmd="'+k+'"]').click()
   click('tab0')
   const btn=e.querySelector('[data-cmd="rural'+i+'"]')
   const box=btn.getBoundingClientRect()
   const ok=box.width>0&&box.left>0&&box.right<=innerWidth&&box.bottom<=innerHeight
   btn.click()
   e.querySelector('.toast').hidden=true;e.querySelector('.hint').hidden=true
   return ok
  },i)
  assert(visible,'village button not visible '+n)
  assert((await screen.locator('.task').textContent()).includes(n))
  await snap(['ferry','post','hill','lake'][i])
 }
 await run('rural0')
 await run('save')
 const read=()=>p.evaluate(()=>JSON.parse(localStorage['changsha-life-1']).state)
 const prev=await read()
 await p.keyboard.down('w')
 await p.waitForFunction(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>requestAnimationFrame(()=>r(true))))))
 await p.keyboard.up('w')
 await run('save')
 assert((await read()).player[1]<prev.player[1])
 await run('rural1');await run('load')
 assert((await screen.locator('.task').textContent()).includes('东屯渡'))
 const book=screen.locator('select[aria-label="查看居民"]')
 assert.equal(await book.locator('option').count(),108)
 await book.evaluate(e=>{e.value='105';e.dispatchEvent(new Event('change'))})
 await run('follow')
 assert.match(await screen.locator('.task').textContent(),/瓜农/)
 await run('return');await run('exit');await screen.waitFor({state:'hidden'})
 assert.deepEqual(err,[])
 console.log('PASS four destinations / keyboard / save / resident / exit',requests.size)
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
