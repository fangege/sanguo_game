const {chromium}=require('playwright'),assert=require('node:assert/strict')
const heroes=require('./catalog.json').filter(m=>m.portrait)
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const p=await browser.newPage({viewport:{width:1400,height:915}})
  const errors=[]
  p.on('pageerror',e=>errors.push(e.message))
  p.on('console',e=>{if(e.type()==='error')errors.push(e.text().slice(0,300))})
  p.setDefaultTimeout(90000)
  const url='file://'+process.cwd()+'/out/Sanguo-Gallery-V1.html'
  for(const name of ['诸葛亮','黄忠','郭嘉','马忠','王平','赵云']){
   const m=heroes.find(m=>m.references.some(r=>r.name===name))
   const ref=m.references.find(r=>r.name===name)
   await p.goto(url+'#'+ref.id)
   await p.waitForFunction(id=>document.querySelector('#model-id')?.textContent===id,m.id)
   const select=p.locator('.motion-controls select').first()
   assert.doesNotMatch(await select.innerText(),/摇扇|展令|举弓/)
   if(m.recipeBase==='HERO-403'||m.id==='HERO-403'){
    assert.match(await select.innerText(),/举剑/)
    await select.selectOption('3')
   }else await select.selectOption('2')
   await p.getByLabel('动作进度',{exact:true}).first().evaluate(el=>{el.value=440;el.dispatchEvent(new Event('input',{bubbles:true}))})
   await p.getByRole('button',{name:'面部',exact:true}).click()
   await p.getByRole('searchbox').fill(name)
   await p.locator('.tree-model[data-model="'+m.id+'"]').first().waitFor()
   await p.screenshot({path:'out/roster-'+m.id+'.jpg'})
   const save=p.waitForEvent('download')
   await p.getByRole('button',{name:'导出 GLB'}).click()
   const download=await save
   assert.equal(download.suggestedFilename(),m.id+'.glb')
   const read=require('node:fs').readFileSync
   assert.deepEqual(read(await download.path()),read('assets/'+m.id+'.glb'))
   assert.deepEqual(errors,[])
   console.log('PASS',ref.id,name,m.id)
   await p.goto('about:blank')
  }
 }finally{await browser.close()}
})()
