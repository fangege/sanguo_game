const {chromium}=require('playwright'),assert=require('node:assert/strict')
const catalog=require('./catalog.json')
;(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader']})
 try{
  const p=await browser.newPage({viewport:{width:1600,height:960}}),errors=[]
  p.on('pageerror',e=>errors.push(e.message))
  await p.goto('file://'+process.cwd()+'/out/Sanguo-Gallery-V1.html#HERO-025')
  await p.waitForSelector('.side',{timeout:45000})
  assert.equal(await p.locator('.theme-chips span').count(),3)
  assert.match(await p.locator('.usage-details').textContent(),/六角战场/)
  const select=p.getByLabel('使用主题')
  for(const t of ['classic','hero','scroll','shared','archive']){
   await select.selectOption(t)
   const expect=catalog.filter(m=>t==='shared'?m.themes.length>1:t==='archive'?!m.themes.length:m.themes.includes(t))
   assert.equal(await p.locator('.cards > button').count(),expect.length)
  }
  await select.selectOption('scroll');await p.getByRole('searchbox').fill('虎牢关')
  const gate=catalog.find(m=>m.id.startsWith('PASS')&&m.themes.includes('scroll'))
  await p.locator('.cards button').filter({has:p.getByText(gate.id,{exact:true})}).click()
  await p.waitForSelector('.side');assert.equal(await p.locator('#model-id').textContent(),gate.id)
  await p.locator('.usage-details summary').click()
  assert.match(await p.locator('.usage-details').textContent(),/虎牢关/)
  await p.screenshot({path:'out/theme-test.png'})
  await select.selectOption('hero');await p.getByRole('searchbox').fill('虎牢关')
  assert.equal(await p.locator('.cards button').count(),1)
  assert.notEqual(await p.locator('#model-id').textContent(),gate.id)
  await p.getByRole('button',{name:'左右对比'}).click()
  await p.waitForFunction(()=>document.querySelectorAll('.model-pane .side').length===2)
  assert.equal(await p.locator('.model-pane canvas').count(),2)
  assert.deepEqual(errors,[])
  console.log('PASS all theme filters, shared/archived, entity lookup, theme-specific models, detail and comparison')
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
