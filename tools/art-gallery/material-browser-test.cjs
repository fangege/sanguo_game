// Exercise the game-only foliage/altitude channels in the actual offline bundle.
const {chromium}=require('playwright'),assert=require('node:assert/strict'),path=require('node:path')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']})
 try{
  const page=await b.newPage({viewport:{width:1152,height:720}})
  const failures=[]
  page.on('pageerror',e=>failures.push(e.message))
  page.on('console',m=>{if(m.type()==='error')failures.push(m.text().slice(0,120))})
  const url='file://'+path.resolve('out/Sanguo-Gallery-V1.html')
  await page.goto(url+'#ENV-026')
  for(const id of ['ENV-026','ENV-027','ENV-022','ENV-025','HEX-010','MAP-135','HEX-048']){
   if(id!=='ENV-026'){
    await page.getByRole('searchbox').fill(id)
    await page.locator('[data-model="'+id+'"]').first().click()
   }
   await page.waitForFunction(id=>document.querySelector('#model-id')?.textContent===id&&document.querySelector('.pane-metrics'),id,{timeout:60000})
   await page.waitForTimeout(600)
   const canvas=page.locator('.view-surface canvas').first()
   assert(await canvas.evaluate(c=>c.toDataURL().length>8500),id)
   assert.deepEqual(failures,[])
   console.log('PASS',id)
   await page.getByRole('button',{name:'关闭全部',exact:true}).click()
  }
 }finally{await b.close()}
})()
