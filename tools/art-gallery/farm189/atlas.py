"""Render a field guide directly from the in-game meshes. Requires Playwright."""
from pathlib import Path
from playwright.sync_api import sync_playwright
import base64,os,sys
src=Path(sys.argv[1]).read_text()
code=src[src.index('const crops189='):src.index('function sceneGoods184(')]
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME'),args=['--no-sandbox'])
 p=b.new_page()
 data=p.evaluate('()=>{'+code+"""
 const canvas=document.createElement('canvas'),ctx=canvas.getContext('2d')
 canvas.width=1540;canvas.height=2650
 const ink='#26453a',paper='#fbf5e4',cream='#ffedbe',muted='#71583f'
 const rect=(x,y,w,h,c)=>{ctx.fillStyle=c;ctx.fillRect(x,y,w,h)}
 function label(text,x,y,n,c=ink,bold=false,align='left'){
  ctx.fillStyle=c;ctx.textAlign=align;ctx.font=(bold?'bold ':'')+n+'px "Noto Sans CJK SC",sans-serif';ctx.fillText(text,x,y)
 }
 rect(0,0,1540,2650,paper)
 rect(0,0,1540,152,ink)
 label('竹溪农事',56,95,62,cream,true)
 label('四季作物图鉴',365,92,39,paper)
 label('长沙府   /   V1.89.0',1480,90,32,cream,false,'right')
 rect(0,152,1540,80,'#efdfbb')
 const columns=['种子','播种','出芽','展叶','成形','成熟','收成']
 label('主种季',52,203,25,muted);label('作物',172,203,25,muted)
 columns.forEach((t,i)=>label(t,391+i*138,203,26,muted,true,'center'))
 label('成熟 / 每格产量',1298,203,24,muted)
 const ids=new Set(),imgs=new Set()
 for(const c of Object.values(crops189)){
  const y=232+116*c.i,base=y-116*(c.i%5)
  if(c.i%5===0){
   rect(0,base,136,580,['#547552','#256e61','#a8612c','#4d6678'][c.month])
   label('春夏秋冬'[c.month],68,base+308,53,cream,true,'center')
   rect(136,base,1404,2,'#b99862')
  }
  if(c.i%5%2)rect(136,y,1404,116,'#f4eacf')
  label(c.name,171,y+69,34,ink,true)
  const keys=[c.seed,...[0,1,2,3,4].map(n=>'plot_'+c.k+'_'+n),c.k]
  keys.forEach((key,j)=>{
   ids.add(key);imgs.add(goods184.icon(key))
   ctx.drawImage(goods184.render(key,-.48,204),340+j*138,y+7,102,102)
  })
  label(c.days+' 天  /  '+c.qty+' 份',1298,y+(c.again?53:68),27)
  if(c.again)label('每 '+c.again+' 天再收',1298,y+87,23,'#a9522e')
 }
 if(ids.size!==140||imgs.size!==140)throw Error('duplicate icon')
 rect(0,2552,1540,98,ink)
 label('每日浇水才能生长，雨天自动浇透。白萝卜和细葱可从冬天种到春天。',55,2614,29,paper)
 return canvas.toDataURL()
 }""")
 Path(sys.argv[2]).write_bytes(base64.b64decode(data.split(',')[1]))
 print('PASS 140 distinct guide icons')
 b.close()
