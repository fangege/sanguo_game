const {chromium}=require('playwright'),assert=require('node:assert/strict')
const list=require('../../catalog.json').filter(m=>m.folder==='长沙模型库')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try {
 const p=await b.newPage({viewport:{width:1270,height:824}}),errors=[]
 p.setDefaultTimeout(155000)
 p.on('pageerror',e=>{errors.push(e.message);console.log(String(e).slice(0,200))})
 await p.route('http://localhost/**',async route=>{
  const path=new URL(route.request().url()).pathname
  if(path==='/')return route.fulfill({path:'out/index.html'})
  if(path==='/gallery.js')return route.fulfill({path:'out/gallery.js'})
  if(/^\/models\/[A-Z]+-\d+\.glb$/.test(path))return route.fulfill({path:'assets/'+path.split('/').pop()})
  return route.fulfill({json:path==='/_gallery/folders'?{entries:[]}:[]})
 })
 assert.equal(list.length,72)
 await p.goto('http://localhost/#CS-006')
 await p.waitForSelector('.side')
 await p.getByRole('searchbox').fill('长沙模型库')
 for(const {id,name} of list.filter(m=>!process.env.NEW_ONLY||Number(m.id.slice(3))>=28).sort((a,b)=>a.id==='CS-006'?-1:b.id==='CS-006'?1:0)){
  const item=p.locator('.tree-model[data-model="'+id+'"]').first()
  await item.click();await p.waitForSelector('.side')
  assert.equal(await p.locator('#model-id').textContent(),id)
  assert.equal(await p.locator('h1').textContent(),name)
  if(id==='CS-006')await p.screenshot({path:'out/library.jpg',quality:94})
  await p.locator('.model-pane.active canvas').first().screenshot({path:'out/'+id+'.jpg',quality:94,style:'.model-pane .top,.model-pane .foot,.model-pane .side,.model-pane .hud,.pane-metrics{visibility:hidden!important}'})
  console.log('PASS',id,name)
 }
 assert.deepEqual(errors,[])
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
