const style184=document.createElement('style')
style184.textContent=`
#zx #veil:has(.book184){justify-content:center;padding:1.5vh 2vw;background:#071e1b80}
#zx #paper:has(.book184){width:min(95vw,864px);padding:0;max-height:96vh;border:2px solid #c59858;box-shadow:0 0 0 3px #53351c,0 14px 60px #051712a1;background:linear-gradient(117deg,#fff6da,#f0deb4)}
#zx #paper:has(.book184)>.line{margin:0;background:linear-gradient(110deg,#1b5247,#153b36);border-bottom:3px double #bb9051;padding:10px 20px}
#zx #paper:has(.book184)>.line :is(span,h2,button){color:#ffdf9d;margin:0}
#zx #paper:has(.book184)>.line h2{font:700 clamp(19px,3.6vh,26px) var(--brush);letter-spacing:3px;display:inline-block}
#zx #paper:has(.book184)>.line span{float:right;margin:6px 0 0 20px;letter-spacing:1px}
#zx .book184{padding:12px 19px 17px;font:clamp(13px,1.6vw,16px)/1.5 "Noto Sans CJK SC",sans-serif;color:#513b23}
#zx .book184 nav{display:flex;background:none;padding:0;gap:.45em;align-items:center;margin-bottom:12px}
#zx .book184 button{font:inherit;padding:.43em .84em;min-height:0}
#zx .book184 nav button:last-child{margin-left:auto}
#zx .columns184{display:grid;grid-template-columns:1.75fr 1fr;gap:1.2em}
#zx .plants184{display:grid;grid-template-columns:repeat(4,1fr);gap:.55em;align-content:start;max-height:min(62vh,538px);overflow:auto;padding:3px;scrollbar-width:thin}
#zx #paper .plants184 button{color:#5d381e;border:1px solid #c6a468;box-shadow:inset 0 0 0 2px #ffefca,0 1px 1px #b48a52;background:radial-gradient(ellipse at 50% 38%,#fff7d9,#eed3a0);padding:.34em 0;font-size:.95em;line-height:1.4}
#zx #paper .plants184 .picked184{background:radial-gradient(#407261,#1a4a41);box-shadow:inset 0 0 0 2px #edc780;color:#fff0c8;outline:2px solid #794922}
#zx #paper .plants184 .sprite{display:block;width:100%;height:clamp(44px,10vh,86px);filter:drop-shadow(0 3px 2px #482b1559);margin-bottom:3px}
#zx .book184 aside{background:linear-gradient(135deg,#fff9e8,#f9eacb);border-radius:6px;padding:.6em .85em;border-left:1px solid #b18c56a8}
#zx .book184 aside canvas{display:block;height:clamp(84px,21vh,190px);margin:auto;cursor:grab;touch-action:none;filter:drop-shadow(0 5px 3px #5b3a2352)}
#zx .book184 aside strong{font:700 1.5em var(--brush);color:#713b20}
#zx .book184 aside p{margin:.4em 0}
#zx .book184 aside small{font-size:.9em;line-height:1.6}
#zx .book184 aside span{float:right;color:#9c431e;font-weight:bold}
#zx #paper .book184 .entry .sprite,#zx #paper .entry>span>.sprite{width:2.8em;height:2.8em;margin-right:.5em}
#zx .book184 .entry i.sprite{float:left}
#zx .book184 .entry small{font-size:.88em}
#zx #paper .book184 .short184{color:#a94220}
@media(max-height:540px){
 #zx .book184{padding:7px 12px;font-size:13px}
 #zx .book184 nav{margin-bottom:6px}
 #zx #paper:has(.book184)>.line{padding:4px 14px}
 #zx .book184 aside canvas{height:18vh}
 #zx .book184 aside{padding:.2em .7em}
 #zx .book184 aside p{margin:.22em 0}
}
@media(max-width:620px){
 #zx .book184{padding:8px}
 #zx .columns184{grid-template-columns:1fr;gap:.4em}
 #zx .plants184{max-height:37vh;gap:.3em}
 #zx .book184 aside{border:none;padding:4px}
 #zx .book184 aside canvas{float:left;width:28vw;height:28vw;margin-right:8px}
 #zx .book184 nav{flex-wrap:wrap;gap:.28em}
 #zx .book184 nav button{padding:.4em .65em}
 #zx #paper:has(.book184)>.line span{display:none}
}`
document.head.append(style184)
const seasons184=['春','夏','秋','冬'],kinds184=['灶房','晾晒','酿制','手作']
let selected184='',season184=-1,kind184=0,angle184=-.48
for(const [k,o] of Object.entries(W.flora)){
 chestTips[k]=(o.food?'可随身吃，精力 +'+o.food+'。':'')+[...o.area].map(c=>W.areas[c][0]).join('、')+'可采。'
}
for(const [k,o] of Object.entries(W.crafts))if(k!=='wood')chestTips[k]=o.kind+'出品，可交给掌柜。'
function detail184(k){
 const [name,stack,,,life]=W.items[k],a=W.flora[k],food=W.snacks[k]||W.dishes[k]?.[1],price=W.price(k==='wild'&&season184!==4?{...s,day:season184===1?43:1}:s,k)
 const range=(l,h)=>l===h?l:l+'–'+h
 const info=$('specimen184'),nearby=a&&W.current(s,k)&&W.nearby(s,k).length
 const tool=a?.tool==='axe'?'柴刀或斧头':a?.tool?W.hands[a.tool][0]:'徒手'
 const index=season184===4?W.season(s.day):season184
 const summer=k==='wild'&&index===1?1:0
 const how=a?
  '<p>'+[...a.months].map(i=>seasons184[i]).join('')+'　'+[...a.area].map(c=>W.areas[c][0]).join('、')+'</p>'+
  tip(tool+' · '+a.minutes+' 分 · 耗力 '+a.power+'<br>每次 '+range(k==='ear'&&index===3?1:a.min+summer,a.max+summer)+' 份 · '+range(a.lo,a.hi)+' 天再生'+(a.fungi?' · 雨后更多':'')):
  '<p>'+(W.crafts[k]?'家中'+W.crafts[k].kind+' · '+W.crafts[k].mins+' 分':chestTips[k])+'</p>'
 info.innerHTML='<canvas aria-label="'+name+'，拖动旋转"></canvas><span>'+(price?price+' 文 / 份':'自用')+'</span><strong>'+name+'</strong>'+how+
  tip('每格 '+stack+(life?' · 保鲜 '+life+' 天':' · 可久存')+(food?' · 精力 +'+food:''))+
  row(nearby?hot('就近寻采',':seek '+k):'',soft('转一转',':turn184'))
 const canvas=info.querySelector('canvas')
 let px,frame
 const paint=()=>goods184.render(k,angle184,288,canvas)
 canvas.onpointerdown=e=>{px=e.clientX;canvas.setPointerCapture(e.pointerId)}
 canvas.onpointermove=e=>{
  if(!canvas.hasPointerCapture(e.pointerId))return
  angle184+=(e.clientX-px)*.02;px=e.clientX
  cancelAnimationFrame(frame);frame=requestAnimationFrame(paint)
 }
 paint()
}
function custom184(id){
 if(id==='almanac'){
  if(season184===-1)season184=W.season(s.day)
  const keys=Object.keys(W.items).filter(k=>season184===4||W.flora[k]?.months.includes(String(season184)))
  if(!keys.includes(selected184))selected184=keys.find(k=>W.nearby(s,k).length)||keys[0]
  const nav=[...seasons184,'全部'].map((t,i)=>(season184===i?hot:soft)(t+(W.season(s.day)===i?' · 今':''),':season184 '+i)).join('')
  const grid=keys.map(k=>b(sprite(k)+W.items[k][0],':detail184 '+k,selected184===k?'picked184':'')).join('')
  show('四季物候册','<div class="book184"><nav>'+nav+b('背包',':bag')+'</nav><div class="columns184"><div class="plants184">'+grid+'</div><aside id="specimen184"></aside></div></div>')
  detail184(selected184)
  return true
 }
 if(id==='crafts'){
  const nav=kinds184.map((t,i)=>(kind184===i?hot:soft)(t,':kind184 '+i)).join('')+b('饭桌',':home')
  const rack=s.rack.map(({k,ready},i)=>line(sprite(k)+W.items[k][0],ready<=s.day?hot('收起','collect184 '+i):W.date184(ready)+' 可收')).join('')
  let rows=''
  for(const [k,o] of Object.entries(W.crafts)){
   if(o.kind!==kinds184[kind184])continue
   let ok=true
   const needs=Object.entries(o.parts).map(([item,n])=>{
    const have=W.stock(s,item)
    if(have<n)ok=false
    return '<span class="'+(have<n?'short184':'')+'">'+(W.groupName[item]||W.items[item][0])+' '+have+'/'+n+'</span>'
   }).join('　')
   rows+=line(sprite(k)+W.items[k][0]+' × '+o.qty+' · '+o.mins+' 分 · 耗力 '+o.ep+
    tip(needs+'<br>'+(o.delay?o.delay+' 天后收取　':'')+(o.gain?'精力 +'+o.gain+'　':'')+'每份 '+W.price(s,k)+' 文'),ok?hot('制作','craft184 '+k):soft('缺料','craft184 '+k))
  }
  show('山货加工','<div class="book184"><nav>'+nav+'</nav>'+rack+(s.compost?row(b('取堆肥料 · 余 '+s.compost,'compost184')):'')+tip('背包与家仓合用，先用临期食材。晾晒、酿制各有三格。')+rows+'</div>')
  return true
 }
 return false
}
function dispatch184(op,k){
 if(op==='almanac'){season184=-1;selected184='';panel('almanac')}
 else if(op==='season184'){season184=+k;selected184='';panel('almanac')}
 else if(op==='detail184'){
  selected184=k;angle184=-.48
  for(const el of $('paper').querySelectorAll('.plants184 button'))el.classList.toggle('picked184',el.dataset.op===':detail184 '+k)
  detail184(k)
 }else if(op==='turn184'){angle184+=1;detail184(selected184)}
 else if(op==='kind184'){kind184=+k;panel('crafts')}
 else return false
 return true
}
