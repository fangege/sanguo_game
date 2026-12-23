const {chromium}=require('playwright'),assert=require('node:assert/strict'),path=require('node:path')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/usr/bin/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader','--use-gl=angle','--no-zygote','--in-process-gpu']})
 try{
 const p=await b.newPage({viewport:{width:1700,height:1000}});p.on('dialog',d=>d.accept());let errors=[];p.on('pageerror',e=>errors.push(e.message));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())})
 const url='file://'+path.resolve('out/Sanguo-Gallery-V1.html');await p.goto(url+'#MAP-135');await p.locator('.model-pane .pane-metrics').waitFor({timeout:60000})
 await p.getByRole('button',{name:'配色对比',exact:true}).click();await p.waitForFunction(()=>document.querySelectorAll('.pane-metrics').length===2,{},{timeout:60000})
 await p.waitForTimeout(500);assert.equal(await p.locator('.model-pane .hud span').filter({hasText:'MAP-135'}).count(),2)
 const canv=()=>p.locator('.view-surface canvas').evaluateAll(a=>a.map(x=>x.toDataURL()))
 const first=await canv()
 await p.getByRole('button',{name:'应用红色预设'}).click();await p.waitForTimeout(700)
 const changed=await canv();assert.equal(changed[0],first[0],'left canvas remains untouched');assert.notEqual(changed[1],first[1],'right color visibly changes')
 assert.equal(await p.locator('[data-color-key="roof"] input').inputValue(),'#ab3736')
 assert.equal(await p.locator('[data-color-key="flag"] input').inputValue(),'#ab3736')
 await p.locator('.palette-scheme input').fill('朱红试验');await p.getByRole('button',{name:'保存',exact:true}).click()
 await p.getByRole('button',{name:'恢复原色',exact:true}).click();await p.waitForTimeout(500);const reset=await canv();assert.equal(reset[1],first[1],'restore exact original pixels')
 await p.getByRole('combobox',{name:'已保存配色方案'}).selectOption('朱红试验');await p.waitForTimeout(500);assert.equal((await canv())[1],changed[1],'saved scheme restored')
 await p.screenshot({path:'out/palette-compare.png'})
 await p.reload();await p.waitForFunction(()=>document.querySelectorAll('.pane-metrics').length===2,{},{timeout:60000})
 // reopen right inspector after refresh; persisted palette independent
 await p.locator('.model-pane').nth(1).locator('.palette-toggle').click();assert.equal(await p.locator('[data-color-key="roof"] input').inputValue(),'#ab3736')
 await p.locator('.model-pane').nth(0).locator('.palette-toggle').click();assert.notEqual(await p.locator('[data-color-key="roof"] input').inputValue(),'#ab3736')
 await p.getByRole('button',{name:'关闭全部',exact:true}).click()
 for(const id of Array.from({length:15},(_,i)=>'MAP-'+(131+i))){
  await p.getByRole('searchbox').fill(id);await p.locator('[data-model="'+id+'"]').first().click();await p.locator('.pane-metrics').waitFor({timeout:60000});assert.equal(await p.locator('.hud span').first().textContent(),id)
  const toggle=p.locator('.palette-toggle');if(!(await p.locator('.palette-row').count()))await toggle.click()
  const color=p.locator('[data-color-key="roof"] input');await color.waitFor();await p.waitForTimeout(300);let prev=await canv(),orig=await color.inputValue()
  await color.fill(orig==='#ff00ff'?'#00ff00':'#ff00ff');await p.waitForTimeout(450);assert.notEqual((await canv())[0],prev[0],id+' change actual render')
  await p.getByRole('button',{name:'恢复原色',exact:true}).click();await p.waitForTimeout(300)
  console.log('PASS model',id,'groups',await p.locator('.palette-row').count())
 }
 assert.deepEqual(errors,[]);console.log('PASS independent duplicate, rendering changes, original reset, saved scheme, reload and sample model classes')
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exit(1)})
