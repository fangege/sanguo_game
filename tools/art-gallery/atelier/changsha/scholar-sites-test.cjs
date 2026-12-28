const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const p=await b.newPage({viewport:{width:520,height:320}}),errors=[]
  p.setDefaultTimeout(110000)
  p.on('pageerror',e=>{errors.push(e.message);console.error(e.message.slice(0,200))})
  for(const name of ['古开福寺','岳麓书院','麓山寺','马王堆一号汉墓']){
   await p.goto('file://'+process.cwd()+'/out/'+name+'.html')
   await p.locator(name.startsWith('马王堆')?'.md-bottom':'[data-view="2"]').click()
   const pos=()=>p.evaluate(()=>window.view.snapshot().pos)
   const start=await pos()
   for(const k of ['k','j','Space']){
    await p.keyboard.press(k)
    await p.evaluate(()=>new Promise(r=>{
     let n=0
     const f=()=>++n>=4?r():requestAnimationFrame(f)
     requestAnimationFrame(f)
    }))
   }
   assert.deepEqual(await pos(),start)
   await p.keyboard.down('Shift');await p.keyboard.down('w')
   await p.waitForFunction(a=>window.view.snapshot().pos.some((v,i)=>Math.abs(a[i]-v)>.001),start)
   await p.keyboard.up('w');await p.keyboard.up('Shift')
   assert.deepEqual(errors,[])
   console.log('PASS',name,'action keys, fixed position & movement')
  }
 }finally{await b.close()}
})().catch(err=>{console.error(err);process.exitCode=1})
