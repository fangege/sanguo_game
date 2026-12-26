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

 await p.waitForFunction(()=>document.querySelector('select[aria-label=访古地点]:enabled'))
 if(gallery)await p.getByRole('button',{name:'暂停动态',exact:true}).first().evaluate(e=>e.click())
 const screen=p.locator('.cs-life').first()
 const run=k=>screen.locator('[data-cmd="'+k+'"]').evaluate(e=>e.click())
 await menu.evaluate(e=>{
  e.value='26';e.dispatchEvent(new Event('change',{bubbles:true}))
  document.querySelector('.cs-life [data-cmd="pause"]').click()
 })
 console.log('entered')
 const snap=async n=>{
  await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))))
  await p.screenshot({path:'out/'+(gallery?'museum32':'roam32')+'-'+n+'.jpg',quality:94})
  console.log(n,await screen.locator('.task').textContent())
 }
 if(gallery){
  await p.setViewportSize({width:860,height:390})
  await p.getByRole('button',{name:'全屏',exact:true}).first().evaluate(e=>e.click())
 }
 const act=screen.locator('[data-cmd=act]')
 for(const [id,index,name] of [['temple',4,'开福寺'],['school',9,'岳麓书院'],['office',2,'衙门'],['tomb',14,'马王堆地宫']]){
  const msg=await screen.evaluate((e,[index,key])=>{
   const click=k=>e.querySelector('[data-cmd="'+k+'"]').click()
   click('tab0')
   e.querySelector('select').value=index
   click('go')
   const text=e.querySelector('[data-cmd=act]').textContent
   if(key)window.dispatchEvent(new KeyboardEvent('keydown',{key:'e'}))
   else click('act')
   return text
  },[index,id==='school'])
  assert.equal(msg,'进入'+name)
  assert.equal(await act.textContent(),'场景导览')
  assert(await screen.locator('.local-map').isHidden())
  await snap(id)
  await run('act');assert.match(await screen.locator('.toast').textContent(),/可查看/)
  if(id==='school'){
   await p.keyboard.down('w')
   await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))
   await p.keyboard.up('w')
   await run('save')
   const data=await p.evaluate(()=>JSON.parse(localStorage['changsha-life-1']))
   assert(data.state.room.z<7.6)
   await screen.evaluate(e=>{
    const click=k=>e.querySelector('[data-cmd="'+k+'"]').click()
    click('exit');click('market');click('load')
   })
   assert.equal(await act.textContent(),'场景导览')
  }
  if(!gallery){
   await screen.evaluate((e,id)=>{
    const click=k=>e.querySelector('[data-cmd="'+k+'"]').click()
    click('save')
    const save=JSON.parse(localStorage['changsha-life-1'])
    Object.assign(save.state.room,id==='tomb'?{x:2.86,z:-1.6,bearing:1.28,pitch:.42,zoom:3.1}:{x:0,z:-5.34,bearing:0,pitch:.13,zoom:4.15})
    localStorage['changsha-life-1']=JSON.stringify(save);click('load')
   },id)
   assert.match(await act.textContent(),/^查看/)
   await run('act')
   await snap(id+'-inside')
  }
  if(id==='office')await p.keyboard.press('Escape')
  else await run('exit')
  assert.equal(await act.textContent(),'进入'+name)
  console.log('PASS return',name)
 }
 await run('market')
 assert(!/进入/.test(await act.textContent()))
 await run('exit');await screen.waitFor({state:'hidden'})
 assert.deepEqual(err,[])
 console.log('PASS visit / inspect / exit / save')
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
