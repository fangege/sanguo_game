const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const p=await b.newPage({viewport:{width:1360,height:880}})
  p.setDefaultTimeout(90000)
  const errors=[]
  p.on('pageerror',e=>errors.push(e.message))
  p.on('console',e=>{if(e.type()==='error')errors.push(e.text().slice(0,500))})
  const file='file://'+process.cwd()+'/out/'
  const scrub=()=>p.getByLabel('动作进度',{exact:true}).evaluate(el=>{
   el.value=440;el.dispatchEvent(new Event('input',{bubbles:true}))
  })
  const check=async (select,names)=>{
   await select.waitFor()
   assert.deepEqual(await select.locator('option').allTextContents(),names)
   await select.selectOption('2')
   await scrub()
  }
  for(const [id,names] of [['HERO-402',['待机','慢走','奔跑','冲锋','突刺','受击','扬蹄']],['HERO-403',['待机','慢走','奔跑','摇扇','号令','观星','颔首','冲锋','受击','扬蹄']]]){
   await p.goto(file+id+'.html')
   await p.waitForSelector('#err',{state:'detached'})
   await check(p.locator('#clip'),names)
   for(const name of ['换色','面部','正侧','背面','斜前'])await p.getByRole('button',{name,exact:true}).click()
   await p.goto(file+'Sanguo-Gallery-V1.html#'+id)
   await p.waitForFunction(id=>document.querySelector('.id')?.innerText.includes(id),id)
   await check(p.locator('.motion-controls select').first(),names)
   for(const name of ['面部','斜视']){
    await p.getByRole('button',{name,exact:true}).click()
    await p.waitForTimeout(650)
    await p.screenshot({path:'out/'+id+'-'+name+'.png'})
   }
   assert.deepEqual(errors,[])
   console.log('PASS',id,'standalone + gallery, pose, portrait, full view')
  }
 }finally{await b.close()}
})()
