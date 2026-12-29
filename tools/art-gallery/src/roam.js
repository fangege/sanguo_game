import {network} from './itineraries.js'
import {actions,actionKey} from './scholar-motion.js'
import {junction} from './byways.js'
import {followCamera} from './roadview.js'
import {atlas} from './atlas.js'
import {inRoom} from './lodgings.js'
import {inventory} from './fair.js'
import {byBank} from './county.js'
import {vicinity} from './villages.js'
import {districts} from './districts.js'
import {rimDistance} from './marches.js'
import {compass} from './compass.js'
import * as T from 'three'
import {geography,gates,limit,dist,loc} from './walk.js'
import {calendar} from './day.js'
import {hamlet} from './hamlet.js'
import {sites,east,west,bell,grain,goods,gateState} from './life.js'
import {sheet} from './roam-style.js'
export const exploreStage=26
export function roam(el,district,ctl,camera,redraw,shadow,light,hemi,uniforms,renderer,exit,enterTemple){
 const geo=geography(district),day=calendar(geo),model=hamlet(district,geo,day.people)
 const motion=actions()
 const onFoot=()=>day.s.follow<0&&!day.s.ride&&!geo.afloat(...day.s.player)
 const ui=document.createElement('div')
 ui.className='cs-life'
 window.__ice?.link({light,hemi,uniforms,three:{texture:T.CanvasTexture,point:T.PointLight,plane:T.PlaneGeometry,circle:T.CircleGeometry},hero:model.hero,roads:network(geo),sites,enter:enterTemple,sim:day,f:geo,act:motion,camera,group:district.group,render:renderer,world:district,ui,draw:redraw,clear:()=>{keys.clear();stick=[0,0]},map:()=>openMap(),paint:()=>paint()})
 const btn=(k,v)=>'<button data-cmd="'+k+'">'+v+'</button>'
 const options=rows=>rows.map((n,i)=>'<option value="'+i+'">'+n+'</option>').join('')
 const yards=districts(district.group,day.courts,uniforms,renderer)
 const cameraRange=followCamera(district.ramparts,geo,yards)
 const doors=gates.map(g=>({...loc(g.p),u:g.u,v:g.v,top:geo.base(...g.p)+.13}))
 const pages=['行程','居民','时辰']
 const hours=[[350,'拂晓'],[362,'开城'],[394,'过江'],[530,'肉市'],[581,'卸粮'],[699,'午间'],[810,'货运'],[950,'下学'],[1138,'关城'],[1320,'入夜']]
 ui.innerHTML='<style>'+sheet+'</style><div class="bar"><div class="stamp"><span class="seal">长沙府</span><time></time></div>'+btn('map','地图')+pages.map((n,i)=>btn('tab'+i,n)).join('')+btn('exit','退出')+'</div>'+
 '<div class="hint">WASD 走　Shift 跑　空格跳　K 持刀　J 砍　E 交谈　M 地图　P 暂停</div>'+
 '<div class="task"><strong></strong><span></span></div><div class="pad"><i></i></div><div class="actions">'+btn('run','跑步')+btn('jump','跳跃')+btn('blade','持刀')+btn('cut','挥砍')+btn('act','交谈')+'</div><div class="toast" hidden></div>'+
 '<div class="book" hidden><div><h3>长沙行程</h3><small class="purse"></small><section>'+btn('farmplot','试田')+btn('fair','东郊集')+btn('gateStore','收货行')+btn('barge','浏阳河')+'</section><section>'+btn('hut','农舍')+btn('store','杂货铺')+btn('inn','客栈')+'</section><section class="country-links">'+['东屯渡','鸭子铺','柏树下','鹅湖'].map((n,i)=>btn('rural'+i,n)).join('')+'</section><select aria-label="前往地点">'+options(sites.map(([n])=>n==='黎圫水乡'?'黎圫水乡 · 鹅湖':n==='巡抚署'?'巡抚署（衙门）':n==='马王堆'?'马王堆汉墓':n))+'</select><section>'+btn('go','前往')+btn('up','古道至寺')+btn('crest','登岳麓山顶')+btn('down','下山')+'</section><small>试田按 E 劳作、收获，去东郊集交售，再进货送到收货行。屋前向前走入门。浏阳河西埠 06:00 至 17:30，东埠晚一刻。</small><section>'+btn('pier','文津候船')+btn('market','太平街')+btn('port','看卸粮')+'</section><h3>旅人手记</h3><section>'+btn('save','保存进度')+btn('load','读取进度')+btn('reset','重新开始')+'</section><small>进度保存在当前浏览器。拖动调整视角，滚轮缩放。按 E 互动，空格暂停时钟。</small></div>'+
 '<div><h3>长沙户簿 · '+day.people.length+' 人</h3><select aria-label="查看居民">'+options(day.people.map(o=>o.name+' · '+o.job+(o.village?' · '+o.village:'')+(o.post?' · '+o.post:'')))+'</select><section>'+btn('wagon','跟货车')+btn('follow','跟随此人')+btn('return','回到旅人')+'</section><article></article><section>'+btn('student','书生')+btn('meat','肉贩')+btn('farm','农夫')+btn('guard','守门')+btn('cargo','脚夫')+btn('temple','香客')+'</section><small>13:00 至 16:19 可跟随东屯渡货车。居民回家后，镜头停在门口。</small></div>'+
 '<div><h3>一日光景</h3><input aria-label="调整时辰" type="range" min="0" max="1439" step="1"><section>'+btn('pause','暂停')+btn('speed','流速')+btn('dawn','睡到明早')+'</section><section>'+hours.map(([a,b])=>btn('h'+a,bell(a)+' '+b)).join('')+'</section><article></article><section>'+btn('stop','今日停航')+'</section><small>拖动时刻后时钟暂停。停航仅在首班前切换。过江时可选择直接靠岸。按住方向键仍可在暂停时探索。</small></div></div>'
 el.append(ui)
 const chart=compass(ui,geo,district)
 const $=q=>ui.querySelector(q),cmd=k=>$('[data-cmd="'+k+'"]'),book=$('.book'),pad=$('.pad'),hint=$('.hint')
 const [place,person]=ui.querySelectorAll('select'),[identity,summary]=ui.querySelectorAll('article')
 let show=false,last,down,stick=[0,0],keys=new Set(),run=false,timeout,hideHint,tab=-1,previous
 const abort=new AbortController(),on=(n,k,fn,opt={})=>n.addEventListener(k,fn,{...opt,signal:abort.signal})
 const toast=msg=>{if(!msg)return;$('.toast').textContent=msg;$('.toast').hidden=false;clearTimeout(timeout);timeout=setTimeout(()=>$('.toast').hidden=true,3200)}
 const map=atlas(ui,geo,district,day,on,()=>{paint();redraw()})
 function openMap(){
  toggle(-1);keys.clear();stick=[0,0];down=null
  $('i').style.transform='';hint.hidden=true
  map.open();redraw()
 }
 on(map.compass,'click',openMap)
 on(map.compass,'keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();e.stopPropagation();openMap()}})
 on($('.direction'),'click',openMap)
 function toggle(i){
  tab=i;book.hidden=i<0
  Array.from(book.children).forEach((p,j)=>{p.hidden=i!==j;cmd('tab'+j).classList.toggle('chosen',i===j)})
 }
 function focus(){
  return day.s.follow<0?day.s.player:day.poses[day.s.follow].p
 }
 function precinct(p){
  if(dist(p,sites[14][1])<3.2)return 23
  const site=day.courts.at(p)?.place.title.site
  if(site===9||dist(p,sites[9][1])<2)return 8
  if(site===10||dist(p,sites[10][1])<2)return 9
  if(site===4||dist(p,sites[4][1])<2)return 10
  return 0
 }
 function labels(){
  const s=day.s,t=s.t,pose=day.poses[s.follow],p=focus(),o=day.people[s.follow]
  const nearest=sites.slice().sort((a,b)=>dist(p,a[1])-dist(p,b[1]))[0]
  $('time').textContent='第 '+s.day+' 日　'+bell(t)+(s.paused?' Ⅱ':'')
  $('strong').textContent=o?o.name+' · '+o.job+'　'+pose.activity:s.ride?s.action:s.path?'岳麓山 · '+Math.floor(100*s.travel/s.path.length)+'%':nearest[0]+'附近'
  const f=grain(t),supply=goods(t),g=gates.find(g=>dist(g.p,p)<3)
  $('.task span').textContent=g?g.name+' · '+gateState(g,t,s.player,s.hold):dist(p,sites[5][1])<7?'船上 '+f.boat+' · 搬运 '+f.carry+' · 岸边 '+f.quay+' · 入库 '+f.store:dist(p,[565,584])<6?'肉案 '+supply.market+' 份 · 饭庄 '+supply.kitchen+' 份':o?'住处 '+o.house+'　床位 '+o.number:'拖动转向 · E 互动'
  cmd('act').textContent=o?'回到旅人':s.ride?'直接靠岸':Math.min(dist(p,east),dist(p,west))<1.8?'搭船':day.nearest()?'交谈':'问路'
  cmd('blade').textContent=motion.a.armed?'收刀':'持刀'
  cmd('blade').classList.toggle('chosen',motion.a.armed)
  const foot=onFoot()
  for(const k of ['jump','blade','cut'])cmd(k).hidden=!foot
  cmd('run').textContent=run?'慢走':'跑步'
  const q=!o&&!s.ride&&day.courts.at(p)
  $('.seal').textContent=q?.inside?q.place.title.name:'长沙府'
  ui.classList.toggle('indoors',!!q?.inside)
  const stop=vicinity(p)
  ui.classList.toggle("country",!!stop&&!o)
  if(stop&&!o&&!s.ride){
   $('strong').textContent=stop.name+' · '+stop.kind
   $('.task span').textContent='长沙府 · '+stop.county
   if(!day.nearest())cmd('act').textContent='问路'
  }
  const porch=inRoom(p,1.25)
  if(porch&&!o&&!s.ride){
   $('strong').textContent=porch.town+' · '+porch.name
   $('.task span').textContent='穿过正门即可进入'
  }
  const job=!o&&!s.ride&&day.service()
  if(job){
   $('strong').textContent=job.title
   $('.task span').textContent=job.hint
   cmd('act').textContent=job.label
  }
  if(!o&&!s.ride&&byBank(p)>=0){
   $('strong').textContent='浏阳河 · '+(byBank(p)?'东埠':'东屯渡西埠')
   $('.task span').textContent=s.stop?'今日停航':'每半小时一班 · E 乘船到对岸'
   cmd('act').textContent='搭船'
  }
  if(q){
   const {title,plan}=q.place,note=plan.nearby(q)
   $('strong').textContent=note?.title||(q.inside?title.name+' · '+title.zone:title.name+' · 向前走入')
   $('.task span').textContent=note?'按 E 或点查看':title.intro
   cmd('act').textContent=note?'查看'+note.title.split(' · ')[0]:'导览'
  }else if(!o&&rimDistance(...p)<3){
   $('strong').textContent='长沙府界'
   $('.task span').textContent='山水阻路，请沿原路返回'
  }else if(!o&&!s.ride&&geo.afloat(...p)){
   $('strong').textContent='竹筏渡水'
   $('.task span').textContent='移动划行 · 近岸自动收筏'
  }else if(!o&&!s.ride&&dist(p,nearest[1])>32)$('strong').textContent='长沙府 · 郊野'
  const fork=!o&&!s.ride&&!s.path&&junction(p)
  if(fork){
   $('strong').textContent='小径通往'+fork.name
   $('.task span').textContent='两端接回大路 · E 标记'
   cmd('act').textContent='标记小径'
  }
  const place=!o&&!s.ride&&!s.path&&precinct(p)
  if(place===23){
   $('strong').textContent='马王堆一号汉墓'
   $('.task span').textContent='按 E 进入盗洞 · 循长明灯探索'
   cmd('act').textContent='进入盗洞'
  }else if(place){
   $('strong').textContent=place===8?'岳麓书院 · 大门':place===9?'古麓山寺 · 山门':'古开福寺 · 山门'
   $('.task span').textContent=place===8?'按 E 入院 · 讲堂、御书楼与文庙':place===9?'按 E 入寺 · 大雄宝殿、六朝松与观音阁':'按 E 进入独立寺院 · 三进佛殿与碧浪湖'
   cmd('act').textContent=place===8?'入院':'入寺'
  }
  if(tab===0)$('.purse').textContent=inventory(s)
  if(tab===1){
   const a=day.people[+person.value],v=day.poses[a.i],next=a.events.filter(e=>e.begin>t).sort((a,b)=>a.begin-b.begin)[0]
   identity.textContent=a.id+'　'+a.name+' · '+a.job+'　'+v.activity+(a.village?'　'+a.village:'')+'　住处 '+a.house+' / '+a.number+' 号床　'+(next&&!s.stop?'下一项 '+bell(next.begin)+' '+(next.activity||'乘渡'):'')+(a.rider===7&&s.book.length?'　满员时顺延半小时':'')
  }
  if(tab===2){
   $('input').value=Math.floor(t);cmd('pause').textContent=s.paused?'继续':'暂停';cmd('speed').textContent=s.rate+' 分 / 秒'
   cmd('stop').textContent=s.stop?'恢复通航':'今日停航'
   summary.textContent='在家 '+day.poses.filter(o=>o.inside).length+' / '+day.people.length+'　九门 '+gates.filter(g=>gateState(g,t,s.player,s.hold)==='开').length+' 开　船上 '+day.poses.filter(o=>o.slot!=null).length+' 人　粮栈 '+f.store+' / 24 袋'
  }
 }
 function paint(dt=0){
  if(!show)return
  const s=day.s,t=s.t
  const night=1-T.MathUtils.smoothstep(t,297,395)*(1-T.MathUtils.smoothstep(t,1050,1180))
  yards.update(focus())
  const storm=uniforms.storm.value
  light.color.setHex(night>.17?0xffbe7d:0xffe6c1).lerp(new T.Color(0x779bd7),night**3)
  light.intensity=(1-night*.89)*(2.59-storm*1.76)
  hemi.intensity=(1.34+.29*storm)*(1-night*.68)
  hemi.color.setHex(0xc3e6ff).lerp(new T.Color(0x8097cb),night)
  uniforms.night.value=night
  if(!onFoot())motion.reset()
  const p=focus(),target=model.render(t,s,day.poses,p,night,motion.a)
  const q=day.courts.at(p)
  const weight=q?T.MathUtils.smoothstep(15-q.z,0,3):0
  target.y+=.034+.011*weight
  const rider=day.poses[s.follow]?.boat!=null||s.ride!=null
  const d=(rider?Math.max(.485,s.zoom):s.zoom)*(camera.aspect<1?1.18:1),v=new T.Vector3(Math.sin(s.bearing)*Math.cos(s.pitch),Math.sin(s.pitch),Math.cos(s.bearing)*Math.cos(s.pitch))
  const underEaves=Math.abs(p[0]-450.65)<1.22&&Math.abs(p[1]-616.93)<1.2
  // Frame the second roof above the player on the forecourt.
  const sight=limit((p[1]-617.93)/.26,0,1)*limit((619.39-p[1])/.66,0,1)*limit((2.7-Math.abs(p[0]-450.65))/1.66,0,1)
  const lift=.085*sight*limit(v.z*1.35,0,1)*limit((d-.14)/.21,0,1)
  const gardenView=T.MathUtils.smoothstep(lift,0,.085)
  const normalFov=limit(52/Math.pow(camera.aspect/1.53,.39),47,73)
  // Ease the aim above the visitor only while facing a landmark from the steps.
  let fov=T.MathUtils.lerp(normalFov,camera.aspect<1?86:79,gardenView)
  const gate=precinct(p)
  if(gate&&gate!==23){
   const site=gate===8?9:gate===9?10:4
   const facing=limit(((site===4?v.z:v.x)-.55)/.4,0,1)
   const approach=1-T.MathUtils.smoothstep(dist(p,sites[site][1]),.32,1.68)
   const framing=approach*facing*T.MathUtils.smoothstep(d,.16,site===9?.337:.46)
   target.y+=(site===9?.074:.11)*framing
   if(site===9)fov+=12*framing
  }
  if(camera.fov!==fov){camera.fov=fov;camera.updateProjectionMatrix()}
  target.y+=lift
  const room=underEaves||inRoom(p,.68)
  let length=d
  if(room){
   v.y=limit(v.y,.03,.39);v.normalize()
   length=Math.min(.134,d,.066/Math.max(.001,v.y))
  }
  if(rider)target.x+=.028
  const closed=doors.filter((_,i)=>gateState(gates[i],t,s.player,s.hold)==='闭')
  const range=cameraRange(target,v,length,{indoor:!!(room||q),closed,dt})
  model.hero.visible=s.follow<0&&range>.039
  camera.position.copy(target).addScaledVector(v,range);ctl.target.copy(target);camera.lookAt(target)
  model.uncover(target,camera.position);window.__ice?.pose?.(dt)
  chart(p,s.bearing,day.poses,map.hud(p,s.bearing))
  if(!last||last.distanceTo(target)>.55){
   shadow(target,1.56);last=target.clone()
  }
  labels()
 }
 function command(k){
  const s=day.s
  if(map.visible)return
  if(k==='map'){openMap();return}
  if(k==='exit'){exit();return}
  if(k.startsWith('tab'))toggle(tab===+k[3]?-1:+k[3])
  else if(['jump','cut','blade'].includes(k)){
   if(onFoot()){toggle(-1);motion.start(k)}
  }
  else if(k==='run')run=!run
  else if(k==='pause')s.paused=!s.paused
  else if(k==='speed'){const rates=[.5,2,8,30,90];s.rate=rates[(rates.indexOf(s.rate)+1)%rates.length]}
  else if(k==='stop'){
   if(s.t>=350||s.ride)toast('请先将时刻调至首航前，例如 05:00')
   else{s.stop=!s.stop;day.update()}
  }else if(k==='dawn'){if(!s.ride){day.advance(1440-s.t+350);s.paused=false}else toast('请先靠岸')}
  else if(/^h\d/.test(k))toast(day.seek(+k.slice(1)))
  else{
   toggle(-1)
   motion.reset()
   if(k==='act'){
    const place=s.follow<0&&!s.ride&&!s.path&&precinct(s.player)
    if(place){enterTemple(place);return}
    const q=s.follow<0&&!s.ride&&day.courts.at(s.player)
    const fork=s.follow<0&&!s.ride&&!s.path&&junction(s.player)
    if(fork){
     s.marker={id:sites.findIndex(([n])=>n===fork.name),p:fork.p.slice()}
     toast('已标记'+fork.name+'，可沿朱线前往')
    }else if(q)toast(q.place.plan.nearby(q)?.info||q.place.title.intro+'。步行进出，沿路返回。')
    else toast(day.act())
   }
   if(k==='save'||k==='load')try{
    if(k==='save'){localStorage.setItem('changsha-life-1',day.save());toast('已保存第 '+s.day+' 日 '+bell(s.t))}
    else{day.load(localStorage.getItem('changsha-life-1'));toast('已读取进度')}
   }catch{toast('暂无可用存档，或浏览器禁用了本地存储')}
   if(k==='reset')day.restore()
   if(k==='up'||k==='down'||k==='crest'){toast(day.trail(k==='down',k==='crest'));s.paused=false}
   if(k==='return')s.follow=-1
   const dest={hut:41,store:42,inn:43,farmplot:38,fair:39,gateStore:40,barge:36,rural0:25,rural1:26,rural2:27,rural3:12,go:+place.value,pier:6,market:0,port:5}[k]
   if(dest!=null){place.value=dest;toast(day.place(dest))}
   const who={wagon:day.people.find(o=>o.load).i,follow:+person.value,student:0,meat:8,farm:28,guard:50,cargo:22,temple:5}[k]
   if(who!=null){s.follow=who;s.path=null;const job=day.people[who]
    s.bearing=job.kind==='乡野'?-1.35:job.gate!=null?Math.atan2(-gates[job.gate].v,gates[job.gate].u):.47
    s.pitch=job.kind==='乡野'?.63:.5;s.zoom=job.kind==='乡野'?.49:.291;person.value=who;day.update()}
  }
  paint();redraw()
 }
 on(ui,'click',e=>{const k=e.target.dataset.cmd;if(k)command(k)})
 on(person,'change',labels)
 on($('input'),'input',e=>{const msg=day.seek(+e.target.value);if(day.s.ride)toast(msg);paint();redraw()})
 const canvas=renderer.domElement
 on(canvas,'pointerdown',e=>{if(show){down=e;canvas.setPointerCapture(e.pointerId);toggle(-1)}})
 on(canvas,'pointermove',e=>{
  if(map.visible||!show||!down||down.pointerId!==e.pointerId)return
  const s=day.s;s.bearing-=(e.clientX-down.clientX)*.008;s.pitch=limit(s.pitch+(e.clientY-down.clientY)*.007,.04,1.4)
  down=e;paint();redraw()
 })
 on(canvas,'lostpointercapture',()=>down=null)
 on(canvas,'wheel',e=>{if(show){e.preventDefault();const v=day.s;v.zoom=limit(v.zoom*Math.exp(e.deltaY*.0011),.125,1.15);paint();redraw()}},{passive:false})
 function steer(e){
  const b=pad.getBoundingClientRect(),x=e.clientX-b.left-b.width/2,z=e.clientY-b.top-b.height/2,l=Math.max(26,Math.hypot(x,z))
  stick=[x/l,z/l];$('i').style.transform='translate('+stick[0]*26+'px,'+stick[1]*26+'px)';redraw()
 }
 on(pad,'pointerdown',e=>{pad.setPointerCapture(e.pointerId);steer(e)})
 on(pad,'pointermove',e=>{if(pad.hasPointerCapture(e.pointerId))steer(e)})
 on(pad,'lostpointercapture',()=>{stick=[0,0];$('i').style.transform=''})
 on(window,'keydown',e=>{
  if(!show||e.ctrlKey||e.altKey||e.metaKey||e.isComposing)return
  const k=e.key.toLowerCase()
  if(map.visible){
   if(k==='escape'||k==='m'&&!e.target.matches('input')){
    e.preventDefault();if(!e.repeat)map.close()
   }else if(k==='tab'){
    const items=[...$('.atlas').querySelectorAll('button:not(:disabled),input')].filter(n=>n.getClientRects().length)
    const at=items.indexOf(document.activeElement)
    e.preventDefault();items[(at+(e.shiftKey?-1:1)+items.length)%items.length].focus()
   }
   return
  }
  if(k==='m'){e.preventDefault();if(!e.repeat)openMap();return}
  if(!book.hidden&&e.target.matches('input,select')&&k!=='escape')return
  if(!['w','a','s','d','arrowup','arrowdown','arrowright','arrowleft','shift','e',' ','escape','j','k','p'].includes(k))return
  e.preventDefault();if(e.repeat)return
  if(actionKey(k))command(actionKey(k));else if(k==='e')command('act');else if(k==='p')command('pause');else if(k==='escape'){toggle(-1)}else keys.add(k)
  redraw()
 })
 on(window,'keyup',e=>keys.delete(e.key.toLowerCase()))
 on(window,'blur',()=>{keys.clear();stick=[0,0]})
 function advance(dt){
  if(!show||map.visible||window.__ice?.hold())return
  const s=day.s,held=(a,b)=>Number(keys.has(a)||keys.has(b))
  const x=stick[0]+held('d','arrowright')-held('a','arrowleft'),z=stick[1]+held('s','arrowdown')-held('w','arrowup')
  const sprint=run||keys.has('shift')
  day.walk(dt,x,z,sprint)
  motion.advance(dt,s.moving&&onFoot(),sprint&&!s.path)
  if(window.__ice)window.__ice.tick(dt)
  else if(!s.paused)day.advance(dt*s.rate,true)
  paint(dt)
 }
 function active(enable){
  motion.reset();yards.walk(enable)
  show=enable;if(!show&&map.visible)map.close();ui.hidden=!show;model.show(show);ctl.enabled=!show
  keys.clear();stick=[0,0];toggle(-1)
  if(!show){yards.remove();ui.classList.remove('indoors');uniforms.night.value=0;camera.fov=limit(40/Math.pow(camera.aspect/1.53,.59),34,74);camera.near=.033;camera.updateProjectionMatrix();return}
  camera.near=.002;camera.updateProjectionMatrix();last=null
  hint.hidden=false;clearTimeout(hideHint);hideHint=setTimeout(()=>hint.hidden=true,6700)
  paint();redraw()
 }
 return {active,advance,paint,held:()=>show&&(window.__ice?.hold()||map.visible||day.s.paused&&!motion.busy&&!keys.size&&!stick[0]&&!stick[1]&&!day.s.path),
  snapshot:()=>day.save(),restore:txt=>{motion.reset();if(txt)day.load(txt);paint()},destroy(){map.destroy();model.dispose();model.signs.dispose();model.chunks.dispose();yards.remove();clearTimeout(hideHint);clearTimeout(timeout);abort.abort();ui.remove()}}
}
