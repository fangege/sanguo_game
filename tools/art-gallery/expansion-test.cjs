const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']})
 try{
 const p=await browser.newPage({viewport:{width:1440,height:900}})
 const errors=[];p.on('pageerror',e=>errors.push(e.message))
 await p.goto('file://'+process.cwd()+'/out/Sanguo-Gallery-V1.html#HERO-025')
 await p.waitForSelector('.side',{timeout:45000});assert.equal(await p.locator('h1').textContent(),'关羽')
 await p.screenshot({path:'out/hero-check.png'})
 for(const [name,id] of [['成都','MAP-001'],['虎牢关','PASS-061'],['赵云','HERO-316'],['曹操','HERO-165'],['诸葛亮','HERO-303']]){
 await p.getByRole('searchbox').fill(name);await p.waitForSelector('.side',{timeout:45000});assert.equal(await p.locator('#model-id').textContent(),id)
 assert.match(await p.locator('dl').textContent(),/\d+ × \d+|\d+\.\d+ ×/)
 await p.screenshot({path:'out/'+id+'.png'})
 }
 await p.getByRole('searchbox').fill('');await p.getByLabel('文件夹',{exact:true}).selectOption('地图关隘');await p.waitForSelector('.side');assert.equal(await p.locator('.cards > button').count(),6)
 assert.deepEqual(errors,[])
 console.log('PASS game model direct link, six representative models, search, gate folder, no page errors')
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
