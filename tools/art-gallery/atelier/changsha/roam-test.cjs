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
  await p.screenshot({path:'out/'+(gallery?'museum31':'roam31')+'-'+n+'.jpg',quality:94})
  console.log(n,await screen.locator('.task').textContent())
 }
 await snap('market')
 const jump=async (n,who)=>screen.evaluate((e,[t,k])=>{
  const click=name=>e.querySelector('[data-cmd="'+name+'"]').click()
  const time=e.querySelector('input');time.value=t;time.dispatchEvent(new Event('input',{bubbles:true}))
  if(typeof k==='number'){
   e.querySelector('[aria-label=查看居民]').value=k
   click('follow')
  }else click(k)
 },[n,who])
 if(gallery){
  await p.setViewportSize({width:860,height:390})
  await p.getByRole('button',{name:'全屏',exact:true}).first().click()
  await snap('wide')
  const stick=screen.locator('.pad')
  await stick.waitFor()
  const b=await stick.boundingBox()
  await p.mouse.move(b.x+b.width/2,b.y+11);await p.mouse.down()
  await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))))
  await p.mouse.up()
  assert.equal(await screen.locator('.local-map').count(),1)
  await run('tab1');await snap('list');assert(await screen.locator('.local-map').isHidden())
 }else{
  await p.keyboard.down('w')
  await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))))
  await p.keyboard.up('w')
  for(const [t,i,n] of [[394,0,'boats'],[501,5,'climb'],[524,5,'temple'],[582,28,'farm'],[570,22,'cargo'],[710,50,'guards'],[1170,'market','night']]){
   await jump(t,i);await snap(n)
  }
  await run('tab2');await snap('clock')
 }
 await jump(385,'pier');await run('act');await run('save')
 await run('act');await run('pause');await snap('west')
 await run('load');assert.equal(await screen.locator('[data-cmd=act]').textContent(),'直接靠岸')
 await run('act');await run('exit');await screen.waitFor({state:'hidden'})
 assert.deepEqual(err,[])
 console.log('PASS exit / save / ferry')
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
