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
 if(gallery)assert(first<80&&!requests.has('/models/CS-040.glb'))
 const snap=async n=>{
  await screen.evaluate(async e=>{
   e.querySelector('.toast').hidden=true;e.querySelector('.hint').hidden=true
   for(let j=0;j<6;j++)await new Promise(r=>requestAnimationFrame(r))
  })
  await p.screenshot({path:'out/'+(gallery?'museum43':'county43')+'-'+n+'.jpg',quality:94})
  console.log(n,await screen.locator('.task').textContent())
 }
 const go=i=>screen.evaluate((e,i)=>{
  e.querySelector('[aria-label="前往地点"]').value=i
  e.querySelector('[data-cmd=go]').click()
 },i)
 const status=()=>screen.locator('.task').textContent()
 const enter=async (name)=>{
  const loc=await status()
  assert(loc.includes('穿过正门'),loc)
  await p.keyboard.down('w')
  try{await p.waitForFunction(()=>/柜台|住一晚/.test(document.querySelector('.cs-life .task').textContent),null,{timeout:100000})}
  finally{await p.keyboard.up('w')}
  console.log(loc,'->',await status())
  assert((await status()).includes(name))
  assert(!(await status()).includes('穿过正门'))
 }
 if(gallery){
  await p.setViewportSize({width:860,height:390})
  await p.getByRole('button',{name:'全屏',exact:true}).first().evaluate(e=>e.click())
  await run('tab0')
  await snap('menu')
  await run('farmplot');await run('act');await run('act')
  await run('fair');await run('act');await run('act')
  await run('gateStore');await run('act');await run('save')
  const data=await p.evaluate(()=>JSON.parse(localStorage['changsha-life-1']).state)
  assert.equal(data.farm.money,20)
  await go(29);await snap('high')
  await run('inn');await enter('客栈');await snap('inn')
  await run('act');await run('save')
  assert.equal(await p.evaluate(()=>JSON.parse(localStorage['changsha-life-1']).state.day),2)
 }else{
  await go(28);await snap('chen')
  await run('barge');await snap('river')
  await run('act');assert((await status()).includes('浏阳河'));await run('act')
  await run('pause')
  await run('fair');await snap('market')
  await run('store');await snap('street')
  await enter('杂货铺');await snap('counter')
  await run('save');await run('hut');await run('load')
  assert((await status()).includes('柜台'))
 }
 await run('exit');await screen.waitFor({state:'hidden'})
 assert.deepEqual(err,[])
 console.log('PASS '+(gallery?'gallery':'offline')+' UI and gameplay',requests.size)
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
