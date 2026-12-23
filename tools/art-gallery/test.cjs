const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']})
 try{
 const p=await browser.newPage({viewport:{width:1440,height:900}})
 p.on('pageerror',e=>console.error(e));p.on('dialog',d=>d.accept())
 await p.goto('file://'+process.cwd()+'/out/Sanguo-Gallery-V1.html')
 await p.waitForSelector('.side',{timeout:45000})
 for(let i=0;i<3;i++){
  await p.locator('nav button').nth(i).click();await p.waitForTimeout(350)
  assert.match(await p.innerText('.id'),new RegExp('CITY-00'+(i+1)))
  await p.screenshot({path:'out/gallery'+i+'.png'})
 }
 await p.click('text=需修改');assert.ok((await p.innerText('.msg')).includes('填写'))
 await p.fill('textarea','测试修改');await p.click('text=需修改');await p.waitForSelector('.id .revise')
 await p.reload();await p.waitForSelector('.id .revise')
 await p.click('text=审核通过');await p.waitForSelector('.id .approved')
 await p.click('text=记录 (2)');assert.ok((await p.innerText('.log')).includes('测试修改'))
 for(const label of ['正面','侧面','俯视','背面','旋转','暂停','线框','线框','光向','近景','远景','六角','单体'])await p.getByText(label,{exact:true}).click()
 await p.locator('nav button').first().click()
 await p.setViewportSize({width:390,height:844});await p.waitForTimeout(500)
 assert.ok(await p.evaluate(()=>document.documentElement.scrollWidth<=390))
 console.log('PASS three models, camera controls, history, reload, mobile')
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
