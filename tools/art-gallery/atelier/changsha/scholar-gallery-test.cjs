const {chromium}=require('playwright'),assert=require('node:assert/strict')
const list=require('../../catalog.json')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try {
 const p=await b.newPage({viewport:{width:1270,height:824}}),errors=[]
 p.setDefaultTimeout(155000)
 p.on('pageerror',e=>{errors.push(e.message);console.log(String(e).slice(0,200))})
 await p.route('http://localhost/**',async route=>{
  const path=new URL(route.request().url()).pathname
  if(path==='/')return route.fulfill({path:'out/index.html'})
  if(path==='/gallery.js')return route.fulfill({path:'out/gallery.js'})
  if(/^\/models\/[A-Z]+-\d+\.glb$/.test(path))return route.fulfill({path:'assets/'+path.split('/').pop()})
  return route.fulfill({json:path==='/_gallery/folders'?{entries:[]}:[]})
 })
 assert.equal(list.filter(m=>m.id==='CS-124').length,1)
 await p.goto('http://localhost/#CS-124')
 await p.waitForSelector('.side')
 assert.equal(await p.locator('#model-id').textContent(),'CS-124')
 const clips=p.locator('select[aria-label=动作]')
 await clips.waitFor({timeout:20000})
 const actions=['待机','行走','奔跑','跳跃','持刀','挥砍']
 assert.deepEqual(await clips.locator('option').allTextContents(),actions)
 for(const label of actions){
  await clips.selectOption({label})
  if(await p.locator('.play').textContent()==='暂停动作')await p.locator('.play').click()
  await p.locator('input[aria-label=动作进度]').evaluate((el,val)=>{el.value=val;el.dispatchEvent(new Event('input',{bubbles:true}))},label==='行走'?'250':'500')
  await p.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(()=>resolve()))))
  assert.equal(await p.locator('.play').textContent(),'播放动作')
  assert.equal(await p.locator('input[aria-label=动作进度]').inputValue(),label==='行走'?'250':'500')
  if(process.env.CAPTURE)await p.locator('.model-pane.active canvas').first().screenshot({path:'out/scholar-'+label+'.jpg',quality:95,style:'.model-pane .top,.model-pane .foot,.model-pane .side,.model-pane .hud,.pane-metrics,.motion{visibility:hidden!important}'})
 }
 await clips.selectOption({label:'待机'})
 await p.getByRole('button',{name:'面部',exact:true}).click()
 if(process.env.CAPTURE)await p.locator('.model-pane.active canvas').first().screenshot({path:'out/face58.jpg'})
 await p.locator('.palette-panel .section button').click()
 const colors=p.locator('.palette-row input')
 assert(await colors.count()>=10)
 const coat=p.locator('input[aria-label="青衫 自定义颜色"]')
 assert.equal(await coat.count(),1)
 await coat.fill('#82422f')
 assert.equal(await coat.inputValue(),'#82422f')
 await p.getByText('复制配色并列查看',{exact:true}).click()
 await p.waitForFunction(()=>document.querySelectorAll('select[aria-label=动作]').length===2)
 assert.deepEqual(errors,[])
 console.log('PASS CS-124 all 6 actions, seek, recolor and compare')
 }finally{await b.close()}
})().catch(err=>{console.error(err);process.exit(1)})
