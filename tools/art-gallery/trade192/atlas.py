"""Render a field guide directly from the in-game meshes. Requires Playwright."""
from pathlib import Path
from playwright.sync_api import sync_playwright
import base64,os,sys
src=Path(sys.argv[1]).read_text()
code=src[src.index('const hamlet167='):src.index('function makeYard(T,z,W)')]
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME'),args=['--no-sandbox'])
 p=b.new_page()
 data=p.evaluate('()=>{'+code+"""
 const canvas=document.createElement('canvas'),ctx=canvas.getContext('2d')
 canvas.width=1920;canvas.height=3744
 const ink='#26453a',paper='#fbf5e4',cream='#ffedbe',muted='#71583f'
 const rect=(x,y,w,h,c)=>{ctx.fillStyle=c;ctx.fillRect(x,y,w,h)}
 function label(text,x,y,n,c=ink,bold=false,align='left'){
  ctx.fillStyle=c;ctx.textAlign=align;ctx.font=(bold?'bold ':'')+n+'px "Noto Sans CJK SC",sans-serif';ctx.fillText(text,x,y)
 }
 const W=Winter(),shops=W.market192,keys=[...new Set(shops.flatMap(m=>m.stock))]
 if(keys.length!==88||new Set(keys.map(k=>goods184.icon(k))).size!==88)throw Error('missing image or duplicate icon')
 const all=[...Object.keys(W.items),...Object.keys(kits192),...Object.keys(packs192)]
 if(new Set(all.map(k=>goods184.icon(k))).size!==146)throw Error('icon collision')
 const rust='#a14120'
 function tile(k,m,x,y,w){
  const n=W.goodsName(k).replace('布包 · ','布包')
  ctx.drawImage(goods184.render(k,-.43,196),x+w/2-50,y+2,100,100)
  label(n,x+w/2,y+124,n.length>=6?19:22,ink,true,'center')
  label(W.supply192(m,k)+' 文',x+w/2,y+155,22,rust,false,'center')
 }
 rect(0,0,1920,3744,paper)
 rect(0,0,1920,164,ink)
 label('六镇商街',56,105,73,cream,true)
 label('长沙府   /   V1.92.0',1858,71,29,cream,true,'right')
 label('18 家店铺     ·     88 种商品     ·     售价以文计',1858,120,26,paper,false,'right')
 label('Q  家书 · 商街选店      /      E  柜台买卖      /      B  背包装配',508,99,29,paper)
 const groups=[...new Set(shops.map(m=>m.town))]
 const heads=['粮米、四季种子与农具','铁器、干粮与行装','蔬果、豆品与米粉','木作、茶饮与山货','渔获、钓具与货栈','扩包、精钢工具与酒食']
 for(const [i,town] of groups.entries()){
  const y=188+498*i
  label('0'+(i+1),52,y+40,30,rust,true)
  label(W.spots[town][0],115,y+40,37,ink,true)
  label(heads[i],340,y+39,26,muted)
  rect(680,y+27,1186,2,'#d7c79d')
  for(const [j,m] of shops.filter(m=>m.town===town).entries()){
   const x=52+j*612,hue='#'+m.paint.toString(16).padStart(6,'0')
   rect(x,y+64,594,414,'#e0cba0')
   rect(x+2,y+66,590,410,'#fffaed')
   rect(x,y+64,594,61,hue)
   label(m.title,x+20,y+104,30,paper,true)
   label(m.who,x+192,y+103,24,paper)
   label(W.time(m.open)+' – '+W.time(m.close),x+566,y+103,23,paper,false,'right')
   const goods=m.stock.filter(k=>!W.seedList.includes(k))
   const cols=Math.max(2,Math.ceil(goods.length/2))
   goods.forEach((k,a)=>tile(k,m,x+7+a%cols*580/cols,y+130+Math.floor(a/cols)*169,580/cols))
   if(m.i===1)label('另售下方 20 种种子',x+444,y+396,23,rust,true,'center')
  }
 }
 rect(0,3190,1920,554,'#ebdfc3')
 label('春禾种铺   /   四季种子',55,3251,35,ink,true)
 label('按主种季排列，白萝卜和细葱也能在春天种。',1860,3250,26,muted,false,'right')
 for(const c of W.cropList){
  const i=c.i,x=52+920*(Math.floor(i/5)%2),y=3276+Math.floor(i/10)*181
  if(i%5===0){rect(x,y+12,68,144,['#527544','#1d6e67','#a64f29','#446279'][c.month]);label('春夏秋冬'[c.month],x+34,y+97,37,paper,true,'center')}
  tile(c.seed,shops[1],x+77+(i%5)*164,y,164)
 }
 rect(0,3655,1920,89,ink)
 label('每日补货。手持种子可用木耧播种器。买下工具即可永久使用，同类工具可随时更换。',55,3711,28,cream)
 return canvas.toDataURL()
 }""")
 Path(sys.argv[2]).write_bytes(base64.b64decode(data.split(',')[1]))
 print('PASS 146 unique icons including 88 products')
 b.close()
