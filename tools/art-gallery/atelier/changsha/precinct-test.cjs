const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
 const gallery=process.argv.includes('--gallery')
 const p=await b.newPage({viewport:gallery?{width:1280,height:855}:{width:940,height:580},deviceScaleFactor:gallery?.72:1})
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
  await p.screenshot({path:'out/'+(gallery?'museum36':'roam36')+'-'+n+'.jpg',quality:94})
  console.log(n,await screen.locator('.task').textContent())
 }
 if(gallery){
  await p.setViewportSize({width:860,height:390})
  await p.getByRole('button',{name:'全屏',exact:true}).first().evaluate(e=>e.click())
 }
 const view=async(index,id,phase=0)=>{
  await screen.evaluate((e,[index,id,phase])=>{
   const click=k=>e.querySelector('[data-cmd="'+k+'"]').click()
   e.querySelector('select').value=index;click('go')
   if(!phase)return
   click('save')
   const data=JSON.parse(localStorage['changsha-life-1'])
   const deep=phase===2
   data.state.room={id,x:deep?(id==='tomb'?2.9:0):(id==='temple'?-1.35:0),z:deep?(id==='tomb'?-1.57:-4.8):7.3,yaw:Math.PI,bearing:deep&&id==='tomb'?.79:0,pitch:id==='tomb'?.29:.12,zoom:5.25,phase:0}
   localStorage['changsha-life-1']=JSON.stringify(data);click('load');click('save')
   e.querySelector('.toast').hidden=true
  },[index,id,phase])
 }
 for(const [id,index,name] of [['temple',4,'开福寺'],['school',9,'岳麓书院'],['office',2,'衙门'],['tomb',14,'马王堆地宫']]){
  await view(index,id)
  assert.equal(await screen.locator('[data-cmd=act]').textContent(),'导览')
  if(!gallery||id==='school')await snap(id+'-gate')
  if(id==='school'){
   await p.keyboard.down('w')
   await p.waitForFunction(()=>document.querySelector('.cs-life.indoors'))
   await p.keyboard.up('w')
   await run('save')
   const data=await p.evaluate(()=>JSON.parse(localStorage['changsha-life-1']))
   assert(!data.state.room&&data.state.player[0]<459)
   await p.keyboard.down('s')
   await p.waitForFunction(()=>!document.querySelector('.cs-life.indoors'))
   await p.keyboard.up('s')
   console.log('PASS walk through actual gate in both directions')
  }
  await view(index,id,1);await snap(id)
  assert.equal(await screen.locator('.seal').textContent(),name)
  assert(!await p.evaluate(()=>JSON.parse(localStorage['changsha-life-1']).state.room))
  if(!gallery){
   await view(index,id,2);await snap(id+'-inside')
   assert.match(await screen.locator('[data-cmd=act]').textContent(),/^查看/)
  }
 }
 if(gallery){
  await view(12,'farm')
  await p.waitForFunction(()=>document.querySelector('.cs-life strong').textContent.includes('黎圫'))
  await snap('village')
  console.log('unique model requests after travel',requests.size)
  assert(requests.has('/models/CS-040.glb'))
 }else{
  await run('market');await run('save')
  await screen.evaluate(e=>{
   const d=JSON.parse(localStorage['changsha-life-1'])
   Object.assign(d.state,{player:[931,601,.099],bearing:-Math.PI/2,pitch:.16,zoom:.31})
   localStorage['changsha-life-1']=JSON.stringify(d)
   e.querySelector('[data-cmd=load]').click()
   e.querySelector('.toast').hidden=true
  })
  await snap('edge')
 }
 await run('market')
 await snap('market')
 await run('exit');await screen.waitFor({state:'hidden'})
 assert.deepEqual(err,[])
 console.log('PASS four sites / old save / exit')
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
