const {chromium}=require('playwright'),assert=require('node:assert/strict')
const {readFileSync}=require('node:fs'),{buildSync}=require('esbuild')
const html=readFileSync('out/长沙山水.html','utf8')
const review=readFileSync(__dirname+'/review.js','utf8')
const js=buildSync({stdin:{contents:review.replace('v.init()','window.state=v.snapshot;v.init()'),resolveDir:__dirname},bundle:true,minify:true,write:false})
const city=html.slice(0,html.indexOf('</script><script>',html.indexOf('window.pack=')))+'</script><script>'+js.outputFiles[0].text.replaceAll(/<\/script/gi,'<\\/script')+'</script></body></html>'
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 const p=await browser.newPage({viewport:{width:1096,height:712}}),errors=[]
 p.on('pageerror',e=>{errors.push(e.message);console.error(e.stack.slice(0,400))})
 p.setDefaultTimeout(30000)
 const frame=()=>p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))))
 const capture=async name=>{if(process.env.CAPTURE)await p.screenshot({path:'out/'+name+'.jpg'})}
 try{
  await p.route('http://localhost/**',r=>{
   const path=new URL(r.request().url()).pathname
   if(path==='/city')return r.fulfill({contentType:'text/html',body:city})
   if(path==='/'||path==='/gallery.js')return r.fulfill({path:path==='/'?'out/index.html':'out/gallery.js'})
   if(/^\/models\/[A-Z]+-\d+\.glb$/.test(path))return r.fulfill({path:'assets/'+path.split('/').pop()})
   return r.fulfill({json:path==='/_gallery/folders'?{entries:[]}:[]})
  })
  if(!process.env.CITY_ONLY){
   await p.goto('http://localhost/#SCENE-006')
   await p.waitForSelector('.mwd canvas')
   await frame();await capture('gallery61')
   await p.locator('.mwd .md-foot button').click()
   assert.equal(await p.locator('.mwd .md-foot strong').textContent(),'五花土')
   console.log('PASS SCENE-006 within gallery')
   await p.goto('file://'+process.cwd()+'/out/马王堆一号汉墓.html')
   await frame()
   await p.locator('.md-tools button').nth(1).click()
   assert((await p.evaluate(()=>view.snapshot().zoom))>1)
   await p.locator('.md-tools button').nth(3).click();await frame()
   assert.equal(await p.locator('.md-tag:visible').count(),0)
   await p.locator('.md-tools button').nth(3).click()
   await p.locator('.md-tools button').nth(2).click()
   await p.locator('.md-tag').filter({hasText:'井椁'}).click()
   await p.locator('.md-tag').filter({hasText:'中央棺室'}).click()
   assert.equal(await p.evaluate(()=>view.snapshot().chapter),3)
   const titles=new Set()
   for(const [width,height] of [[800,390],[390,780]]){
    await p.setViewportSize({width,height})
    for(let c=0;c<4;c++){
     await p.locator('[data-chapter]').nth(c).click()
     const count=await p.locator('[data-step]').count()
     for(let i=0;i<count;i++){
      await p.locator('[data-step]').nth(i).click();await frame()
      const [title,stage,overflow]=await p.evaluate(()=>[document.querySelector('.md-foot strong').textContent,document.querySelector('.md-stage').clientHeight,document.body.scrollWidth-innerWidth])
      assert(stage>165&&overflow<=1,JSON.stringify([title,width,stage,overflow]))
      titles.add(title)
     }
    }
   }
   assert.equal(titles.size,18)
   await p.evaluate(()=>{const s=view.snapshot();view.reset();view.restore(s)})
   assert.equal(await p.locator('.md-foot strong').textContent(),'T 形帛画')
   console.log('PASS all 18 views in landscape & portrait, zoom, labels, shortcuts, restore')
  }
  if(!process.env.VIEW_ONLY){
   await p.setViewportSize({width:816,height:490})
   p.setDefaultTimeout(150000)
   await p.goto('http://localhost/city')
   await p.waitForSelector('body.ready #play',{state:'attached'})
   const visit=i=>p.evaluate(i=>{const m=document.querySelector('#visit');m.value=i;m.dispatchEvent(new Event('change',{bubbles:true}))},i)
   await visit(23);await frame();await capture('menu61')
   assert.equal(await p.evaluate(()=>state().temple.mawangdui),true)
   await p.locator('.md-exit').click()
   assert.equal(await p.evaluate(()=>state().stage),0)
   console.log('PASS 访古 + button return')
   await visit(26)
   const player=()=>p.evaluate(()=>JSON.parse(state().life).state.player)
   await p.evaluate(()=>{
    const ui=document.querySelector('.cs-life')
    ui.querySelector('select[aria-label=前往地点]').value=14
    ui.querySelector('[data-cmd=go]').click()
   })
   await frame();const origin=await player();console.log('street',origin)
   assert.equal(await p.locator('.cs-life [data-cmd=act]').textContent(),'观展')
   await capture('street61')
   await p.keyboard.press('e')
   await p.waitForSelector('.mwd canvas')
   await p.locator('[data-chapter="2"]').click()
   assert.equal(await p.evaluate(()=>state().temple.chapter),2)
   await p.keyboard.press('Escape')
   assert.equal(await p.locator('.mwd').count(),0)
   assert.deepEqual(await player(),origin)
   await p.keyboard.down('s');await frame();await p.keyboard.up('s')
   assert.notDeepEqual((await player()).slice(0,2),origin.slice(0,2))
   console.log('PASS street E, Esc, exact return, walking after exit')
  }
  assert.deepEqual(errors,[])
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
