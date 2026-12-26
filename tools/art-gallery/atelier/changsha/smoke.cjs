const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
 const gallery=process.argv.includes('--gallery'),mobile=process.argv.includes('--mobile')
 const p=await b.newPage({deviceScaleFactor:process.env.DPR?Number(process.env.DPR):1,viewport:mobile?{width:390,height:844}:{width:1340,height:875}}),errors=[]
 p.setDefaultTimeout(400000)
 p.on('pageerror',e=>{errors.push(e.message);console.log(String(e).slice(0,200))})
 p.on('console',m=>{if(m.type()==='error'){errors.push(m.text());console.log(m.text().slice(-800))}})
 if(gallery&&process.argv.includes('--served')){
  await p.route('http://localhost/**',async route=>{
   const path=new URL(route.request().url()).pathname
   if(path==='/')return route.fulfill({path:'out/index.html'})
   if(path==='/gallery.js')return route.fulfill({path:'out/gallery.js'})
   if(/^\/models\/[A-Z]+-\d+\.glb$/.test(path))return route.fulfill({path:'assets/'+path.split('/').pop()})
   return route.fulfill({json:path==='/_gallery/folders'?{entries:[]}:[]})
  })
  await p.goto('http://localhost/#SCENE-002')
 }else await p.goto('file://'+process.cwd()+'/out/'+(gallery?'Sanguo-Gallery-V1.html#SCENE-002':'长沙山水.html'))
 const click=async text=>p.getByRole('button',{name:text,exact:true}).first().click()
 const snap=async name=>{await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))));await p.screenshot({path:'out/'+(mobile?'mob':gallery?'museum':'city')+'-'+name+'.jpg',quality:94});console.log(name)}
 if(gallery){
  const pause=p.getByRole('button',{name:'暂停动态',exact:true}).first()
  await pause.waitFor()
  await p.waitForSelector('.side',{state:'attached'})
  await pause.evaluate(b=>b.click())
  assert.equal(await p.locator('#model-id').textContent(),'SCENE-002')
 }
 else{await p.waitForSelector('body.ready #play');await p.locator('#play').evaluate(b=>b.click());await p.keyboard.press('h')}
 const sel=p.locator('select[aria-label="访古地点"]').first()
 assert.equal(await sel.locator('option').count(),22)
 await snap(0)
 for(let i of process.env.SHOTS?.split(',').map(Number)||(mobile?[15,17,18,20,24]:[6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24])){
  await sel.evaluate((e,i)=>{e.value=String(i);e.dispatchEvent(new Event('change',{bubbles:true}))},i)
  await snap(i)
 }
 if(process.env.SHOTS){assert.deepEqual(errors,[]);return}
 if(!gallery)await p.keyboard.press('h')
 if(mobile){await p.setViewportSize({width:860,height:390});if(gallery)await click('全屏');await snap('wide')}
 await click('明清九门');await snap('nine')
 if(!mobile)assert.equal(await p.locator('.wall-label:visible').count(),9)
 await click('纯山水');await snap('nature')
 assert.equal(await p.locator('.wall-label:visible').count(),0)
 await click('清代城景');await click('湘江');await snap('river')
 if(gallery){await click('20 米等高线');await click('全图');await snap('map');await click('20 米等高线');await click('府城');await click('雨天');await snap('rain')}
 assert.deepEqual(errors,[])
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
