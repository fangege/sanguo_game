const {chromium}=require('playwright'),assert=require('node:assert/strict')
const fs=require('node:fs'),path=require('node:path'),{buildSync}=require('esbuild')
// Use the shipped offline asset pack. Expose only the public snapshot method
// in this test bundle. The browser owns the frame clock throughout.
const review=fs.readFileSync(__dirname+'/review.js','utf8')
const js=buildSync({stdin:{contents:review.replace('v.init()','window.state=v.snapshot;v.init()'),resolveDir:__dirname},bundle:true,minify:true,write:false})
const html=fs.readFileSync('out/长沙山水.html','utf8')
const source=html.slice(0,html.indexOf('</script><script>',html.indexOf('window.pack=')))+'</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script></body></html>'
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const p=await browser.newPage({viewport:{width:800,height:490},deviceScaleFactor:.82})
  const errors=[]
  p.on('pageerror',e=>{errors.push(e.message);console.log(e.message)})
  p.setDefaultTimeout(180000)
  await p.route('http://localhost/',r=>r.fulfill({contentType:'text/html',body:source}))
  await p.goto('http://localhost/')
  await p.waitForSelector('body.ready #play',{state:'attached'})
  const frame=()=>p.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>resolve(state().temple))))
  const visit=i=>p.evaluate(i=>{const m=document.querySelector('#visit');m.value=i;m.dispatchEvent(new Event('change',{bubbles:true}))},i)
  await visit(26)
  for(const [stage,site,threshold] of [[10,4,75],[8,9,15],[9,10,64]]){
   const origin=await p.evaluate(i=>{
    const life=document.querySelector('.cs-life')
    life.querySelector('select[aria-label=前往地点]').value=i
    life.querySelector('[data-cmd=go]').click()
    return JSON.parse(state().life).state.player
   },site)
   if(site===9)await p.evaluate(()=>document.querySelector('.cs-life [data-cmd=act]').click())
   else await p.keyboard.press('e')
   const entry=await frame()
   assert(entry.walking&&entry.stage===stage&&entry.pos[2]<threshold&&entry.camera[2]<threshold)
   console.log('inside',stage,entry.pos,entry.camera)
   const jpeg=await p.evaluate(()=>document.querySelector('.kf canvas').toDataURL('image/jpeg',.9).split(',')[1])
   fs.writeFileSync(path.join('out','inside-'+stage+'.jpg'),Buffer.from(jpeg,'base64'))
   const key=site===9?'ArrowUp':'w'
   await p.keyboard.down(key)
   const samples=[]
   for(let i=0;i<12&&new Set(samples).size<3;i++)samples.push((await frame()).pos[2])
   await p.keyboard.up(key)
   assert(new Set(samples).size>=3&&samples.at(-1)<entry.pos[2],JSON.stringify(samples))
   const stop=await frame()
   assert.deepEqual((await frame()).pos,stop.pos)
   console.log('moved and stopped',stage,samples)
   if(site===10)await p.keyboard.press('Escape')
   else await p.evaluate(()=>document.querySelector('.kf .return').click())
   assert.equal(await p.locator('.kf').count(),0)
   assert.deepEqual(await p.evaluate(()=>JSON.parse(state().life).state.player),origin)
  }
  assert.deepEqual(errors,[])
  console.log('PASS multi-frame native walking, keyboard and button entry, stop, exact return')
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
