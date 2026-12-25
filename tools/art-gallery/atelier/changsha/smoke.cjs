const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
 const p=await b.newPage({viewport:{width:1460,height:940}}),errors=[]
 p.setDefaultTimeout(75000)
 p.on('pageerror',e=>{errors.push(e.message);console.log(String(e).slice(0,200))})
 p.on('console',m=>{if(m.type()==='error'){errors.push(m.text());console.log(m.text().slice(-800))}})
 const gallery=process.argv.includes('--gallery')
 await p.goto('file://'+process.cwd()+'/out/'+(gallery?'Sanguo-Gallery-V1.html#SCENE-002':'长沙山水.html'))
 const click=async text=>p.getByRole('button',{name:text,exact:true}).first().click()
 const snap=async name=>{await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))));await p.screenshot({path:'out/cs-'+name+'.jpg',quality:94});console.log(name)}
 if(gallery){
  await click('暂停动态');assert.equal(await p.locator('#model-id').textContent(),'SCENE-002');await snap('gallery')
  await click('20 米等高线');await click('全图');await snap('map');await click('20 米等高线');await click('湘江');await click('雨天');await snap('rain')
 }else{
  await p.waitForSelector('body.ready #play');await click('暂停');await p.keyboard.press('h')
  for(let i=0;i<4;i++){await p.evaluate(i=>document.querySelectorAll('#poses button')[i].click(),i);await snap(i)}
  await p.evaluate(()=>document.querySelector('#iso').click());await snap('contours')
 }
 assert.deepEqual(errors,[])
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
