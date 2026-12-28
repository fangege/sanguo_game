const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const p=await browser.newPage({hasTouch:true,isMobile:true,viewport:{width:390,height:780}})
  p.setDefaultTimeout(90000)
  const errors=[]
  p.on('pageerror',e=>errors.push(e.message))
  await p.goto('file://'+process.cwd()+'/out/马王堆一号汉墓.html')
  await p.locator('.md-bottom').tap()
  await p.locator('.xz-talk').tap()
  await p.waitForSelector('.xz-dialog')
  for(const [width,height] of [[390,780],[780,390]]){
   await p.setViewportSize({width,height})
   await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))))
   const box=await p.locator('.xz-dialog').boundingBox()
   assert(box.x>=0&&box.x+box.width<=width&&box.y>=0&&box.y+box.height<=height)
   if(process.env.CAPTURE)await p.screenshot({path:'out/spirit'+width+'.jpg'})
   await p.locator('.xz-next').tap()
  }
  await p.locator('.xz-leave').tap()
  assert(!await p.locator('.xz-dialog').isVisible())
  await p.locator('.md-inspect').tap()
  assert.match(await p.locator('.md-foot strong').textContent(),/北边箱/)
  await p.locator('.md-switch').tap()
  await p.locator('.md-top').tap()
  await p.waitForSelector('.xz-talk',{state:'hidden'})
  assert.deepEqual(errors,[])
  console.log('PASS portrait & landscape touch conversation, leave, inspect, return to tunnel')
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
