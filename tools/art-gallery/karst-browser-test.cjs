const {chromium}=require('playwright'),assert=require('node:assert/strict'),path=require('node:path')
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME||process.env.CHROME_BIN,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader','--disable-dev-shm-usage']})
 try{
  const p=await browser.newPage({viewport:{width:1600,height:940}});p.setDefaultTimeout(60000)
  const errors=[];p.on('pageerror',e=>errors.push(e.message));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())})
  const url='file://'+path.resolve('out/Sanguo-Gallery-V1.html')
  await p.goto(url+'#ENV-049');await p.locator('.pane-metrics').first().waitFor()
  for(let i=49;i<=54;i++){
   const id='ENV-0'+i;await p.getByRole('searchbox').fill(id);await p.locator('[data-model="'+id+'"]').first().click();await p.waitForFunction(id=>document.querySelector('#model-id')?.textContent===id,id);await p.locator('.pane-metrics').first().waitFor()
   assert.match(await p.locator('.pane-metrics').first().innerText(),/\d[\d,]+/)
   const cv=p.locator('.view-surface canvas').first();const a=await cv.evaluate(x=>x.toDataURL());await p.getByText('俯视',{exact:true}).first().click();await p.waitForTimeout(300);assert.notEqual(await cv.evaluate(x=>x.toDataURL()),a,id+' rotates');await p.getByText('正面',{exact:true}).first().click()
   await p.screenshot({path:'out/'+id+'-gallery.png'});console.log('PASS',id)
  }
  await p.getByRole('button',{name:'配色对比',exact:true}).click();await p.waitForFunction(()=>document.querySelectorAll('.pane-metrics').length===2)
  const canvas=()=>p.locator('.view-surface canvas').evaluateAll(a=>a.map(x=>x.toDataURL()));await p.waitForTimeout(700);const first=await canvas()
  const inputs=p.locator('.palette-row input[type=color]');assert.equal(await inputs.count(),4);await inputs.first().fill('#b59975');await p.waitForTimeout(500);const changed=await canvas();assert.equal(changed[0],first[0]);assert.notEqual(changed[1],first[1]);await p.getByRole('button',{name:'恢复原色',exact:true}).click();await p.waitForTimeout(500);assert.deepEqual(await canvas(),first);await p.screenshot({path:'out/karst-gallery-compare.png'});assert.deepEqual(errors,[])
  console.log('PASS six model load, ortho change, split independent recolor & exact reset')
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exit(1)})
