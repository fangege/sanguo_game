const { chromium }=require('playwright')
const assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const p=await b.newPage({viewport:{width:2048,height:1330}})
  const errors=[]
  p.on('pageerror',e=>errors.push(e.message))
  const url='file://'+process.cwd()+'/out/HERO-401.html'
  const shot=async file=>{await p.waitForTimeout(550);await p.screenshot({path:'out/'+file+'.png'})}
  await p.goto(url+'#poster')
  await p.waitForSelector('#err',{state:'detached'})
  await shot('HERO-401')
  await p.setViewportSize({width:1350,height:880})
  await p.goto(url)
  await p.reload()
  await p.waitForSelector('#err',{state:'detached'})
  for(const i of [1,2,3,4,6,5,0]){
   const btn=p.locator('nav button').nth(i)
   await btn.click()
   if(i!==6)assert.equal(await btn.getAttribute('aria-pressed'),'true')
   if([1,4,6].includes(i))await shot('frost-'+i)
  }
  await p.setViewportSize({width:390,height:780})
  assert.ok(await p.evaluate(()=>document.querySelector('nav').getBoundingClientRect().left>=0))
  await shot('frost-mobile')
  await p.setViewportSize({width:1440,height:900})
  await p.goto('file://'+process.cwd()+'/out/Sanguo-Gallery-V1.html#HERO-401')
  await p.waitForSelector('.side',{timeout:60000})
  await p.waitForFunction(()=>document.querySelector('.id')?.innerText.includes('HERO-401'))
  await p.waitForTimeout(2600)
  await shot('frost-gallery')
  assert.deepEqual(errors,[])
  console.log('PASS HERO-401 standalone, viewpoint controls, mobile, offline gallery deep link')
 }finally{await b.close()}
})()
