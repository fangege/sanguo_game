import {byways} from './byways.js'
import {ridgeways} from './ridgeways.js'
import {network,nextStep} from './itineraries.js'
import {terrain,extent} from './atlas-terrain.js'
import {atlasStyle} from './atlas-style.js'
import {dist,limit,gates} from './walk.js'
import {lanes} from './villages.js'
import {sites,east,west,bell,gateState} from './life.js'
import {banks} from './county.js'
import {eras} from './linxiang.js'
import {rimDistance} from './marches.js'
const [L,T,W,H]=extent,TAU=2*Math.PI
const categories=[
 ['城内与名胜',[0,1,2,3,4,9,10,14]],
 ['渡口与水运',[5,6,7,36,37,15]],
 ['集市与歇脚',[39,40,41,42,43,38,11,8]],
 ['乡里',[25,26,27,28,29,30,31,32,33,34,35,12,13,44,45]],
 ['城门',gates.map((_,i)=>16+i)],['登山步道',[51,52,53,46,47,48,49,50]], ['山野小径',[54,55,56,57,58,59]]
]
const colors=['#94442c','#186978','#92611e','#3d6640','#635049','#386345','#986124']
const alias={2:'衙门 官府',9:'书院 岳麓山',10:'岳麓山',51:'岳麓山 溪流 石桥',52:'岳麓山 枫林 凉亭',53:'岳麓山 远眺',46:'岳麓山 山顶 登高 观景',12:'鹅湖 黎托',14:'马王堆 一号汉墓 井椁 辛追',36:'浏阳河',37:'东屯渡'}
export const points=categories.flatMap(([label,ids],type)=>ids.map(id=>{
 const [name,p]=sites[id]
 return {id,name,p,type,label,keywords:[name,label,alias[id]||''].join(' ')}
}))
const entry=id=>points.find(o=>o.id===id)
const side=p=>p[0]<(p[1]>590?524:536)
const eastBank=p=>p[0]>830&&p[1]<585
export function direction(p,b){
 const dx=b[0]-p[0],dz=b[1]-p[1],a=Math.atan2(dx,-dz)
 return {a,heading:['北','东北','东','东南','南','西南','西','西北'][Math.round(a*8/TAU+8)%8],d:Math.hypot(dx,dz)}
}
function note(o,p,s){
 if(o.type===4){
  const g=gates[o.id-16]
  return '城门'+gateState(g,s.t,s.player,s.hold)+' · 06:00 开，19:00 关'
 }
 if(o.type===1&&[6,7,36,37].includes(o.id))return s.stop?'今日停航':(o.id>35?'浏阳河':'湘江')+' · 靠近渡口按 E 搭船'
 if(side(o.p)!==side(p))return '过湘江可到'+(side(p)?'道岸渡':'文津渡')+'搭船'
 if(eastBank(o.p)!==eastBank(p))return '过浏阳河可到'+(eastBank(p)?'浏阳河东埠':'东屯渡西埠')+'搭船'
 if(o.type===6)return '从岔口沿窄径进山野，两端均接回大路'
 if(o.type===5)return ['从麓山寺沿盘山道登顶','从岳麓山顶往西沿山脊走','渔湾渡西北山道','捞刀河北岸向东北登坡','从黎圫水乡沿南边茶道走','从书院岔口向北走到溪上石桥','过清风峡石桥后沿枫林往西走','从爱晚亭往南沿山道登台'][o.id-46]
 return o.id===10?'从书院岔口经清风峡、爱晚亭上山':o.id<0?'自定标记 · 按直线指示方位':'关图后按方位走，或直接前往'
}
function path(c,ps,color,width){
 c.beginPath()
 for(const [x,z] of ps)c.lineTo(x,z)
 c.strokeStyle=color;c.lineWidth=width;c.stroke()
}
function dot(c,x,y,r,color,border,w=1.5){
 c.beginPath();c.arc(x,y,r,0,TAU);c.fillStyle=color;c.fill()
 if(border){c.strokeStyle=border;c.lineWidth=w;c.stroke()}
}
export function atlas(ui,geo,district,day,on,resume){
 const graph=network(geo)
 let itinerary=[],guidance=[],lastMarker,guideStart
 const dialog=document.createElement('div')
 dialog.className='atlas';dialog.hidden=true
 dialog.setAttribute('role','dialog');dialog.setAttribute('aria-modal','true');dialog.setAttribute('aria-label','长沙府全图')
 dialog.innerHTML='<style>'+atlasStyle+'</style>'+
 '<div class="atlas-top"><strong>长沙府舆图</strong><i>拖动移图 · 滚轮或双指缩放 · 点选标记</i><button class="index-toggle">地名</button><button class="all">全境</button><button class="center">我的位置</button><button class="back">返回 ×</button></div>'+
 '<div class="index"><input type="search" placeholder="查找地名" aria-label="查找地名" maxlength="24"><div class="atlas-list"></div></div>'+
 '<div class="atlas-view"><canvas class="fu-map" aria-label="长沙府道路、地形与地点，北向上"></canvas><div class="atlas-controls"><button aria-label="放大地图">＋</button><button aria-label="缩小地图">−</button></div><div class="atlas-key"><b>▲ 我的位置</b><em>◆ 标记</em> ● 地点　┄ 航线</div></div>'+
 '<div class="atlas-foot"><div aria-live="polite"><strong></strong><small></small></div><button class="clear">清除标记</button><button class="jump">前往</button><button class="mark primary">标记并返回</button></div>'
 ui.append(dialog)
 const $=q=>dialog.querySelector(q),btn=q=>$('.'+q),list=btn('atlas-list'),field=$('input'),index=btn('index')
 const canvas=$('canvas'),c=canvas.getContext('2d')
 const compass=ui.querySelector('.local-map'),guide=document.createElement('button')
 compass.tabIndex=0;compass.setAttribute('role','button');compass.setAttribute('aria-label','打开地图');compass.title='打开地图 · M'
 guide.hidden=true;guide.className='direction';guide.innerHTML='<b>↑</b><span></span>';ui.append(guide)
 let layer,selected,w,h,pan,zoom,hits=[],frame=0,lastText=''
 const s=()=>day.s
 function target(){
  const m=s().marker
  if(!m)return
  return m.id>=0?entry(m.id):{id:-1,name:'自定标记',type:-1,p:m.p}
 }
 function hud(p,bearing){
  const m=target()
  guide.hidden=!m||s().follow>=0
  if(guide.hidden)return
  if(s().marker!==lastMarker||!guideStart||dist(p,guideStart)>.25){
   lastMarker=s().marker
   guideStart=p.slice()
   guidance=graph.route(p,m.id)
  }
  const next=nextStep(p,guidance)
  const {a,heading}=direction(p,next||m.p)
  const d=dist(p,m.p)
  const t=m.name+' · '+(d<1.6?'已抵达':next?'沿路向'+heading:heading+' '+Math.round(d)+' 格')
  if(lastText!==t){guide.lastChild.textContent=t;lastText=t}
  guide.firstChild.style.transform='rotate('+(a+bearing)+'rad)'
  return {point:m.p,steps:guidance}
 }
 function listPlaces(){
  list.replaceChildren()
  const q=field.value.trim()
  for(const [group] of categories){
   const rows=points.filter(o=>o.label===group&&o.keywords.includes(q))
   if(!rows.length)continue
   const title=document.createElement('h4');title.textContent=group;list.append(title)
   for(const o of rows){
    const b=document.createElement('button'),d=document.createElement('small')
    b.dataset.site=o.id;b.textContent=o.name.replace('东郊集 · ','');d.textContent=direction(s().player,o.p).heading
    b.append(d);list.append(b)
   }
  }
  if(!list.children.length)list.textContent='未找到地点'
  list.scrollTop=0
 }
 const factor=()=>Math.min(w/W,h/H)*zoom
 const xy=([x,z])=>[w/2+(x-pan[0])*factor(),h/2+(z-pan[1])*factor()]
 const survey=([x,y])=>[pan[0]+(x-w/2)/factor(),pan[1]+(y-h/2)/factor()]
 function schedule(){if(!frame&&!dialog.hidden)frame=requestAnimationFrame(draw)}
 function setView(p,z){
  zoom=limit(z,1,32)
  pan=[limit(p[0],L,L+W),limit(p[1],T,T+H)]
  schedule()
 }
 function fit(){setView([L+W/2,T+H/2],1)}
 function detail(p){setView(p,Math.max(4,Math.min(w,h)/82/Math.min(w/W,h/H)))}
 function overview(ps){
  const x=ps.map(p=>p[0]),z=ps.map(p=>p[1])
  const l=Math.min(...x),r=Math.max(...x),t=Math.min(...z),b=Math.max(...z)
  const k=Math.min(w/Math.max(82,r-l+18),h/Math.max(82,b-t+18))*.83
  if(k<=Math.min(w/W,h/H))fit()
  else setView([(l+r)/2,(t+b)/2],k/Math.min(w/W,h/H))
 }
 function resize(){
  if(dialog.hidden)return
  w=canvas.clientWidth;h=canvas.clientHeight
  const ratio=Math.min(2,window.devicePixelRatio||1)
  canvas.width=Math.round(w*ratio);canvas.height=Math.round(h*ratio);schedule()
 }
 function zoomAt(from,to,z){
  const anchor=survey(from)
  zoom=limit(z,1,32)
  const k=factor()
  setView([anchor[0]-(to[0]-w/2)/k,anchor[1]-(to[1]-h/2)/k],zoom)
 }
 function select(o,move=false){
  selected=o
  itinerary=o?graph.route(s().player,o.id):[]
  const p=s().player,nearest=points.reduce((a,b)=>dist(p,a.p)<dist(p,b.p)?a:b)
  const {heading,d}=direction(p,o?.p||nearest.p)
  const title=o?o.name+' · '+(d<1.6?'已抵达':heading+' '+Math.round(d)+' 格'):'离我最近 · '+nearest.name+' '+Math.round(dist(p,nearest.p))+' 格'
  $('.atlas-foot strong').textContent=title
  $('.atlas-foot small').textContent=o?note(o,p,s()):'第 '+s().day+' 日　'+bell(s().t)+' · '+(s().follow>=0?'金色为跟随视角':'看图中，时辰暂停')
  if(itinerary.length){
   const transfers=itinerary.some(s=>s.boat)
   $('.atlas-foot small').textContent=transfers?'朱线步行 · 蓝色虚线乘渡'+(s().stop?'（今日停航，可用竹筏）':' · 到埠按 E'):o.type===4||o.type===6?note(o,p,s()):'沿朱线行走 · 标记后小地图同步显示'
  }
  btn('mark').hidden=!o;btn('clear').hidden=!s().marker
  btn('jump').hidden=!o||o.id<0;btn('jump').disabled=!!s().ride
  if(s().ride&&o)$('.atlas-foot small').textContent='乘船中，靠岸后可快速前往'
  for(const b of list.querySelectorAll('button'))b.classList.toggle('chosen',+b.dataset.site===o?.id)
  if(move&&o){
   overview([p,o.p,...itinerary.map(e=>e.a)])
   index.classList.remove('open')
  }
  schedule()
 }
 function draw(){
  frame=0
  if(dialog.hidden||!w||!h)return
  layer??=terrain(district.land)
  const k=factor(),[u,v]=xy([L,T]),small=w<610||h<340
  c.setTransform(canvas.width/w,0,0,canvas.height/h,0,0)
  c.fillStyle='#152f2b';c.fillRect(0,0,w,h)
  c.save();c.beginPath();c.rect(u,v,W*k,H*k);c.clip()
  c.drawImage(layer,u,v,W*k,H*k)
  c.translate(u-L*k,v-T*k);c.scale(k,k);c.lineJoin='round';c.lineCap='round'
  const ring=eras[0].ring.concat([eras[0].ring[0]])
  path(c,ring,'#694f36',Math.max(1.7/k,1));c.fillStyle='#dfbf8c';c.fill()
  if(k>3){
   c.fillStyle='#ab815e'
   for(const home of geo.houses)c.fillRect(home.x-.81,home.z-.66,1.62,1.32)
  }
  const routes=[...lanes,geo.hill,...ridgeways,...geo.trip.roads,...geo.trip.piers,...byways]
  for(const [color,size] of [['#986332',2.45],['#ffeab1',1.22]]){
   for(const ps of routes)path(c,ps,color,Math.max(size/k,size*.44))
   for(const [x,z,a,b,r] of district.streets)path(c,[[x,z],[a,b]],color,Math.max(size*.42/k,r*(size===2.45?1.95:1.55)))
  }
  window.__ice?.riskLayer?.(c)
  c.setLineDash([4/k,4/k])
  for(const ps of [[east,west],banks])path(c,ps,'#fbfff4',2/k)
  for(const {a,b,boat} of itinerary){
   c.setLineDash(boat?[5/k,4/k]:[])
   path(c,[a,b],boat?'#005d87':'#be3926',Math.max(3.2/k,.34))
  }
  c.restore()
  c.lineJoin='round';c.textBaseline='middle';c.textAlign='center'
  c.font='600 '+(small?11:14)+'px serif'
  const terrainLabels=[]
  for(const [name,x,z] of [['捞 刀 河',666,284],['湘 江',544,491],['岳 麓 山',449,648],['浏 阳 河',772,480],['橘 子 洲',536,555]]){
   const [a,b]=xy([x,z])
   if(small&&w<470&&zoom<1.3)continue
   terrainLabels.push([a-25,b-7,a+25,b+7])
   c.fillStyle='#183f37';c.strokeStyle='#e7e9c2bd';c.lineWidth=2.8
   c.strokeText(name,a,b);c.fillText(name,a,b)
  }
  const [x,y]=xy(s().player),o=selected||target()
  const used=[...terrainLabels,[5,5,45,56],[w-51,0,w,98],[x-13,y-13,x+13,y+13]]
  if(!small)used.push([w/2-137,h-40,w/2+137,h])
  hits=[]
  function nameplate(point,a,b,priority){
   const name=point.name.replace('东郊集 · ','')
   c.font='600 '+(small?11:13)+'px "Noto Serif CJK SC",serif'
   const len=c.measureText(name).width+11,H=small?17:21
   for(const [dx,dy] of [[8,-H/2],[-len-8,-H/2],[-len/2,-H-10],[-len/2,10]]){
    const l=a+dx,t=b+dy,r=l+len,f=t+H
    if(l<1||t<1||r>w-1||f>h-1||used.some(([i,j,m,n])=>l<m+3&&r>i-3&&t<n+2&&f>j-2))continue
    used.push([l,t,r,f]);hits.push({l,t,r,f,point})
    c.fillStyle=priority?'#9c3827':'#f9eac9f5';c.strokeStyle=priority?'#ffdda0':'#8268449c';c.lineWidth=1
    c.beginPath();c.roundRect(l,t,len,H,4);c.fill();c.stroke()
    c.fillStyle=priority?'#fff5ce':'#253c2e';c.fillText(name,l+len/2,t+H*.5+.5)
    break
   }
  }
  const ordered=[0,52,51,53,46,47,48,49,50,44,45,4,9,14,25,39,12,26,3,6,7,10,2,27,36,37,5,11,15,13,28,29,30,31,32,33,34,35]
  const order=id=>ordered.includes(id)?ordered.indexOf(id):100+id
  const visible=points.filter(a=>a.id!==o?.id).sort((a,b)=>order(a.id)-order(b.id))
  if(window.__ice)visible.unshift(...window.__ice.places)
  if(o)visible.unshift(o)
  for(const m of visible){
   const [a,b]=xy(m.p),sel=m===o
   if(a<0||a>w||b<0||b>h)continue
   if(!sel&&k<4&&m.type===4)continue
   const radius=sel?6:small?3.2:4.5
   if(!sel&&used.some(([l,t,r,f])=>l<a&&a<r&&t<b&&b<f))continue
   dot(c,a,b,radius,sel?'#c73d26':colors[m.type],'#fff4d5',1.6)
   if(sel){c.strokeStyle='#b13c26';c.lineWidth=2;c.strokeRect(a-9,b-9,18,18)}
   hits.push({point:m,l:a-8,t:b-8,r:a+8,f:b+8})
   used.push([a-radius,b-radius,a+radius,b+radius])
   if(sel||zoom>1.3||order(m.id)<(small?17:70))nameplate(m,a,b,sel)
  }
  const arrow=(px,py,a,color)=>{
   c.save();c.translate(px,py);c.rotate(a)
   dot(c,0,0,12,color,'#fff5d5',2)
   c.fillStyle='#fff';c.beginPath();c.moveTo(0,-9);c.lineTo(7,7);c.lineTo(0,4);c.lineTo(-7,7);c.fill();c.restore()
  }
  if(s().follow>=0){
   const q=day.poses[s().follow],pos=xy(q.p)
   arrow(...pos,-s().bearing,'#996324')
   if(Math.hypot(pos[0]-x,pos[1]-y)>23)nameplate({name:'跟随中',p:q.p,id:-1},...pos,true)
  }
  arrow(x,y,s().follow<0?-s().bearing:Math.PI-s().yaw,'#165da2')
  c.save();c.translate(26,34)
  dot(c,0,0,17,'#173932dd','#e5cc8c')
  c.font='bold 11px serif';c.fillStyle='#fff2c4';c.fillText('北',0,-7)
  c.beginPath();c.moveTo(0,0);c.lineTo(5,11);c.lineTo(0,8);c.lineTo(-5,11);c.fill();c.restore()
 }
 function close(){
  dialog.hidden=true;index.classList.remove('open');pointers.clear();ui.querySelector('[data-cmd=map]').focus({preventScroll:true});resume()
 }
 function open(){
  dialog.hidden=false;field.value='';listPlaces();resize()
  const m=target()
  if(!m)overview([s().player,[433,236],[919,696]])
  select(m,!!m);btn('back').focus({preventScroll:true})
 }
 function pick(p){
  const hit=hits.find(({l,t,r,f})=>p[0]>=l&&p[0]<=r&&p[1]>=t&&p[1]<=f)
  if(hit){select(hit.point);return}
  const dest=survey(p)
  if(rimDistance(...dest)>0)select({name:'自定标记',p:dest,id:-1})
 }
 const pointers=new Map()
 let drag=false,origin
 const coords=e=>{const b=canvas.getBoundingClientRect();return [e.clientX-b.left,e.clientY-b.top]}
 function pinch(){
  const [a,b]=pointers.values()
  return b?{center:[(a[0]+b[0])/2,(a[1]+b[1])/2],size:Math.max(1,dist(a,b))}:{center:a,size:1}
 }
 on(canvas,'pointerdown',e=>{
  if(e.button!==0)return
  canvas.setPointerCapture(e.pointerId);pointers.set(e.pointerId,coords(e))
  drag=pointers.size>1;origin=coords(e)
 })
 on(canvas,'pointermove',e=>{
  if(!pointers.has(e.pointerId))return
  const prev=pinch(),p=coords(e);pointers.set(e.pointerId,p)
  if(!drag&&dist(origin,p)<4)return
  drag=true
  const next=pinch();zoomAt(prev.center,next.center,zoom*next.size/prev.size)
 })
 on(canvas,'pointerup',e=>{if(pointers.delete(e.pointerId)&&!drag)pick(coords(e))})
 on(canvas,'lostpointercapture',e=>pointers.delete(e.pointerId))
 on(canvas,'wheel',e=>{e.preventDefault();zoomAt(coords(e),coords(e),zoom*Math.exp(-e.deltaY*.0017))},{passive:false})
 on(btn('atlas-controls'),'click',e=>{
  if(e.target.tagName==='BUTTON')setView(pan,zoom*(e.target===e.currentTarget.firstChild?1.65:1/1.65))
 })
 on(btn('all'),'click',fit);on(btn('center'),'click',()=>detail(s().player))
 on(btn('back'),'click',close);on(btn('index-toggle'),'click',()=>index.classList.toggle('open'))
 on(btn('mark'),'click',()=>{s().marker={id:selected.id,p:selected.p.slice(0,2)};close()})
 on(btn('clear'),'click',()=>{delete s().marker;select(null)})
 on(btn('jump'),'click',()=>{if(!s().ride&&selected?.id>=0){day.place(selected.id);delete s().marker;close()}})
 on(list,'click',e=>{const b=e.target.closest('button');if(b)select(entry(+b.dataset.site),true)})
 on(field,'input',listPlaces)
 on(field,'keydown',e=>{if(e.key==='Enter'&&!e.isComposing)list.querySelector('button')?.click()})
 const observer=new ResizeObserver(resize);observer.observe(canvas)
 return {open,close,hud,compass,get visible(){return !dialog.hidden},destroy(){observer.disconnect();cancelAnimationFrame(frame);layer=null}}
}
