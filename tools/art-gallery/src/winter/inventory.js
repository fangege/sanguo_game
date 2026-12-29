import {chestArt} from './inventory-art.js'

// Item keys follow Winter.items. Artwork is shared by the standalone and private builds.
const chestKeys='rice wood veg rock fruit wild fish egg seed grain log rot free letter lunch knife hammer hoe pail saw bag store jar cash home'.split(' ')
const chestNames={knife:'旧柴刀',hammer:'小石锤',hoe:'旧锄',pail:'田桶',saw:'木锯',lunch:'饭盒'}
const chestTips={rice:'淘米下锅，做两人的家常饭。',wood:'生火煮饭，每锅用一捆。',free:'从门外拾来的引火柴。',letter:'替街坊写信换来的米。',veg:'能做青菜饭，也可配鱼和鸡蛋。',fish:'和冬菜一起做鱼汤饭。',egg:'在灶房做鸡蛋饭。',wild:'只剩一份米时，两份野菜能熬粥。',rock:'修补屋顶、扩建仓房，也能出售。',fruit:'山里摘的冬果，趁新鲜卖掉。',seed:'留到开春，在自家田畦播种。',grain:'春耕用的稻种。',log:'修屋和扩仓用得上。',rot:'鲜货过期后留下的堆肥料。',knife:'用来砍柴。',hammer:'用来开采石料。',hoe:'开春前清理田畦。',pail:'农田用的水桶。',saw:'收在工具柜，用来锯开倒木。',lunch:'随身携带，在路上也能吃。'}
const chestRice=k=>k==='rice'||k==='letter'
export function chestStacks(rows,items,jar=false){
 const out=[]
 rows.forEach(({k,n,exp},index)=>{
  if(jar&&!chestRice(k))return
  const size=items[k][1]
  for(let offset=0;offset<n;offset+=size)out.push({k,n:Math.min(size,n-offset),index,exp,offset})
 })
 return out
}
export function makeChest({W,$,state,near,run,notice}){
 const paper=$('paper'),veil=$('veil')
 const style=document.createElement('style')
 style.textContent=chestCSS
 document.head.append(style)
 let mode='',pick='',pages={},slots={},other='',drag=null
 const icon=k=>{
  const i=chestKeys.indexOf(k)
  return '<i class="ci" aria-hidden="true" style="background-position:'+i%5*25+'% '+Math.floor(i/5)*25+'%"></i>'
 }
 const button=(label,cmd,cls='',attrs='')=>'<button type="button" class="'+cls+'" data-ch="'+cmd+'" '+attrs+'>'+label+'</button>'
 const label=k=>W.items[k]?.[0]||chestNames[k]
 const tools=s=>['knife','hammer',...['hoe','pail','saw'].filter(k=>s.tool[k]),...(s.me?.place==='饭盒'?['lunch']:[])]
 function tile(id){
  const item=slots[id],s=state()
  if(!item)return '<span class="slot blank" aria-hidden="true"></span>'
  const {k,n,exp,src}=item,selected=id===pick
  const name=label(k)+(n?' × '+n:'')+(exp?' · 冬月'+(exp+14)+'日到期':'')
  const flag=src==='store'&&s.tag===k?'备':exp&&exp<=s.day+1?(exp===s.day?'今':'明'):''
  return button(icon(k)+(n?'<b>'+n+'</b>':'')+(flag?'<em>'+flag+'</em>':''),'pick '+id,'slot'+(selected?' chosen':''),'aria-label="'+name+'" title="'+name+'" aria-pressed="'+selected+'"')
 }
 function grid(src,cap,cols,step,jar=false){
  const arr=chestStacks(state()[src],W.items,jar)
  const count=Math.max(1,Math.ceil(Math.max(cap,arr.length)/step))
  const page=pages[src]=Math.min(pages[src]||0,count-1)
  let ids=[]
  for(let i=page*step;i<Math.min((page+1)*step,Math.max(cap,arr.length));i++){
   const id=src+i
   ids.push(id)
   if(arr[i])slots[id]={...arr[i],src}
  }
  const pager=count===1?'':'<div class="pager">'+button('‹','prev '+src,'','aria-label="上一页" '+(!page?'disabled':''))+(page+1)+'/'+count+button('›','next '+src,'','aria-label="下一页" '+(page===count-1?'disabled':''))+'</div>'
  return {ids,pager,cols}
 }
 const board=g=>'<div class="squares" style="--cols:'+g.cols+'">'+g.ids.map(tile).join('')+'</div>'
 function display(id,reset=false){
  let s=state(),home=near('home'),city=near('city')
  if(id==='locker'&&!city||id==='jar'&&!home)id='bag'
  if(reset||mode!==id){pages={};pick=''}
  mode=id;slots={}
  let jar=id==='jar',bank=id==='locker'
  other=bank?'locker':home?'store':''
  const bag=grid('bag',s.cap,s.cap===10?5:4,s.cap===10?10:8)
  const shared=s.size-W.slots(s.store.filter(x=>!chestRice(x.k)))
  const box=other&&grid(other,bank?24:jar?shared:s.size,jar?4:6,jar?8:24,jar)
  let gear=tools(s).map(k=>{slots[k]={k,src:'tools'};return k})
  if(!slots[pick])pick=(jar&&box.ids.find(i=>slots[i]))||bag.ids.find(i=>slots[i]&&(!jar||chestRice(slots[i].k)))||(other&&box.ids.find(i=>slots[i]))||bag.ids.find(i=>slots[i])||gear[0]||''
  const bar=(k,title,used,max,pager)=>'<div class="chead">'+icon(k)+'<strong>'+title+'</strong><span>'+used+' / '+max+'</span>'+pager+'</div>'
  const bagView='<section data-bin="bag">'+bar('bag','随身背包',W.slots(s.bag),s.cap,bag.pager)+board(bag)+
   '<div class="tooltitle">随身用具</div><div class="squares gear" style="--cols:'+Math.max(5,gear.length)+'">'+gear.map(tile).join('')+Array(Math.max(0,5-gear.length)).fill(tile('')).join('')+'</div></section>'
  const rice=W.rice(s),fuel=W.wood(s)
  const jarView='<div class="riceInfo">'+icon('jar')+'<div><strong>存米 '+rice+' 份</strong><span>灶柴 '+fuel+' 捆　·　够两人做 '+Math.min(fuel,Math.floor(rice/2))+' 锅白饭</span></div></div>'
  let right=other?'<section data-bin="'+other+'">'+bar(bank?'store':jar?'jar':'store',bank?'太平街货栈':jar?'家中米缸':'西厢家仓',jar?W.slots(s.store.filter(x=>chestRice(x.k))):W.slots(s[other]),bank?24:jar?shared:s.size,box.pager)+(jar?jarView:'')+board(box)+(jar?'<div class="riceHint">米缸与家仓共用格位　·　只收大米和代笔米</div>':'')+'</section>':''
  const tabs=home?'<div class="switcher">'+button(icon('store')+'家仓',':bag',jar?'':'current')+button(icon('jar')+'米缸','jar',jar?'current':'')+'</div>':''
  let quick=home?button('饭桌',':home')+(jar?button('米粮入缸','unload rice','main'):button('米柴菜种入仓','unload')+button('全部入仓','unload all','main'))+
   (s.tag?button('装包 · '+label(s.tag),'loadtag'):'')+(!jar&&s.size<96?button('扩仓','expand'):''):bank?button('回铺子',':city'):city?button('货栈寄存',':locker','main'):''
  const a=slots[pick]
  let detail='<div class="empty">背包里还没有物品</div>'
  if(a){
   const {src,k,n,exp}=a,fromBag=src==='bag',tool=src==='tools',sum=tool?0:W.count(s[src],k)
   const verb=bank?fromBag?'寄存':'领回':fromBag?'存':'取'
   let actions=''
   if(tool){if(k==='lunch')actions=button('吃饭','eat','main')}
   else if(other&&(!jar||chestRice(k))){
    actions=button(verb+' 1','one',n===1?'main':'')+(n>1?button(verb+'整格','stack','main'):'')+(sum>n?button(verb+'全部 '+sum,'all'):'')
    if(src==='store'&&s.goals?.[3])actions+=button(s.tag===k?'取消备货':'备货','tag '+k)
   }else if(jar)actions=button('切到家仓',':bag')
   const info=tool?(k==='saw'?'工具柜':k==='lunch'?s.me.dish:'腰带'):(fromBag?'背包':bank?'货栈':jar?'米缸':'家仓')+' · 每格 '+W.items[k][1]+(exp?' · 冬月'+(14+exp)+'日到期':'')
   detail=icon(k)+'<div class="description"><strong>'+label(k)+(n?' × '+n:'')+'</strong><span>'+info+'</span><div>'+chestTips[k]+'</div></div><div class="moves">'+actions+'</div>'
  }
  const title=bank?'行囊与货栈':home?'行囊与家仓':'随身行囊'
  veil.className='zxChest';veil.hidden=false
  paper.innerHTML='<div class="chestWrap'+(jar?' isJar':'')+(!other?' solo':'')+'" role="dialog" aria-label="'+title+'"><div class="mast"><strong>'+title+'</strong>'+tabs+'<div class="clock">冬月'+(14+s.day)+'日　'+W.time(s.t)+'</div><div class="purse">'+icon('cash')+s.cash+' 文</div>'+button('×',':close','cross','aria-label="关闭"')+'</div>'+
    '<div class="bins">'+bagView+right+'</div><div class="focusItem" aria-live="polite">'+detail+'</div>'+
    '<div class="quick">'+button('行路',':map')+quick+'</div></div>'
  if(reset)paper.scrollTop=0
 }
 function move(how,from=pick){
  const a=slots[from]
  if(!a||!other||a.src==='tools')return
  if(mode==='jar'&&!chestRice(a.k))return notice('米缸只收米，其他物品请放入家仓')
  const op=other==='locker'?(a.src==='bag'?'stash':'retrieve'):(a.src==='bag'?'put':'take')
  const n=how==='all'?W.count(state()[a.src],a.k):how==='one'?1:a.n
  const before=state()
  run(op+' '+a.k+' '+n,how==='all'?null:a.index)
  if(state()!==before&&slots[from]?.k!==a.k){
   pick=Object.keys(slots).find(i=>slots[i].k===a.k&&slots[i].src!==a.src)||''
   display(mode)
  }
 }
 function click(cmd){
  const [op,key]=cmd.split(' ')
  if(op==='pick'){pick=key;display(mode);paper.querySelector('.chosen')?.focus({preventScroll:true});return}
  if(op==='prev'||op==='next'){pages[key]+=op==='next'?1:-1;pick='';display(mode);return}
  if(['one','stack','all'].includes(op))return move(op)
  if(op==='expand'){
   paper.querySelector('.focusItem').innerHTML=icon('store')+'<div class="description"><strong>扩到 '+(state().size===24?48:96)+' 格</strong><span>'+(state().size===24?'木料 6 · 120 文':'木料 12 · 石料 6 · 360 文')+'</span></div><div class="moves">'+button('取消','cancel')+button('确认扩仓','extend','main')+'</div>'
   return
  }
  if(op==='cancel')return display(mode)
  run(cmd)
 }
 paper.addEventListener('click',e=>{
  const cmd=e.target.closest('button[data-ch]')?.dataset.ch
  if(cmd){e.stopPropagation();click(cmd)}
 })
 // Drag across bins to move one stack. Leave taps for inspection, including touch.
 paper.addEventListener('pointerdown',e=>{
  const el=e.target.closest('.slot[data-ch]'),id=el?.dataset.ch.split(' ')[1]
  if(veil.hidden||!other||!el||!slots[id]||slots[id].src==='tools'||e.button!==0||!e.isPrimary)return
  drag={id,x:e.clientX,y:e.clientY,p:e.pointerId,el}
  el.setPointerCapture(e.pointerId)
 })
 paper.addEventListener('pointermove',e=>{
  if(!drag||e.pointerId!==drag.p)return
  if(!drag.ghost&&Math.hypot(e.clientX-drag.x,e.clientY-drag.y)<8)return
  if(!drag.ghost){drag.ghost=drag.el.querySelector('.ci').cloneNode();drag.ghost.classList.add('floating');paper.append(drag.ghost)}
  drag.ghost.style.transform='translate('+e.clientX+'px,'+e.clientY+'px) translate(-50%,-50%)'
 })
 function end(e){
  if(!drag||drag.p!==e.pointerId)return
  const {ghost,id}=drag;drag=null
  if(!ghost)return
  ghost.remove()
  const dest=document.elementFromPoint(e.clientX,e.clientY)?.closest('[data-bin]')?.dataset.bin
  if(e.type==='pointerup'&&dest&&dest!==slots[id]?.src)move('stack',id)
 }
 for(const evt of ['pointerup','pointercancel','lostpointercapture'])paper.addEventListener(evt,end)
 return display
}
const chestCSS=`
#zx:has(.zxChest:not([hidden])) .hud{display:none}
#zx #veil.zxChest{justify-content:center;align-items:center;padding:8px;background:radial-gradient(ellipse,#13282055,#0919139c);backdrop-filter:blur(3px)}
#zx #veil.zxChest:not([hidden])~#note{top:3%;left:50%;bottom:auto;pointer-events:none}
#zx .zxChest #paper{
 --u:min(7.25vw,11.1vh,81px);--gap:calc(var(--u)*.085);--gold:#ffdf91;
 font:clamp(12px,calc(var(--u)*.225),17px)/1.35 "Microsoft YaHei","Noto Sans CJK SC",sans-serif;
 width:auto;max-width:100%;max-height:calc(100dvh - 16px);padding:4px;
 background:linear-gradient(100deg,#754225,#bc7841 8%,#70371f 55%,#a56535 90%,#502713);
 border:2px solid #402013;box-shadow:0 12px 35px #0e120fc4,inset 0 0 0 2px #e6a959,0 0 0 1px #ffda84;
 border-radius:15px;overflow:auto;overscroll-behavior:contain;color:#472e1c;user-select:none
}
#zx .zxChest .chestWrap{border:2px solid #552c19;border-radius:10px;overflow:hidden;
 background:radial-gradient(ellipse at 42% 42%,#fff3ce,#efd49d 85%,#d09d60);box-shadow:inset 0 0 12px #9651246e}
#zx .zxChest button{border:1px solid #8e542d;box-shadow:inset 0 1px #fff3cc,0 2px #83451f;min-height:0;
 background:linear-gradient(#fff0c7,#e6b96f);padding:.43em .82em;border-radius:6px;color:#562f1d;line-height:1.32;font-weight:600;white-space:nowrap;touch-action:manipulation}
#zx .zxChest button.main{color:#fff4d4;background:linear-gradient(#307362,#15463c);border-color:#14382e;box-shadow:inset 0 1px #8cb294,0 2px #172f25}
#zx .zxChest button:hover{filter:brightness(1.09)}
#zx .zxChest button:focus-visible{outline:2px solid #e08c32;outline-offset:2px}
#zx .zxChest button:active{translate:0 1px}
#zx .zxChest button:disabled{opacity:.45;cursor:default}
#zx .zxChest .ci{display:inline-block;width:2em;height:2em;flex:none;background-image:url("${chestArt}");background-size:500% 500%;pointer-events:none;filter:drop-shadow(0 1px .5px #4625074a)}
#zx .zxChest .mast,#zx .zxChest .focusItem{display:flex;align-items:center;gap:.85em;background-color:#16463e;color:#ffeab3;padding:.55em 1.1em;
 background-image:radial-gradient(ellipse at 0 100%,transparent 60%,#ffe4a109 62%,transparent 67%),radial-gradient(ellipse at 100% 100%,transparent 60%,#ffe4a109 62%,transparent 67%),linear-gradient(107deg,#20584c,#123935 65%,#21594b);
 background-size:28px 14px,28px 14px,100% 100%;border-bottom:2px solid #ba843f;box-shadow:inset 0 -2px #0a2f28,inset 0 2px #3f7560}
#zx .zxChest .mast strong{font:700 1.45em var(--brush);letter-spacing:.09em;white-space:nowrap;text-shadow:0 2px #142b1e}
#zx .zxChest .mast .switcher,#zx .zxChest .mast button,#zx .zxChest .purse{display:flex;align-items:center;gap:.35em}
#zx .zxChest .mast .switcher{gap:.42em}
#zx .zxChest .mast button{background:#0d302d99;color:#ffeecc;border:1px solid #7e9a7c;box-shadow:none;padding:.13em .65em .16em .4em}
#zx .zxChest .mast button.current{background:linear-gradient(#ffe8ab,#dca14e);border-color:#f8cc72;color:#492912;box-shadow:inset 0 1px #fff8cc,0 2px 3px #1116}
#zx .zxChest .mast .cross{justify-content:center;width:1.48em;height:1.48em;background:#873e28;color:#fff4d4;border:1px solid #e4a453;font:1.5em/1 sans-serif;padding:0;box-shadow:inset 0 1px #d98a50,0 2px #481e15;border-radius:50%}
#zx .zxChest .clock{margin-left:auto;font-size:.88em;color:#e3ddbd;white-space:nowrap}
#zx .zxChest .purse{background:#0c2926a6;box-shadow:inset 0 0 0 1px #b9985559;border-radius:20px;padding:0 .7em 0 .25em;font-weight:700;white-space:nowrap}
#zx .zxChest .bins{display:flex;gap:calc(var(--u)*.48);justify-content:center;padding:.5em 1.2em .95em}
#zx .zxChest [data-bin]{position:relative;flex:none}
#zx .zxChest [data-bin=bag]{width:calc(5*var(--u) + 4*var(--gap) + 12px)}
#zx .zxChest .bins section+section{width:calc(6*var(--u) + 5*var(--gap) + 12px)}
#zx .zxChest .bins section+section:before{content:'';position:absolute;left:calc(-.24*var(--u));top:7%;height:90%;width:2px;background:linear-gradient(transparent,#b68147 22%,#bb8348 75%,transparent);box-shadow:1px 0 #fff2c999}
#zx .zxChest .chead,#zx .zxChest .pager{display:flex;align-items:center;gap:.45em}
#zx .zxChest .chead{min-height:calc(var(--u)*.75);padding-bottom:.25em}
#zx .zxChest .chead .ci{width:2.55em;height:2.55em}
#zx .zxChest .chead strong{font:700 1.23em var(--brush);color:#472616}
#zx .zxChest .chead span{margin-left:auto;font:bold .94em/1.5 Georgia,serif;color:#693f24;white-space:nowrap}
#zx .zxChest .pager{font-size:.9em}
#zx .zxChest .pager button{font:1.4em/1 sans-serif;padding:.03em .31em}
#zx .zxChest .squares{display:grid;grid-template-columns:repeat(var(--cols),minmax(0,1fr));gap:var(--gap);padding:6px;box-shadow:inset 0 2px 3px #36150c,inset 0 0 0 2px #62371b,0 2px #fff4c2; background:repeating-linear-gradient(3deg,#8b552d 0,#8b552d 3px,#925930 4px,#774524 9px);border-radius:8px}
#zx .zxChest .slot{display:grid;place-items:center;position:relative;aspect-ratio:1;width:100%;height:auto;min-width:0;padding:0;touch-action:none;border-radius:10%;border:1px solid #5b341d;
 background:radial-gradient(ellipse at 50% 62%,#ffe7ac,#e6b975 77%,#d39b51);box-shadow:inset 0 2px 3px #83502485,inset 0 -1px #fbe0a4,0 1px #c28945}
#zx .zxChest .slot.blank{background:linear-gradient(150deg,#b98952,#d5ab71);box-shadow:inset 0 2px 4px #69351788,0 1px #d4944f}
#zx .zxChest .slot.blank:before{content:'';width:10%;height:10%;rotate:45deg;border:1px solid #91522460;box-shadow:1px 1px #ffe4a857}
#zx .zxChest .slot.chosen{background:radial-gradient(#fff4d5,#ffce68);border-color:#fff1bc;outline:2px solid #ffcf52;box-shadow:inset 0 0 0 2px #c8771e,0 0 0 3px #a95a18,0 0 10px 3px #ffc443a1;z-index:1}
#zx .zxChest .slot .ci{width:88%;height:88%;position:absolute}
#zx .zxChest .slot b{position:absolute;bottom:.03em;right:.19em;font:900 clamp(12px,calc(var(--u)*.25),21px)/1.1 Georgia,serif;color:#fff8df;text-shadow:0 2px 2px #371903;-webkit-text-stroke:3px #381c0d;paint-order:stroke fill}
#zx .zxChest .slot em{position:absolute;top:-2px;left:-2px;color:#fff2d6;background:#a53824;border:1px solid #ffd783;border-radius:4px;padding:.1em .2em;font:700 .75em/1.2 var(--brush)}
#zx .zxChest .tooltitle{display:flex;align-items:center;gap:1em;font:700 1em var(--brush);color:#83522c;margin:.6em 0 .48em}
#zx .zxChest .tooltitle:after{content:'';flex:1;height:1px;background:#a46b3e6e;box-shadow:0 1px #fff2cf}
#zx .zxChest .gear{background:#29574b;box-shadow:inset 0 0 0 2px #163a31,0 2px #fff5ca}
#zx .zxChest .gear .slot:not(.chosen){background:linear-gradient(145deg,#467766,#7c9a70);border-color:#18352c;box-shadow:inset 0 2px 4px #10352799,0 1px #a6b27f}
#zx .zxChest .gear .blank{opacity:.45}
#zx .zxChest .focusItem{padding:.52em 1.1em;border-top:2px solid #a36931;min-height:5.4em;box-shadow:inset 0 1px #83a780}
#zx .zxChest .focusItem>.ci,#zx .zxChest .riceInfo .ci{width:4em;height:4em}
#zx .zxChest .description strong,#zx .zxChest .riceInfo strong{font:700 1.16em var(--brush);margin-right:.75em}
#zx .zxChest .description span{color:#ffdaa0;font-size:.88em}
#zx .zxChest .description div{color:#e0e9ce;font-size:.91em;margin-top:.3em}
#zx .zxChest .moves,#zx .zxChest .quick{display:flex;align-items:center;gap:.5em;flex-wrap:wrap}
#zx .zxChest .moves{margin-left:auto;justify-content:flex-end}
#zx .zxChest .moves button.main{background:linear-gradient(#d37b38,#a64320);border-color:#f3be6f;box-shadow:inset 0 1px #fbbe7a,0 2px #6c2d12}
#zx .zxChest .quick{padding:.55em 1.1em .72em;justify-content:flex-end;font-size:.94em}
#zx .zxChest .quick button:first-child{margin-right:auto}
#zx .zxChest .riceInfo{display:flex;align-items:center;gap:.7em;margin:.3em auto .6em}
#zx .zxChest .riceInfo span{display:block;color:#714326}
#zx .zxChest .riceHint{font-size:.85em;margin-top:.6em;text-align:center}
#zx .zxChest .isJar section+section .squares{width:78%;margin:auto}
#zx .zxChest .floating{position:fixed;top:0;left:0;z-index:99;width:var(--u);height:var(--u);pointer-events:none}
#zx .zxChest .solo .mast strong{font-size:1.05em}
#zx .zxChest .solo .clock{display:none}
#zx .zxChest .solo .purse{margin-left:auto}
#zx .zxChest .solo .focusItem{max-width:calc(var(--u)*5.35 + 12px + 2.4em)}
@media(max-height:560px) and (orientation:landscape){
 #zx .zxChest #paper{--u:min(7vw,10.5dvh);--gap:3px}
 #zx .zxChest .mast,#zx .zxChest .focusItem,#zx .zxChest .quick{padding:.32em .74em;gap:.5em}
 #zx .zxChest .focusItem{min-height:3.6em}
 #zx .zxChest .focusItem>.ci{width:2.8em;height:2.8em}
 #zx .zxChest .description div{display:none}
 #zx .zxChest .bins{padding:.25em .75em .46em}
 #zx .zxChest .tooltitle{margin:.29em 0}
 #zx .zxChest .chead .ci{width:2.1em;height:2.1em}
 #zx .zxChest button{padding:.35em .58em}
 #zx .zxChest .squares{padding:4px}
 #zx .zxChest .isJar section+section .squares{width:69%}
 #zx .zxChest .riceInfo .ci{width:2.6em;height:2.6em}
 #zx .zxChest .riceInfo{margin:.1em 0 .28em}
 #zx .zxChest .riceHint{font-size:.82em}
 #zx .zxChest .clock{font-size:.81em}
}
@media(max-height:364px) and (orientation:landscape){
 #zx #veil.zxChest{padding:3px}
 #zx .zxChest #paper{--u:min(6.7vw,10dvh);--gap:2px;max-height:calc(100dvh - 6px);padding:2px}
 #zx .zxChest .mast,#zx .zxChest .quick,#zx .zxChest .focusItem{padding:.23em .6em;gap:.36em}
 #zx .zxChest .mast .clock{display:none}
 #zx .zxChest .mast .purse{margin-left:auto}
 #zx .zxChest .bins{padding:.15em .6em .29em}
 #zx .zxChest .focusItem{min-height:3em}
 #zx .zxChest .focusItem>.ci{display:none}
 #zx .zxChest .chead strong{font-size:1.04em}
 #zx .zxChest .chead{gap:.22em;padding:0}
 #zx .zxChest .riceInfo .ci{display:none}
 #zx .zxChest .riceInfo span{font-size:.87em}
 #zx .zxChest .pager{gap:.15em}
}
@media(max-width:680px) and (orientation:portrait){
 #zx .zxChest #paper{--u:min(12.4vw,6.45dvh);--gap:3px}
 #zx .zxChest .clock{display:none}
 #zx .zxChest .mast{padding:.35em .6em;gap:.3em}
 #zx .zxChest .mast strong{display:none}
 #zx .zxChest .purse{margin-left:auto}
 #zx .zxChest .bins{display:block;padding:.28em .8em .65em}
 #zx .zxChest [data-bin=bag],#zx .zxChest .bins section+section{width:calc(6*var(--u) + 5*var(--gap) + 12px)}
 #zx .zxChest .bins section+section:before{display:none}
 #zx .zxChest .chead{margin-top:.25em}
 #zx .zxChest .focusItem{padding:.42em .72em;flex-wrap:wrap;gap:.4em;max-width:calc(6*var(--u) + 5*var(--gap) + 12px + 1.6em)}
 #zx .zxChest .focusItem>.ci{width:2.85em;height:2.85em}
 #zx .zxChest .moves{width:100%;justify-content:center}
 #zx .zxChest .description div{display:none}
 #zx .zxChest .quick{padding:.42em .65em .64em;max-width:calc(6*var(--u) + 5*var(--gap) + 12px + 1.6em)}
 #zx .zxChest .quick button{padding:.44em}
 #zx .zxChest .tooltitle{margin:.2em 0}
 #zx .zxChest .solo .focusItem{max-width:none}
}
`
