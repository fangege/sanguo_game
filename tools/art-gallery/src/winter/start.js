import {grove} from './grove.js'
import {seasons} from './seasons.js'
import {journey} from './journey.js'
import {gesture} from './gesture.js'
import {Winter} from './winter-core.js'
import {makeYard} from './yard.js'
const skin="body{overflow:hidden;background:#1f3633}#land{position:fixed;inset:0;touch-action:none}#land canvas{display:block}\n#land .cs-life>:is(.bar,.task,.direction,.hint,.book,.compass,.toast),#land .actions [data-cmd=act]{display:none!important}\n#land .cs-life .actions{right:22px;bottom:22px}\n#land .cs-life .actions button{background:#1b342bc9;border:1px solid #fff3;border-radius:20px;min-height:32px;color:#fff4d8}\n#land .cs-life .actions button:last-of-type{display:none}\n#zx{font:15px/1.6 \"Noto Sans CJK SC\",system-ui,sans-serif;position:fixed;inset:0;pointer-events:none;color:#fcf4da;z-index:12;--ink:#193f37;--gold:#ffda8c;--brush:\"Noto Serif CJK SC\",\"Songti SC\",serif}\n#zx [hidden]{display:none!important}#zx *{box-sizing:border-box}\n#zx button{pointer-events:auto;font:inherit;line-height:1.45;cursor:pointer;border:none;background:#20463e;color:#fff4d9;border-radius:5px;padding:8px 14px;min-height:36px}\n#zx button:hover,#zx button:focus-visible{background:#995338;color:white}\n#zx button.gold{background:#b24c2d;color:white}#zx .gold:hover{background:#8c4027}\n#zx .hud,#zx .menu,#zx #action,#zx #quest,#zx #note{position:absolute;background:linear-gradient(110deg,#142c2afa,#183c34e8);border:1px solid #edd7a46b;box-shadow:0 6px 24px #17231d26;border-radius:9px}\n#zx .hud{left:22px;top:21px;padding:11px 16px;min-width:212px;font-size:14px;pointer-events:auto}#zx .hud b{font:700 19px var(--brush);color:#ffe8b1}\n#zx .hud div,#zx .line{display:flex;align-items:center;justify-content:space-between;gap:12px}\n#zx .hud div+div{margin-top:5px}\n#zx .track{height:6px;border-radius:6px;background:#ffffff30;overflow:hidden;width:96px}#zx .track i{display:block;height:100%;background:#a4d49b}\n#zx .menu{right:22px;top:21px;display:flex;overflow:hidden;padding:4px}#zx .menu button{background:transparent;padding:6px 13px}#zx .menu button:hover{background:#fff2}\n#zx #action{left:50%;bottom:8%;transform:translateX(-50%);padding:10px 24px;color:#fff3cb;font-weight:600;white-space:nowrap;letter-spacing:1px;border-radius:30px}\n#zx #action:hover{background:#8c4027}\n#zx #quest{bottom:22px;left:22px;text-align:left;font-size:14px;padding:10px 16px;max-width:31vw}\n#zx #quest b{display:block;color:var(--gold);font:700 18px var(--brush);margin-bottom:3px}\n#zx #note{left:50%;top:19%;transform:translateX(-50%);padding:9px 18px;text-align:center;z-index:70;max-width:min(490px,90vw);border-color:#e3c484}\n#zx #veil{pointer-events:auto;position:absolute;inset:0;display:flex;align-items:center;justify-content:flex-end;padding:3vw;background:linear-gradient(90deg,transparent 25%,#122b2845)}\n#zx #paper{width:min(450px,96vw);max-height:92vh;overflow:auto;background:linear-gradient(117deg,#fff9e9,#efe6ce);color:#273f35;border:1px solid #ead2aa;box-shadow:0 12px 64px #16252250;border-radius:12px;padding:19px 24px 23px;scrollbar-width:thin}\n#zx #paper .line{border-bottom:1px solid #b5a88680;margin:0 0 12px;padding-bottom:10px}\n#zx #paper .line span{font-size:12px;letter-spacing:2px;color:#9e4b2d}#zx .line h2{margin:0;font:700 25px/1.45 var(--brush)}\n#zx #paper .close{background:none;color:#705d45;font-size:24px;padding:0 8px}#zx p{margin:9px 0 13px}\n#zx .row{display:flex;flex-wrap:wrap;gap:6px;margin:9px 0}\n#zx #paper .soft{background:#e2dac2;color:#23483f}#zx #paper .soft:hover{background:#d6caab}\n#zx .entry{display:flex;align-items:center;justify-content:space-between;gap:5px;padding:8px 0;border-bottom:1px solid #b6a57b55}\n#zx .entry span:first-child{flex:1}\n#zx small{font-size:.84em;color:#716449;display:block}\n#zx .entry button{padding:5px 10px;font-size:14px}\n#zx .entry .soft{padding:4px 8px}\n#zx blockquote{margin:12px 0;padding:13px 15px;background:#e8dfc7;border-left:3px solid #a9502d;font:600 16px/1.7 var(--brush)}\n#zx h3{margin:18px 0 6px;font:700 17px var(--brush);color:#924026}\n#zx #veil.begin{justify-content:flex-start;background:linear-gradient(90deg,#0d241fed,transparent 61%);padding-left:6%}\n#zx .begin #paper{background:transparent;box-shadow:none;border:0;color:#fffae9;max-width:380px;text-shadow:0 2px 6px #0e201f88}\n#zx .begin #paper .line{border:0}#zx .begin .line h2{font-size:clamp(34px,4vw,60px);letter-spacing:.13em}#zx .begin #paper .line span,#zx .begin small{color:#f4d396}\n#zx .begin p{font:600 17px/1.96 var(--brush);margin-bottom:25px}#zx .begin button{padding:11px 22px}\n#zx .begin .gold{color:#213b34;background:#f8df9f;font-weight:bold}\n#zx .pin{position:fixed;transform:translate(-50%,-100%);background:#193731d9;padding:3px 9px;border-radius:3px;color:#fff2c6;font-size:12px;letter-spacing:1px;white-space:nowrap;border-bottom:2px solid #e8b458}\n#zx .pin:after{content:\"\";position:absolute;top:100%;left:50%;border:5px solid transparent;border-top-color:#e8b458}\n#zx:has(#veil:not([hidden])) :is(#quest,#action,.menu,.pin){display:none}\nbody:has(#veil:not([hidden])) .cs-life .actions,body:has(#veil:not([hidden])) .pad{visibility:hidden}\n#zx:has(.begin:not([hidden])) .hud{display:none}\n@media(max-height:570px),(max-width:820px){#zx{font-size:13px}#zx .menu{top:8px;right:9px;padding:0}#zx .menu button{font-size:12px;padding:4px 8px}#zx .hud{left:9px;top:8px;padding:5px 10px;min-width:160px;font-size:12px}#zx .hud b{font-size:15px}#zx .hud div+div{margin-top:1px}#zx #paper{padding:12px 15px;max-height:96vh;width:min(410px,95vw)}#zx #quest{bottom:auto;left:9px;top:87px;background:#14372bb0;padding:6px 9px;font-size:12px}#zx #quest b{font-size:13px}#zx #action{bottom:9px;padding:8px 13px}#zx #veil{padding:2vw}#zx .begin p{margin:6px 0;font-size:15px}#zx button{min-height:32px}#land .cs-life .actions{right:8px;bottom:54px;max-width:170px}#zx .pin{font-size:11px}#zx #note{top:23%}}\n@media(max-width:540px){#zx .menu{max-width:44vw;flex-wrap:wrap;justify-content:flex-end}#zx .menu button{font-size:12px}#zx #quest{max-width:46vw}#zx #action{bottom:32%}}\n#zx .hud,#zx .begin p{color:#fff7e2;font-family:\"Noto Sans CJK SC\",system-ui,sans-serif}\n#zx .begin p{font-family:var(--brush)}\n#land .cs-life .local-map{left:auto;top:88px;right:22px;pointer-events:none}\n#land .cs-life .direction{display:none!important}\n#zx .begin button{border:1px solid #f3db9744}\n#zx .begin .row button:first-child{margin-left:0}\n#zx #note{top:auto;bottom:19%;box-shadow:0 2px 6px #0004}\n#zx:has(#veil:not([hidden])) #note{bottom:9%;left:30%}\nbody:has(#veil:not([hidden])) .local-map{visibility:hidden}\n#land canvas:not(.local-map){touch-action:none}\n#land>canvas{filter:saturate(.79) contrast(1.03)}\n@media(max-width:820px),(max-height:570px){#land .cs-life .local-map{top:58px;right:12px;width:78px;height:78px}#zx:has(#veil:not([hidden])) #note{left:50%;bottom:4%;width:max-content;max-width:90vw}}\n#land .atlas .jump{display:none!important}\n#zx #status{font-family:inherit}\n#land .cs-life canvas.local-map{top:86px!important;right:22px!important;left:auto!important}\n#zx .begin p{color:#fff7e2!important}\n#land .cs-life .pad{touch-action:none}\n#zx .menu{flex-wrap:wrap}\n\n#land[data-sky=dawn] canvas{filter:sepia(.13) saturate(.91)}\n#land[data-sky=dusk] canvas{filter:sepia(.21) saturate(1.22)}\n#land[data-sky=snow] canvas{filter:brightness(1.12) saturate(.62)}\n#land[data-sky=rain] canvas{filter:saturate(.86)}\n#zx #belt{position:absolute;bottom:12px;display:flex;gap:3px;left:50%;transform:translateX(-50%);white-space:nowrap}\n#zx #belt button{font-size:12px;padding:4px 9px;min-height:30px;background:#152e2be6;border:1px solid #f6daa34a}\n#zx #belt button.gold{color:#ffde91;border-color:#ffd695}\n#zx #action{bottom:53px}\n#zx #cinema{pointer-events:auto;position:absolute;inset:0;display:grid;align-items:end;justify-items:center;padding-bottom:7vh;background:linear-gradient(0deg,#0c1516ae,transparent 22%,transparent 85%,#0c151680);z-index:80}\n#zx #cinema.sleep{animation:zxlight 1.74s both}\n@keyframes zxlight{50%,69%{background-color:#071416}}\n#land .visiting{position:absolute;right:2%;top:18%;max-width:min(300px,41vw);background:#17322eec;border:1px solid #eccf8c88;padding:12px 17px;border-radius:6px;color:#f5e6c3;font:14px/1.95 serif;z-index:20;pointer-events:auto}\n#land .visiting.tomb{background:#2f273ff2;top:26%}\n#land .visiting.peak{background:#304524ed}\n#land .visiting.temple{background:#582f23eb}\n#land .visiting button{background:#f9da9f;color:#29241f;padding:6px 10px;border:0;border-radius:4px;cursor:pointer}\n#land .visiting strong{color:#ffd586}\n#zx #veil:not([hidden])~#belt{display:none}\n@media(max-height:570px),(max-width:760px){#zx #belt{bottom:5px}#zx #belt button{font-size:11px;padding:3px 5px}#zx #action{bottom:40px}#land .visiting{font-size:12px;line-height:1.5;padding:7px}}\n\n.zxAir{position:absolute;inset:0;pointer-events:none;overflow:hidden;z-index:1}\n.zxAir i{position:absolute;top:-16px;background:#f1c869;width:9px;height:5px;border-radius:90% 0;animation:zxdrift linear infinite;opacity:.65}\n.zxAir.school i{background:#e8ba55}\n.zxAir.peak i{background:#8eae5f}\n.zxAir.temple i,.zxAir.tomb i{animation-name:zxrise;background:#ffeac4;width:4px;height:4px;box-shadow:0 0 8px 3px #ffd89988;border-radius:50%}\n.zxAir.tomb i{background:#89ead0;box-shadow:0 0 10px 4px #70fbd990}\n@keyframes zxdrift{40%{transform:translate(-40px,45vh) rotate(260deg)}100%{transform:translate(54px,110vh) rotate(525deg)}}\n@keyframes zxrise{0%{transform:translate(0,87vh);opacity:0}40%{opacity:.68}100%{transform:translate(50px,32vh);opacity:0}}\n@media(prefers-reduced-motion:reduce){.zxAir{display:none}}\n\n.zhView #land .cs-life{display:none!important}\n#zhx{position:fixed;inset:0;z-index:21;color:#fff9e8;font:15px/1.35 \"Noto Serif CJK SC\",\"Songti SC\",serif;touch-action:none;user-select:none;cursor:grab;background:linear-gradient(180deg,#09201c66,transparent 17%,transparent 74%,#0b1e1b99 94%,#0b1e1bc9)}\n#zhx:active{cursor:grabbing}\n#zhx header,#zhx footer{position:absolute;display:flex;align-items:center;justify-content:space-between;left:4%;right:4%;pointer-events:none}\n#zhx header{top:5%}#zhx footer{bottom:6%}\n#zhx .zhSky,#zhx .zhSky>div,#zhx nav,#zhx .zhTitle,#zhx .zhEnd,#zhx button{display:flex;align-items:center}\n#zhx button{cursor:pointer;pointer-events:auto;gap:10px;border:0;font:inherit;color:inherit;justify-content:center;white-space:nowrap;background:transparent;min-height:38px;padding:0 13px;transition:background .18s,color .18s}\n#zhx button:hover{color:#ffe3a5;background:#15282d55}\n#zhx .zhTitle{gap:14px;text-shadow:0 2px 9px #163631ad}\n#zhx .zhTitle i{display:grid;place-content:center;background:#ab4028;color:#fff0c7;box-shadow:0 1px 9px #522c194a;border:1px solid #ffdab0;outline:2px solid #a53822;writing-mode:vertical-rl;letter-spacing:4px;font-style:normal;font-weight:600;font-size:15px;height:44px;width:21px;border-radius:1px}\n#zhx .zhTitle b{font-size:clamp(26px,2.55vw,42px);letter-spacing:.18em;font-weight:600;line-height:1.21}\n#zhx small{display:block;font-size:12px;letter-spacing:.19em;margin-top:5px}\n#zhx .zhSky,#zhx .zhEnd{gap:14px}\n#zhx .zhSky>div,#zhx nav,#zhx .zhEnd button{pointer-events:auto;background:#142c29d9;border:1px solid #ead8af6b;box-shadow:0 3px 13px #172f3322;border-radius:6px;padding:3px}\n#zhx .zhSky button{border-radius:3px;padding:0 12px;min-height:34px}\n#zhx button[aria-pressed=true]{background:#ffefc9;color:#183c34}\n#zhx nav{padding:5px;background:#102925cc}\n#zhx nav button{padding:0 clamp(11px,1.55vw,30px);letter-spacing:.07em;border-radius:3px;min-height:43px}\n#zhx em{font:italic 14px Georgia,serif;opacity:.8;color:#facd87}\n#zhx button[aria-pressed=true] em{color:#a14929}\n#zhx .zhEnd button{height:50px;width:50px}\n#zhx .zhEnd button:last-child{background:#a03b27;color:#fff8e4;border:1px solid #f6d197b3;letter-spacing:.16em;width:auto;padding:0 22px}\n#zhx .zhEnd button:last-child:hover{background:#be502e}\n#zhx .zhHint{position:absolute;right:4%;bottom:calc(6% + 65px);font-size:12px;letter-spacing:.04em;color:#fff7e1;text-shadow:0 1px 5px #0b1b15;pointer-events:none}\n#zhx.zhClean{background:none}#zhx.zhClean>*{visibility:hidden}\n#zx .menu button,#zx #belt button{border-radius:3px}\n#zx #quest,#zx .menu,#zx .hud,#zx #action,#zx #belt button{background:#142e2be0;box-shadow:0 2px 12px #13241d21;border:1px solid #fae3b966}\n#zx #quest b{color:#ffe0a2}#zx #belt button.gold{background:#893f27;color:#ffebba}\n#zx #paper{background:linear-gradient(126deg,#fff9e9,#f2ebd6);border-radius:7px;box-shadow:0 12px 34px #07190f42}\n#zx h2{letter-spacing:.11em}\n@media(max-width:920px),(max-height:580px){\n #zhx{font-size:13px}#zhx nav button{min-height:35px;padding:0 9px;gap:5px}#zhx .zhEnd button{height:43px;width:40px}\n #zhx .zhSky,#zhx .zhEnd{gap:7px}#zhx .zhSky button{padding:0 9px;min-height:31px}#zhx .zhEnd button:last-child{padding:0 11px}\n #zhx header,#zhx footer{left:2.8%;right:2.8%}#zhx .zhHint{display:none}\n}\n@media(max-width:665px){\n #zhx header,#zhx footer{flex-direction:column;align-items:flex-start;gap:15px}\n #zhx footer{flex-direction:column-reverse;bottom:4%;align-items:flex-end}\n #zhx nav{width:100%;box-sizing:border-box;justify-content:space-between}\n #zhx nav button{padding:0 6px;flex:1}#zhx nav em{display:none}\n}\n\n#zhx header{border:none;box-shadow:none;height:auto;min-height:0;background:transparent;padding:0;margin:0}\n#zhx .zhSky>div{backdrop-filter:blur(8px)}\n#zhx .zhTitle b{color:#fff9eb}\n#land[data-sky=day] canvas{filter:saturate(1.13) contrast(1.065) brightness(1.03)}\n#land[data-sky=dawn] canvas{filter:saturate(1.15) contrast(1.05)}\n"
export async function start(T){


const W=Winter(), $=id=>document.getElementById(id), app=$('app'), key='changsha-zhuxi-P1', sky=location.search.includes('zhuxi')
document.title='竹溪归乡 · 冬日归家 | 长沙府 V1.60.9'
app.innerHTML='<style>'+skin+'</style><div id="land"></div><div id="zx"><div id="pins"></div><div class="hud" id="status"></div><div class="menu" id="tools"></div><button id="quest" data-op=":book"></button><button id="action" data-op=":use"></button><section id="veil"><div id="paper">竹溪归乡　·　正在铺开长沙山水…</div></section><div id="belt"></div><div id="cinema" hidden></div><div id="note" hidden></div></div>'
let s=W.fresh(),z,scene,draw,view='',prev='',atlas=false,saved=true,last=0,clock=0,toastID,lastUI='',challenge=0,confirmOp='',selected='',active=false,auto=0
let me=()=>z.sim.s
const near=k=>W.near(s,k),num=k=>W.count(s.bag,k),st=k=>W.count(s.store,k),at=()=>W.nearest(s),name=k=>W.spots[k][0],date=()=>s.end?'立春':'冬月'+(s.day+14)+'日',money=()=>s.cash+' 文'
function b(label,action,style=''){return '<button class="'+style+'" data-op="'+action+'">'+label+'</button>'}
const soft=(t,a)=>b(t,a,'soft'),hot=(t,a)=>b(t,a,'gold'),row=(...a)=>'<div class="row">'+a.join('')+'</div>',line=(a,...r)=>'<div class="entry"><span>'+a+'</span>'+r.join('')+'</div>',tip=a=>'<small>'+a+'</small>',say=a=>'<blockquote>'+a+'</blockquote>',head=a=>'<h3>'+a+'</h3>'
function note(msg){if(!msg)return;clearTimeout(toastID);$('note').textContent=msg;$('note').hidden=false;toastID=setTimeout(()=>$('note').hidden=true,3300)}
function save(slot=''){if(!active)return;try{localStorage.setItem(key+slot,JSON.stringify(s));saved=true}catch{saved=false;note('浏览器无法保存，请先导出家书存档')}}
function read(slot=''){try{let x=JSON.parse(localStorage.getItem(key+slot));return valid(x)?x:null}catch{return null}}
function valid(x){return x?.rev===159&&Number.isInteger(x.day)&&x.day>0&&x.day<=15&&Array.isArray(x.pos)&&x.pos.length===2&&x.pos.every(Number.isFinite)&&[x.bag,x.store].every(b=>Array.isArray(b)&&b.every(y=>Object.hasOwn(W.items,y.k)&&y.n>0&&Number.isInteger(y.n)))&&Array.isArray(x.log)&&!/[<>]/.test(JSON.stringify(x))}
function land(){
 trip=null;clock=0;let [x,d]=s.pos,h=z.f.floor(x,d)
 if(h==null||z.f.afloat(x,d))outer:for(let j=1;j<=16;j++)for(let r=0;r<24;r++){
  let a=x+j*.18*Math.sin(r*.262),c=d+j*.18*Math.cos(r*.262),y=z.f.floor(a,c)
  if(y!=null&&!z.f.afloat(a,c)){x=a;d=c;h=y;break outer}
 }
 s.pos=[x,d]
 Object.assign(me(),{player:[x,d,h??z.f.base(x,d)],path:null,ride:null,follow:-1,yaw:Math.PI,bearing:0,pitch:.32,zoom:near('home')?.428:.364,moving:false})
 if(s.embark&&s.embark.ride?.land>s.t){me().ride=s.embark.ride;goalKey=s.embark.goal}
 z.act.reset();sync();z.paint()
}
function sync(){let p=me();p.t=s.t%1440;p.day=s.day;p.paused=false;z.sim.update();draw?.(s,.04);env?.tick(s,0);z.draw()}
function progress(){let n=W.qlist.findIndex((a,i)=>!s.goals?.[i]);return n<0?['待春来','守好米缸与柴垛，冬廿八夜读家书']:W.qlist[n]}
function hud(){
 let m=at(),[goal,step]=progress(),prompt=promptFor(m),power=W.energy(s),str=date()+W.time(s.t)+m+prompt+s.cash+goal+power+W.slots(s.bag)+s.ate+W.rice(s)+W.wood(s)
 if(str===lastUI)return;lastUI=str
 $('status').innerHTML='<div><b>'+date()+'</b>'+W.time(s.t)+'</div><div><span style="color:#ffdc94">'+money()+'</span><span>布包 '+W.slots(s.bag)+' / '+s.cap+'</span></div><div><span>精力 '+power+'</span><span class="track"><i style="width:'+power+'%"></i></span></div><div>米 '+W.rice(s)+'　柴 '+W.wood(s)+'<span>'+(s.ate?'已用饭':s.me?.place==='饭盒'?'饭在盒里':s.me?s.ready>s.t?'正在焖饭':'饭在锅里':'未吃饭')+'</span></div>'
 $('belt').innerHTML=['wood','rock','fruit','wild','fish','log'].map((k,i)=>b((i+1)+' '+['斧','镐','果','菜','钓','锯'][i]+' '+num(k),'gather '+k,near(k)?'gold':'')).join('')
 $('quest').innerHTML='<b>'+goal+'</b>'+step
 $('action').textContent='E　'+prompt
}
function refresh(){lastUI='';hud();save()}
function pins(){let p=me().player
 for(let el of $('pins').children){
  let id=el.dataset.id,[x,d]=W.xy(id),dist=W.dist(p,[x,d]);if(dist>16||dist<.95||near('home')&&d<584&&Math.cos(me().bearing)>.34){el.hidden=true;continue}
  let point=T.vec([x,d,(z.f.floor(x,d)??z.f.base(x,d))+.079]).project(z.camera)
  el.hidden=point.z>1||point.z<0||Math.abs(point.x)>.92||Math.abs(point.y)>.82
  if(!el.hidden){el.style.left=((point.x+1)*50)+'%';el.style.top=((1-point.y)*50)+'%'}
 }
}
function startGame(x,resume){
 s=x;s.story??={};s.visits??={home:true};s.locker??=[];active=true;goalKey='';land();mark();refresh()
 if(s.end)return panel('end')
 if(!resume){save('.morning');panel('home')}else if(s.t>=1560)panel('late');else close()
}
function close(){if(s.end)return panel('end');view='';$('veil').hidden=true;z.clear();z.draw()}
function show(title,html,tag,back=true){
 $('veil').hidden=false;$('veil').className=view==='intro'?'begin':''
 $('paper').innerHTML='<div class="line"><div><span>'+(tag||date()+'　／　'+W.time(s.t)+'　·　'+money())+'</span><h2>'+title+'</h2></div>'+(back?b('×',':close','close'):'')+'</div>'+html
 $('paper').scrollTop=0;z.clear()
}
function inv(which){
 let pack=which==='bag',bag=s[which],store=near('home'),html=head((pack?'随身布包':'西厢家仓')+'　'+W.slots(bag)+' / '+(pack?s.cap:s.size)+' 格')
 if(pack&&s.me?.place==='饭盒')html+=line('饭盒 · '+s.me.dish,hot('吃饭','eat'))
 html+=[...new Set(bag.map(x=>x.k))].map(k=>{
  let r=bag.find(x=>x.k===k),op=(pack?'put':'take')+' '+k,n=W.count(bag,k)
  return line(W.items[k][0]+' × '+n+tip('每格 '+W.items[k][1]+(r.exp?' · 最早冬'+(14+r.exp)+'日到期':'')),store?soft(pack?'存 1':'取 1',op):'',store&&!pack&&s.goals?.[3]?soft(s.tag===k?'取消':'备货','tag '+k):'',store&&n>1?b(pack?'全存':'全取',op+' '+n):'')
 }).join('')||tip('空着呢')
 return html
}
function sleepUI(fee){
 return head('歇一晚')+tip((s.ate?'吃饱了':'今天还没有吃饭')+' · '+(fee?'房钱 '+fee+' 文':'在家免费')+' · 睡满七小时恢复最好')+row(b('睡到明早','sleep'),s.t>1380?soft('睡足七小时','sleep long'):'',fee&&s.cash<fee?soft('记账抵房钱','sleep work'):'')
}
function home(){
 if(!s.met)return show('娘，我回来了',say('「回来就好。先坐，娘把饭焖上。」')+'父亲走后，家里只剩一间老院、三亩荒田和一口淤塘。米缸和柴垛还够两日。'+row(hot('进屋见娘','meet'),b('进屋见娘 · 添冬菜','meet veg'))+tip('白饭只用米柴。添冬菜每锅另用两份菜，往后可在灶房换食单。'), '第一年　·　'+date())
 let r=s.me,ready=r&&r.at<=s.t,m=s.mom
 show('竹溪老宅',say(s.advice||(!s.ate?(r?'「吃了再出门，天黑之前记得回来。」':'「把米柴收进西厢，娘来生火。」'):'「走累了，回屋烤烤火。」'))+
 tip('家仓 · 米 '+W.rice(s)+' 份，柴 '+W.wood(s)+' 捆，够两人再吃 '+Math.min(Math.floor(W.rice(s)/2),W.wood(s))+' 天。娘'+(m?.place==='吃过'?'已经吃过':m?'有饭':'还没饭'))+
 row(!s.ate&&r?hot((!s.both?'陪娘吃饭 · ':'')+(ready?'吃':'等到 '+W.time(r.at)+' 吃')+r.dish,'eat'):'',!s.ate&&r?.place==='桌上'?b('装进饭盒','box'):'',!s.ate&&!r?b('添饭 / 自炊','cook'):'',soft('灶房食单',':kitchen'))+
 row(soft('找娘',':mother'),soft('打水',':well'),soft('看书桌',':family'))+row(hot('西厢家仓',':bag'),b('查看米缸','jar'),b('家事',':family'),soft('邻里求助',':aid'))+
 (s.goals?.[2]?tip('东屯渡集往西行两小时 · 柴每捆 '+W.price(s,'wood')+' 文'+(s.goals?.[4]?'　明日石料 '+W.price(s,'rock')+' 文、冬果 '+W.price(s,'fruit')+' 文':'')):'')+row(b('出门赶路',':map'),soft('陪娘坐坐 · 20分','talk'))+sleepUI(0))
}
function shop(){
 let city=near('city')
 show(city?'太平街 · 商铺':'东屯渡 · 米行','开市 08:00 — 18:00　布包 '+W.slots(s.bag)+' / '+s.cap+
 tip('布包有柴 '+num('wood')+' 捆 · 护家预留 '+(s.lock?Math.min(num('wood'),Math.max(0,2-st('wood'))):0)+' 捆')+(s.story.post&&!s.story.parcel&&!city?row(hot('送车夫的信','pledge parcel')):'')+row(hot('卖山货','bulk'),b('逐件卖',':sell'),soft('保留家用 '+(s.lock?'开':'关'),'lock'))+
 head('备口粮 · 可直接买两人份')+tip('白饭每日 12 文，加菜每日 18 文。柴另备。')+
 ['rice','veg'].map(k=>line(k==='rice'?'只买米':'米和菜',...[2,4,6].map(n=>b(n+' 天','basket '+k+' '+n)))).join('')+
 head('春耕准备')+Object.entries(W.tools).map(([k,[t,c]])=>line(t+' · '+c+' 文',s.tool[k]?'已添置':b('置办','gear '+k))).join('')+
 line('菜种 · 8 文',b('3 份','buy seed 3'),b('12 份','buy seed 12'))+
 (city?line('布庄 · 布包 '+s.cap+' 格',s.tailor?b('取包','claim'):s.cap<32?b('扩包 '+({10:180,16:520,24:1100})[s.cap]+' 文','tailor'):'已满级'):'')+
 row(b('买散货',':buy'),b('一碗饭 · 12文','meal'),city?b('客栈',':inn')+soft('货栈',':locker'):b('去沈家','go manor'),soft('回老宅','go home')))
}
function panel(id,keep=false){
 let sc=$('paper').scrollTop
 view=id
 if(custom(id))return
 switch(id){
 case 'intro':{
  let x=read()
  show('竹溪归乡','<p>第三回落榜那年冬天，父亲走了。<br>走到老院门口，娘还在等我吃饭。</p>'+
 row(x?hot(x.end?'查看家书':'继续 · 冬月'+(14+x.day)+'日',':resume'):'',b(x?'重新开始':'推开院门',x?':restart':':new',x?'':'gold'))+
 row(b('四时风物 · 赏景',':exhibit'),b('艰难开局',x?':hardcheck':':hard'),b('导入存档',':import'))+tip('WASD 行走　E 互动　B 布包　M 地图')+tip('手机横屏可用摇杆，点「行路」沿路赶集。'),'长沙府　／　冬日归家　　V1.60.9',false);break}
 case 'hardcheck':case 'restart':show('重新归家？','新档将替换当前进度，旧进度会另存到「前一局」。'+(id==='hardcheck'?'山货压价两成，第四日工钱落空。':'')+row(hot('开始',id==='restart'?':new':':hard'),soft('取消',':intro')),null,false);break
 case 'home':home();break
 case 'family':show('旧物与家事',tip('两处屋漏 · '+(s.roof?'已修好':'木料 2、石料 1'))+row(!s.read?b('翻看父亲旧账','chest'):'',!s.ink?b('收起砚台','ink'):'',!s.roof?b('补瓦 · 60分','repair'):'')+say(s.deed?'「西田是为供你读书卖掉的。如今咱们慢慢攒。」':s.read?'旧契上写着东屯渡沈家，去田庄问问。':'书案上放着三封落榜信。')+row(b('回灶房',':home'),b('去田庄','go manor')));break
 case 'kitchen':show('明日食单',tip('母亲只用家中存料。缺菜也能吃白饭。')+
 [['rice','白米饭','米 2、柴 1'],['veg','青菜饭','另加菜 2 · 精力 +5'],['egg','鸡蛋饭','另加蛋 2、菜 1 · +8'],['fish','鱼汤饭','另加鱼 1、菜 1 · +10']].map(([k,t,d])=>line(t+tip(d),s.recipe===k?'已选':b('下锅','recipe '+k))).join('')+
 tip('只有一份米时，若有两份野菜，娘会改煮两人稀粥。')+row(b('回家',':home')));break
 case 'aid':show('街坊互助',say('「缺柴去门外拾。要是米也没了，劳你帮我写封家信。」')+row(b('拾救急柴','rescue twig'),b('写信换米 · 1时','rescue scribe'),b('借一顿饭','rescue borrow'),s.owe?b('还半日工','debt'):'')+row(b('回家',':home')));break
 case 'bag':show('行囊与家仓',tip('腰带 · 旧柴刀、小石锤'+(s.tool.hoe?'、旧锄':'')+(s.tool.pail?'、田桶':'')+(s.tool.saw?'　工具柜 · 木锯':''))+
 (near('home')?row(hot('米柴菜种入仓','unload'),b('全部入仓','unload all'),soft('饭桌',':home')):tip('回老宅才能转存。'))+inv('bag')+
 (near('home')?inv('store')+(s.tag?row(hot('装好整批'+W.items[s.tag][0],'loadtag')):'')+(s.size<96?row(soft(s.size===24?'扩仓 · 木6、120文':'扩仓 · 木12、石6、360文','extend')):''):'')+row(b('行路',':map'),near('city')?b('货栈寄存',':locker'):''));break
 case 'locker':show('太平街 · 货栈','寄放在城里的物品，需要回城领取。'+['bag','locker'].map((bag,i)=>head((i?'寄存':'随身')+' · '+W.slots(s[bag])+' 格')+[...new Set(s[bag].map(x=>x.k))].map(k=>line(W.items[k][0]+' × '+W.count(s[bag],k),b(i?'领回':'寄存',(i?'retrieve ':'stash ')+k+' '+W.count(s[bag],k)))).join('')).join('')+row(b('回铺子',':city')));break
 case 'map':mapUI();break
 case 'town':case 'city':shop();break
 case 'buy':case 'sell':{
  let buy=id==='buy';show(buy?'米行 · 添置':'交给掌柜',tip('布包 '+W.slots(s.bag)+' / '+s.cap)+Object.entries(W.items).map(([k,a])=>{
   let price=buy?a[2]:W.price(s,k)
   return price&&(buy||num(k))?line(a[0]+' · '+price+' 文'+tip('包中 '+num(k)),b(buy?'买一':'卖一',id+' '+k),buy?b('买四','buy '+k+' 4'):b('全卖','sell '+k+' '+num(k))):''
  }).join('')+row(soft('回铺子',':use'),b('布包',':bag')));break}
 case 'inn':show('客店 · 小憩',tip('次日母亲为自己煮饭。在外可借灶或在店里吃饭。')+row(b('点饭 12文','meal'),b('借灶 · 自备米柴','kitchen'),soft('托人送饭 8文','send'),soft('邻里代送','neighbor'))+sleepUI(near('city')?20:12)+row(soft('行路',':map')));break
 case 'road':show('新桥 · 路口',say('车夫的粮车陷进车辙里了。前头是东屯渡，往北便是沈家。')+row(s.story.post?soft('交信去米行','go town'):hot('帮忙推车 · 9文','pledge roadwork'),goalKey?b('继续赶路',':walk-'+goalKey):'')+row(b('去田庄','go manor'),b('卖山货','go town'),soft('回家','go home')));break
 case 'manor':show('沈家田庄',tip('东家出料 · 每日一工 · 08 时开工，长活 11 时前、抄单 16 时前接')+
 (s.job>=0?say('今天的工已经结清了。'):W.tasks.map(([t,m,e,w],i)=>{
  if(i>=5&&i!==5+Math.floor((s.day-1)/5)%3)return ''
  let reason=i>0&&i<4&&s.done[i]?'已交工':i===1&&!s.stone?'先卖石':i===2&&!(s.day>=7||s.done[1]<s.day)?'补墙次日或第七日':i===3&&!(s.done[2]&&s.day>=s.done[2]+4)?'核账后隔三日':''
  return line(t+tip(m+' 分 · 耗力 '+e+' · '+w+' 文'),reason||b('领活',':job'+i))
 }).join(''))+row(b('查旧契','deed'),soft('去米行','go town'),soft('回家','go home'))+(s.choice?say(s.choice===1?'周婶补齐了工钱，答应来年帮忙。':'掌柜许诺提早捎来收粮信。'):''))
 break
 case 'old':show('旧契四至',say('东到沈家西院，西到东屯渡集，北依田埂，南临埠路。')+tip('旧田在集与田庄之间，今冬仍归沈家。')+row(b('到田庄','go manor'),soft('返回',':map')));break
 case 'field':show('冻土 · 三亩荒田',tip('开春后才能翻土。每处清草耗时 15 分、精力 4。')+s.plants.map((n,i)=>line(['东畦','南畦','北畦'][i]+' · 剩 '+n+' 处',n?b('除草','clear '+i):'已清理')).join('')+(s.goals?.[7]?head('立春排种')+say('「东畦向阳，先种那边吧。」')+tip('每亩十二格，先选一块。冬天预排不耗菜种。')+s.plants.map((n,i)=>line(['东畦','南畦','北畦'][i]+(s.plan?.[0]===i?' · 已排 '+s.plan[1]+' 格':''),...[3,6,9,12].filter(q=>q<=st('seed')+num('seed')).map(q=>b(q+' 格','plan '+i+' '+q)))).join(''):'')+row(b('行路',':map')));break
 case 'book':show('家书 · 冬日八事',row(b('访古记',':stories'))+tip('可交错完成。没有硬期限，冬廿八夜结算。')+W.qlist.map(([t,d],i)=>line((s.goals?.[i]?'✓ ':'○ ')+t+tip(d),s.goals?.[i]?'':soft('前往','go '+['home','home','home','wood','town','manor',s.read?'manor':'home','town'][i]))).join('')+row(b('流水账',':log'),soft('行路',':map')));break
 case 'log':show('母子的账本',tip('生命 100　精力 '+W.energy(s)+'　家中余米 '+W.rice(s)+'　余柴 '+W.wood(s))+(s.advice?say(s.advice):'')+s.days.slice().reverse().map(d=>line('冬'+(d.day+14)+'日　'+d.cash+'文'+tip('米 '+d.rice+'　柴 '+d.wood+'　你'+(d.food?'已吃':'挨饿')+'　娘'+(d.mom?'已吃':'挨饿')))).join('')+head('最近动静')+s.log.slice(0,40).map(x=>line(x)).join(''));break
 case 'wait':show('时辰',tip('对话和菜单期间暂停。熬到凌晨两点会大幅损失精力。')+row(...[15,30,60,120].map(n=>b(n+' 分钟','wait - '+n)),s.t<480?b('等到开门','wait - '+(480-s.t)):'',s.t<1320?b('等到夜里','wait - '+(1320-s.t)):'')+row(b('附近事务',':use'),soft('通宵到天亮','sleep none')));break
 case 'late':show('丑时已至',tip('凌晨两点已过。选择就近留宿，或通宵赶工。')+row(near('home')||near('inn')||near('city')?hot('睡足七小时','sleep long'):hot('就近借宿',':shelter'),soft('通宵','sleep none')),null,false);break
 case 'system':show('竹溪人家',tip('V1.60.9　／　第一年冬十五至廿八')+say('WASD 移动，拖动画面转向，滚轮调距离。E 互动，F 交谈，M 全图，B 布包，P 暂停。出门前记得吃饭，回家后把米柴存进家仓。')+row(b('手动保存',':save'),b('读取手动档',':manual'),soft('今早重来',':morning'),soft('交易前',':before'),soft('前一局',':previous'))+row(b('导出存档',':export'),b('导入存档',':import'),soft('清晨叮嘱 '+(s.hints?'开':'关'),'hint'))+row(b('时辰',':wait'),b('流水账',':log'),soft('标题画面',':title'),soft(sky?'回艺术馆':'原版漫游',':exit'))+tip('自动存档仅保存在当前浏览器。'));break
 case 'end':show('春回竹溪',say('「开春了。先种东边那一垄吧，你爹以前就是这么做的。」')+line('冬末余钱',money())+line('家中米柴',W.rice(s)+' 份米　'+W.wood(s)+' 捆柴')+line('吃饱的日子',s.days.filter(d=>d.food&&d.mom).length+' / 14')+line('归家八事',Object.keys(s.goals||{}).length+' / 8')+line('春耕准备',(s.tool.hoe?'锄 ':'')+(s.tool.pail?'桶 ':'')+'菜种 '+(num('seed')+st('seed')))+(s.plan?line('来春先种',['东畦','南畦','北畦'][s.plan[0]]+' '+s.plan[1]+' 格'):'')+row(b('保存家书',':export'),b('看流水账',':log'),soft('返回标题',':title'))+tip('第一年冬季篇完。立春存档已保留，播种将在 P2 开放。'),'第二年　·　立春',false);break
 default:if(W.nodes[id]){
  let [max,min,ep,q]=W.nodes[id],left=W.left(s,id),k=W.items[id][0]
  show(name(id),say(({wood:'砍下的柴记得给灶下留几捆。',rock:'沈家西院正在补墙，镇上收石。',fruit:'一丛能摘三枚。冬果放三日就坏。',fish:'芦苇边有线钩，今天可以钓一次。',wild:'野菜配一份米，能熬两碗粥。',log:'倒木得有木锯才能锯开。'})[id])+line('可采 '+left+' / '+max,'布包 '+W.slots(s.bag)+' / '+s.cap)+tip('每次 '+k+' × '+q+'　耗时 '+min+'分　耗力 '+ep)+(left?row(...Array.from({length:left},(_,i)=>b(i===0?'采一次':'× '+(i+1),'gather '+id+' '+(i+1)))):tip(id==='fish'?'明天再来':'采后隔一天恢复'))+row(b('继续赶路',':map'),soft('回家','go home')))
 }else if(id.startsWith('job'))job(+id.slice(3))
 }
 if(keep)$('paper').scrollTop=sc
}
function job(i){
 let [name,mins,ep,wage]=W.tasks[i],questions=[
 [['木头摆稳，第一刀怎么下？','顺纹劈','横着砸'],['劈好的柴先放哪边？','堆在干燥棚内','放在雨里']],
 [['墙脚松了，先做什么？','填石找平','直接盖瓦'],['剩了半块方石，怎么摆？','压住两块下层石的缝','让上下缝对齐']],
 [['周婶做了两整天又半日，每天 40 文，账上写 80。该补多少？','补 20 文','补 40 文']],
 [['六袋稻，运走两袋，给佃户开的存粮收据该写几袋？','四袋','六袋'],['落款以后呢？','双方各留一份','烧掉存根']],
 [['米六文、菜三文、柴八文。抄下三样的合价。','十七文','十九文']],
 [['粮袋该放哪？','垫高防潮','露天堆放']],[['三排，每排八袋，共几袋？','二十四','二十六']],[['湿草席该怎么收？','先晾再卷','直接入库']]
 ][i],question=questions[challenge],choices=question?[b(question[1],':right'),soft(question[2],':wrong')]:[]
 if((i+challenge)%2)choices.reverse()
 show(name,tip('工钱 '+wage+'文 · '+mins+'分 · 耗力 '+ep)+(s.ink&&[2,3].includes(i)?say('「这方砚台，像是你爹当年用的。」'):'')+(question?say(question[0])+row(...choices)+(i===0?row(soft('按熟手做法完成','job 0')):''):i===2?say('账页边上，赫然是父亲卖田时的名字。周婶少记的半日，怎么说？')+row(b('当面提醒工头','job 2 1'),b('私下交给账房','job 2 2')):row(hot('交工领钱','job '+i)))+row(soft('回工牌',':manor')))
}
let routes,env,pose,trip,busy,inside=false,goalKey=''
const gates={school:8,peak:9,temple:10,tomb:23},ports=['east','west','pier','port'],labels=['春','夏','秋','冬'],weatherNames=['晴','阴','雨','雪']
const places={temple:[['大雄宝殿','点香祈福','incense'],['斋堂','施粥 · 米 1 / 12 文','porridge']],school:[['讲堂','校抄 · 22 文','copy'],['御书楼','研读农书 · 除草省力','learn']],peak:[['六朝松','采山草','herb'],['白鹤泉','歇脚饮泉','spring']]}
const station=()=>[['饭桌',922.24,586.42,'home'],['灶台',924.35,586.28,'kitchen'],['家仓',921.19,586.31,'bag'],['水井',921,587.67,'well'],['卧榻',924.56,584.52,'bed'],['父亲的书桌',923,584.4,'family'],['母亲',...(z.mom||[924,587]),'mother']].map(([a,x,d,k])=>[a,k,W.dist(s.pos,[x,d])]).filter(p=>p[2]<.88).sort((a,b)=>a[2]-b[2])[0]
function promptFor(m){
 if(me().ride)return '行船中 · 直接靠岸'
 if(trip)return '停步 · 前往'+name(trip.to)
 if(near('home')&&s.met&&station())return station()[0]
 return near(m)?name(m):'沿路问询'
}
function cancelWalk(){trip=me().path=null;me().moving=false;z.clear()}
function walk(k){
 if(me().ride)return note('请先靠岸')
 if(near(k)&&(!ports.includes(k)||W.dist(s.pos,W.xy(k))<.72))return panel(k)
 if(Math.abs(s.pos[0]-923)<2.1&&Math.abs(s.pos[1]-584.95)<1.14)return note('从正门走到院中再启程')
 let route=routes.plan(s,k)
 if(!route)return note('道路受阻，请靠近大路，或等城门开启再试')
 if(route.over&&W.dist(s.pos,W.xy(route.to))<=.72){cancelWalk();goalKey=k;return panel(route.to)}
 cancelWalk();trip=me().path=route;me().travel=0;goalKey=k;close()
 note(route.over?'先走到'+name(route.to)+'，按 E 登船':'走向'+name(k)+' · 方向键或 E 停步')
}
function mark(){
 for(let k in W.spots)if(!s.visits[k]&&near(k)){s.visits[k]=true;note('初到'+name(k)+' · 已记入行路簿')}
}
function mapUI(){
 let coach=['town','city','manor','inn','dock'].some(near)
 let entries=Object.keys(W.spots).map(k=>{let [dt,de]=W.trip(s,k),fee=W.fare(s,k),bus=coach&&['town','city','temple','office','school','peak','tomb','dock','home'].includes(k)
 return line(name(k)+tip(near(k)?'身在此处':(s.visits[k]?'快行 '+dt+' 分 · 耗力 '+de:'初访')+(fee?' · 渡资 '+fee+' 文':'')),near(k)?b('查看',':'+k):soft('沿路走',':walk-'+k)+(s.visits[k]?b('快行','go '+k):bus?b('搭车 8 文','ride '+k):''))})
 show('竹溪行路',row(b('长沙府全图　M',':atlas'),soft('时间安排',':wait'),soft('访古记',':stories'))+tip('初次沿路走，按 E 或移动接管。两河分段渡船。集镇可搭车，卯时至十七时，渡资另计。')+(s.deed?row(soft('西田 · 看旧契四至',':old')):'')+entries.join(''))
}
function ferry(){
 let p=me(),ashore=p.ride
 if(!ashore&&s.cash<4)return note('船钱还差 '+(4-s.cash)+' 文')
 if(!ashore&&s.t>=1440)return note('夜深了，明早再渡')
 if(!ashore){
  let k=ports.find(k=>near(k))
  if(!k)return note('再靠近渡口些')
  if(W.dist(s.pos,W.xy(k))>.72)return note('请走近栈桥尽头再上船')
 }
 let bank=s.pos.slice(),msg=z.sim.act()
 if(!ashore&&!p.ride)return note(msg)
 if(p.ride){s.cash-=4;s.embark={bank,ride:{...p.ride},goal:goalKey}}
 else delete s.embark
 close();s.pos=p.player.slice(0,2);if(p.t>s.t)[s]=W.act(s,'wait',null,Math.ceil(p.t-s.t));sync();refresh();note(msg)
 if(!p.ride)landed()
}
function landed(){
 delete s.embark;s.pos=me().player.slice(0,2);mark();refresh()
 if(goalKey&&W.spots[goalKey]&&!near(goalKey))panel('shore')
 else note('渡船已靠岸')
}
function stories(){
 let h=s.story
 show('访古记',tip('家事之外的几桩缘分 · 善行、校抄与代笔占用当日工位。')+
 [['road',h.parcel?'车夫的家信已送达':h.post?'将信捎到东屯渡米行':'帮车夫扶起粮车'],['temple',h.porridge?'已在斋堂施粥':'带一份米到斋堂施粥，点香后回家看娘'],['peak',h.herbs?'带山草回家，陪娘煮茶':'六朝松下寻山草，白鹤泉边歇脚'],['school',h.learn?'已习农桑 · 除草耗力减半':'讲堂校抄，御书楼读书'],['office',h.file?'可代写呈文':'读父亲旧账，再到巡抚署查契'],['tomb',h.bookmark?'已得漆绘书签':h.song?'将船歌带回辛追身边':h.ghost?'去湘江货栈听船歌':'到内棺旁与辛追交谈']].map(([k,t])=>line(name(k)+tip(t),b('行路',':map'))).join(''))
}
function openSite(id){
 if(!near(id)||!gates[id])return
 cancelWalk();close();inside=true;$('zx').hidden=true
 try{z.enter(gates[id])}catch(e){inside=false;$('zx').hidden=false;throw e}
 const root=$('land').querySelector('.kf,.mwd'),tomb=id==='tomb'
 if(!root)return
 let side=document.createElement('aside');side.className='visiting '+id;root.append(side)
 const target=root.querySelector('.ktip')
 const effects=document.createElement('div');effects.className='zxAir '+id
 for(let i=0;i<14;i++){
  const fleck=document.createElement('i')
  fleck.style.cssText='left:'+((i*47+5)%100)+'%;animation-duration:'+(5+i%6)+'s;animation-delay:-'+(i*.83)+'s'
  effects.append(fleck)
 }
 root.append(effects)
 let words=''
 function render(){
  let spot=root.querySelector('[data-view="2"][aria-pressed="true"]')?target?.querySelector('b')?.textContent||'':'',h=s.story,open=root.classList.contains('xz-open')
  let content=tomb?(h.bookmark?'漆绘书签 · 船歌已归':h.ghost&&!h.song?'到湘江货栈听船歌':open?b(h.song?'唱起湘江船歌':'听辛追的托付',h.song?'returnSong':'ghost'):'靠近内棺，按 F 与辛追说话'):places[id].map(([where,label,action])=>spot.includes(where)?(h[action]===s.day||action==='learn'&&h.learn?'✓ '+label:b(label,action)):where+' · '+label).join('<br>')
  side.innerHTML='<strong>'+name(id)+'　'+W.time(s.t)+'</strong><br>'+content+(words?'<br>'+words:'')
 }
 const obs=new MutationObserver(render)
 if(target)obs.observe(target,{childList:true,subtree:true})
 if(tomb)obs.observe(root,{attributes:true,attributeFilter:['class']})
 side.onclick=e=>{
  let k=e.target.dataset.op;if(!k)return
  try{let [x,msg]=W.act(s,'pledge',k);s=x;save();words=msg}catch(e){words=e.message}render()
 }
 root.addEventListener('click',e=>{if(e.target.closest('.return,.md-exit'))obs.disconnect()})
 render()
}
function custom(id){
 const h=s.story
 if(id in gates){
  let detail=id==='tomb'?'下到内棺边，按 F 和辛追交谈。':places[id].map(([a,t])=>a+' · '+t).join('　')
  show(name(id),say(detail)+tip('入内后可步行或使用场景导览。互动消耗游戏时间。')+row(hot('进入'+name(id),':enter-'+id),soft('访古记',':stories')))
 }else if(ports.includes(id))show(name(id),tip('每程四文，按班次启航。抵达后可接着赶路。')+row(W.dist(s.pos,W.xy(id))>.72?hot('走到栈桥',':walk-'+id):hot('候船过河',':ferry'),b('行路',':map')))
 else if(id==='shore')show('船到岸了',row(hot('继续去'+name(goalKey),':walk-'+goalKey),soft('自己走',':close')))
 else if(id==='stories')stories()
 else if(id==='office')show('巡抚署 · 契房',say('「令尊的旧账可曾读过？田契都收在这里。」')+row(b('查旧契','pledge file'),hot('代写呈文 · 18文','pledge write')))
 else if(id==='dock')show('湘江货栈',say('「水长船远，归时莫忘岸边灯。」')+row(b('听船歌','pledge song'),soft('车行',':map')))
 else if(id==='well')show('院里的井',row(b('打水洗面 · 10分','water'),soft('回家',':home')))
 else if(id==='mother')show('母亲',say(s.advice||'今天走了这么远，歇一歇吧。')+row(b('说说话','talk'),b('山草煮茶','pledge tea'),soft('饭桌',':home')))
 else if(id==='bed')show('东厢卧榻',sleepUI(0)+row(soft('回家',':home')))
 else if(id==='weather')show('岁时与天色',row(hot('竹溪四时 · 赏景',':exhibit'))+tip('四时仅供赏景，农事与物价仍按冬月计算。')+head('草木')+row(...labels.map((t,i)=>b((i===env.season?'✓ ':'')+t,':tint'+i)))+head('天色')+row(...weatherNames.map((t,i)=>b((i===env.weather?'✓ ':'')+t,':sky'+i)))+row(soft('恢复冬月与每日天气',':normal')))
 else return false
 return true
}
function use(){
 if(trip){cancelWalk();goalKey='';return note('歇脚 · 行路簿可重新选路')}
 if(me().ride)return ferry()
 if(near('home')&&s.met&&station())return panel(station()[1])
 let id=at()
 if(near(id))return panel(id)
 note(z.sim.act())
}
function finish(){
 if(!busy)return
 let last=busy;busy=null;clearTimeout(last.timer);z.feast=false;$('cinema').hidden=true
 view=last.view;doIt(last.code,last.force,true);z.paint();z.draw()
}
function animate(code,force,id){
 cancelWalk()
 let len=({eat:s.both?1650:3400,sleep:1750,fish:2340})[id]||1620
 busy={id,t:performance.now(),len,view,code,force,timer:setTimeout(finish,len)}
 z.feast=id==='eat'&&near('home')&&!s.both
 close();$('cinema').hidden=false;$('cinema').className=id
 $('cinema').innerHTML=b((z.feast?'娘说，往后咱们一起吃饭。':({eat:'用饭',sleep:'灯火渐熄',clear:'清理田畦'})[id]||W.items[id]?.[0]||'劳作')+'　跳过 ›',':skip')
}
function doIt(code,force=false,done=false){
 if(busy){if(code===':skip')finish();return}
 if(me().ride&&![':use',':close',':system',':save',':export',':title',':resume',':ferry'].includes(code)&&active)return note('先靠岸再办事')
 let [op,k,n]=code.split(' ')
 try{
  if(op.startsWith(':')){
   let action=op.slice(1)
   if(action==='exhibit')return exhibit()
   if(action.startsWith('walk-'))return walk(action.slice(5))
   if(action.startsWith('enter-'))return openSite(action.slice(6))
   if(action==='ferry')return ferry()
   if(action==='normal'||/^(sky|tint)[0-3]$/.test(action)){
    if(action==='normal'){delete s.sky;delete s.tint}else s[action.slice(0,-1)]=+action.at(-1)
    env.tick(s,0);save();close();return
   }
   if(action==='close'){if(!active)return panel('intro');if(s.t>=1560&&!s.end)return panel('late');return close()}
   if(action==='title'){save();active=false;return panel('intro')}
   if(action==='new'||action==='hard'){let old=read();if(old)try{localStorage.setItem(key+'.previous',JSON.stringify(old))}catch{};return startGame(W.fresh(action==='hard'),false)}
   if(['resume','manual','morning','before','previous'].includes(action)){
    let x=read(action==='resume'?'':'.'+action);if(!x)return note('暂时没有这份存档')
    startGame(x,true);return note('已回到'+date()+' '+W.time(s.t))}
   if(action==='import'){let input=document.createElement('input');input.type='file';input.accept='.json';input.onchange=async()=>{try{let x=JSON.parse(await input.files[0].text());if(!valid(x))throw Error();startGame(x,true)}catch{note('无法识别这份家书')}};input.click();return}
   if(action==='export'){let a=document.createElement('a');a.download='竹溪归乡-'+date()+'.json';a.href=URL.createObjectURL(new Blob([JSON.stringify(s)],{type:'application/json'}));a.click();setTimeout(()=>URL.revokeObjectURL(a.href),1000);return}
   if(action==='exit'){save();location.href=sky?'/#SCENE-002':'长沙山水.html';return}
   if(action==='save'){save('.manual');if(saved)note('已保存　'+date()+' '+W.time(s.t));return}
   if(action==='use')return use()
   if(action==='right'){challenge++;return panel(view)}
   if(action==='wrong')return note('工头摆了摆手，再想想。')
   if(action.startsWith('job'))challenge=0
   if(action==='atlas'){close();atlas=true;$('zx').hidden=true;z.map();return}
   if(action==='shelter'){s.pos=W.xy(W.dist(s.pos,W.xy('home'))<W.dist(s.pos,W.xy('inn'))?'home':s.pos[0]<826?'city':'inn');land();return panel(at())}
   if(action==='over')return doIt(confirmOp,true)
   return panel(action)
  }
  if(op==='go'&&!s.visits[k])return walk(k)
  let [next,msg]=W.act(s,op,k,n?Number(n):1,force)
  if(!done&&['gather','clear','sleep','eat'].includes(op))return animate(code,force,op==='gather'?k:op)
  if(op==='ride')op='go'
  if(['buy','sell','basket','bulk','gear','tailor','job','sleep','go','extend'].includes(op))save('.before')
  s=next
  if(op==='go'||op==='sleep'){goalKey='';land();if(op==='sleep')save('.morning')}
  else sync()
  refresh()
  if(msg)note(msg)
  if(s.end)return panel('end')
  if(s.t>=1560)return panel('late')
  if(op==='go'||op==='sleep'){close();if(op==='go'&&!s.met)return note('娘在门前喊道：「饭给你盖在锅里，别空着肚子走远了。」');if(op==='go'){note(msg+' · 按 E 互动');if(!near(k))note('路不平，请沿路靠近'+name(k))}return}
  if(op==='job'){if(k==='0')z.act.start('cut');panel('manor');return}
  if(op==='gather'||op==='clear'){close();return}
  if(op==='eat'&&s.day===1&&near('home'))return panel('home')
  if(op==='jar')return panel('bag')
  panel(view||at(),!['meet','eat'].includes(op))
 }catch(err){
  if(err.message.startsWith('精力不够')&&!s.over){confirmOp=code;return show('再撑一阵？','今天还能透支做一次重活，明早少 10 点精力。'+row(hot('坚持完成',':over'),soft('算了',':close')))}
  note(err.message)
 }
}
// 景观展签和游戏使用同一个相机与场景，预览态不写存档。
let quiet=false,lastShot=0,slowFrames=0,paintFrames=5
let showing=false,art,shot=0,turn=0,tilt=0,factor=1,dragging,keep
const shots=[
 ['竹溪老宅','柴门','东篱炊烟', [-.49,1.07], [.04,-1.31,.78],[1.86,1.68,5.6]],
 ['三亩薄田','田埂','田间拾穗',[6.47,4.75],[7.68,3.12,.46],[10.31,2.87,8.36]],
 ['西坡山林','山林','林深见石',[-12.85,-6.62],[-13.51,-7.65,.66],[-10.84,1.67,-3.24]],
 ['芦苇塘','池塘','风过芦花',[3,-9],[3.25,-10.82,.41],[1.1,1.71,-6.56]]]
const seasonsList=['春','夏','秋','冬'],dayList=['清晨','日间','黄昏','夜晚'],days=[422,782,1051,1204]
let hour=1,month=0,climate=0
let sheet=document.createElement('section');sheet.id='zhx';sheet.hidden=true;app.appendChild(sheet)
const icon=(path)=>'<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="'+path+'"/></svg>'
const arrow=icon('M4 12h16m-6-6 6 6-6 6'),eye=icon('M3 9V4h5m8 0h5v5m0 6v5h-5M8 20H3v-5'),sun=icon('M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5M17.5 17.5 19 19M5 19l1.5-1.5M17.5 6.5 19 5')
function label(){
 const button=(k,v,sel=false,desc='')=>'<button data-c="'+k+'" aria-pressed="'+sel+'" '+(desc?'aria-label="'+desc+'" title="'+desc+'"':'')+'>'+v+'</button>'
 sheet.innerHTML='<header><div class="zhTitle"><i>长沙</i><div><b>竹溪归乡</b><small>长沙府　·　四时风物</small></div></div><div class="zhSky"><div>'+seasonsList.map((t,i)=>button('yr'+i,t,i===month)).join('')+'</div><div>'+button('time',sun+dayList[hour],false,'切换时辰 · '+dayList[hour])+button('air',weatherNames[climate],false,'切换天气 · '+weatherNames[climate])+'</div></div></header>'+
 '<footer><nav>'+shots.map(([t],i)=>button('cam'+i,'<em>0'+(i+1)+'</em>'+t,i===shot)).join('')+'</nav><div class="zhEnd">'+button('clean',eye,false,'隐藏界面 · H')+button('play','进入游戏 '+arrow)+'</div></footer>'+
 '<div class="zhHint">拖动环看　·　滚轮拉近　·　← → 换景</div>'
}
function aim(){
 paintFrames=quiet?1:5;lastShot=0
 let v=shots[shot],a=v[3],c=v[4],p=me()
 s.pos=[923+a[0],587+a[1]];s.tint=month;s.sky=climate;s.t=days[hour];s.ready=shot===0?s.t+30:0
 p.player=[...s.pos,z.f.floor(...s.pos)??z.f.base(...s.pos)]
 p.t=s.t;p.yaw=Math.atan2(c[0]-a[0],c[1]-a[1]);p.moving=false;p.path=p.ride=null
 z.clear();sync();label();z.paint();z.render.shadowMap.needsUpdate=true;z.draw()
}
function look(){
 let [,,,a,c,o]=shots[shot],dx=o[0]-c[0],dz=o[2]-c[1],y=art.level(c[0],c[1])
 let cam=z.camera,d=Math.hypot(dx,dz),ang=Math.atan2(dx,dz)+turn,r=Math.hypot(d,o[1]-c[2])*factor
 let slope=Math.min(1.29,Math.max(.032,Math.atan2(o[1]-c[2],d)+tilt))
 let x=c[0]+Math.sin(ang)*r*Math.cos(slope),b=c[1]+Math.cos(ang)*r*Math.cos(slope)
 cam.position.copy(T.vec([923+x,587+b,Math.max(y+c[2]+r*Math.sin(slope),art.level(x,b)+.26)*.082]))
 cam.lookAt(T.vec([923+c[0],587+c[1],(y+c[2])*.082]))
 cam.fov=Math.min(88,Math.max(40,44/Math.pow(cam.aspect/1.72,.67)));cam.updateProjectionMatrix();z.hero.visible=true
}
function exhibit(){
 keep={s,view,active};s=W.fresh();active=false;showing=true;view='';turn=tilt=0;factor=1
 $('zx').hidden=true;sheet.hidden=false;app.classList.add('zhView');aim()
}
function leave(){
 showing=false;sheet.hidden=true;app.classList.remove('zhView');$('zx').hidden=false;sheet.classList.remove('zhClean')
 s=keep.s;active=keep.active;z.clear();land();z.render.shadowMap.needsUpdate=true
 if(active){close();refresh()}else panel('intro')
}
function switchShot(i){shot=(i+4)%4;turn=tilt=0;factor=1;aim()}
sheet.onclick=e=>{
 let k=e.target.closest('button')?.dataset.c
 if(!k){if(sheet.classList.contains('zhClean')&&!dragging)sheet.classList.remove('zhClean');return}
 if(k==='play')return leave()
 if(k==='clean'){sheet.classList.add('zhClean');return}
 if(k.startsWith('cam'))return switchShot(+k.at(-1))
 if(k==='time')hour=(hour+1)%4
 if(k==='air')climate=(climate+1)%4
 if(k.startsWith('yr'))month=+k.at(-1)
 aim()
}
sheet.onpointerdown=e=>{if(!e.target.closest('button')){dragging=e;sheet.setPointerCapture(e.pointerId)}}
sheet.onpointermove=e=>{if(dragging){turn-=(e.clientX-dragging.clientX)*.007;tilt+=(e.clientY-dragging.clientY)*.004;dragging=e;paintFrames=1;z.draw()}}
sheet.onlostpointercapture=()=>dragging=null
sheet.onwheel=e=>{factor=Math.min(1.62,Math.max(.45,factor*Math.exp(e.deltaY*.001)));paintFrames=1;z.draw();e.preventDefault()}
function galleryKey(e){
 e.stopImmediatePropagation()
 if(e.repeat)return
 if(e.key==='Escape')leave()
 if(e.key.toLowerCase()==='h')sheet.classList.toggle('zhClean')
 if(e.key==='ArrowRight'||e.key==='ArrowLeft')switchShot(shot+(e.key==='ArrowRight'?1:-1))
}

function tick(dt){
 if(showing){
  let now=performance.now();if(lastShot&&now-lastShot>320&&paintFrames>0)slowFrames++;lastShot=now
  if(slowFrames>=3)quiet=true
  paintFrames=Math.max(0,paintFrames-1)
  let a=shots[shot][3],p=me()
  p.player=[...s.pos,z.f.floor(...s.pos)??z.f.base(...s.pos)]
  p.moving=false;p.path=null;p.ride=null;env.tick(s,dt);draw(s,dt);return
 }
 if(busy){z.clear();me().player=[...s.pos,z.f.floor(...s.pos)??z.f.base(...s.pos)];draw(s,dt);env.tick(s,dt);return}
 let p=me(),a=p.player,old=s.pos,dist=W.dist(a,old)
 let blocked=false
 if(dist<2)for(let i=1;i<=Math.ceil(dist/.04);i++){
  let r=i/Math.ceil(dist/.04),x=Math.abs(old[0]+(a[0]-old[0])*r-923),d=old[1]+(a[1]-old[1])*r-584.95
  if((Math.abs(x-2.03)<.09&&Math.abs(d)<.98||x<2.09&&(Math.abs(d+.89)<.085||Math.abs(d-.88)<.075&&x>.32))){blocked=true;break}
 }
 if(blocked||W.dist(a,[926,576])<1.38){p.player=[...old,z.f.floor(...old)??z.f.base(...old)];p.moving=false;dist=0;if(trip){cancelWalk();note('请绕过院墙再启程')}}
 else s.pos=a.slice(0,2)
 if(dist<1.4&&!p.ride){s.walk+=dist;if(s.walk>16){s.power=Math.max(0,s.power-1);s.walk-=16}}
 let riding=!!p.ride
 clock+=dt*(trip?trip.minutes*2.9/trip.length:riding?4:1);auto+=dt
 if(clock>=1){let minutes=Math.floor(clock);clock-=minutes;[s]=W.act(s,'wait',null,Math.min(minutes,1560-s.t));if(s.t>=1560){cancelWalk();panel('late')}}
 p.t=s.t%1440;z.sim.update()
 if(riding&&!p.ride)landed()
 else if(riding)s.pos=p.player.slice(0,2)
 else if(!s.end)mark()
 if(trip&&!p.path){let q=trip;trip=null;if(p.travel<q.length)goalKey='';if(p.travel>=q.length){note('抵达'+name(q.to)+' · E 互动');if(q.over&&near(q.to))panel(q.to)}}
 if(trip&&near('road')&&s.story.stop!==s.day&&trip.key!=='road'&&s.t<1050&&!s.story.parcel){
  s.story.stop=s.day;cancelWalk();panel('road')
 }
 draw(s,dt);env.tick(s,dt);pins();hud()
 if(auto>5){save();auto=0}
}
window.__ice={grove:true,pose(dt){pose?.(s,dt,busy);art?.tick(s,dt,env);if(showing)look()},places:Object.entries(W.spots).map(([id,[name,x,y]])=>({name,p:[x,y],id:-1,type:1})),link(link){z=link},hold(){if(showing)return document.hidden||quiet&&paintFrames<=0;return inside||!!view||!active||document.hidden},tick}
try{
 scene=T.scene($('land'),{},'SCENE-002');scene.init();scene.reset();await scene.show({id:'SCENE-002'})
 scene.mode(T.mode);z.weather=scene.weather;routes=journey(z,W);draw=makeYard(T,z,W);env=seasons(T,z,W);pose=gesture(T,z,W,env);art=grove(T,z,W);land()
 new MutationObserver(()=>{if(inside&&!z.ui.hidden){inside=false;$('zx').hidden=false;sync();refresh();if(s.t>=1560)panel('late')}}).observe(z.ui,{attributes:true,attributeFilter:['hidden']})
 ;z.render.setPixelRatio(Math.min(1,window.devicePixelRatio))
 $('tools').innerHTML=b('行路',':map')+b('布包',':bag')+b('家书',':book')+b('时辰',':wait')+b('天色',':weather')+b('存档',':system')
 $('pins').innerHTML=Object.keys(W.spots).map(id=>'<span class="pin" data-id="'+id+'">'+name(id)+'</span>').join('')
 $('zx').onclick=e=>{let cmd=e.target.closest('button')?.dataset.op;if(cmd)doIt(cmd);else if(e.target===$('veil')&&active)doIt(':close')}
 window.addEventListener('keydown',e=>{
  if(showing)return galleryKey(e)
  if(atlas||inside)return
  if(busy){if(e.key==='Escape')finish();e.stopImmediatePropagation();return}
  if(active&&!view&&!e.repeat&&/^[1-6]$/.test(e.key)){e.stopImmediatePropagation();doIt('gather '+['wood','rock','fruit','wild','fish','log'][+e.key-1]);return}
  let k=e.key.toLowerCase(),a=({m:'atlas',p:'system',e:'use',f:'use',b:'bag',l:'map',q:'book',escape:view?'close':'system'})[k]
  if(view||a){if(k==='tab'||(k==='enter'||k===' ')&&e.target.closest?.('#paper button'))return;e.stopImmediatePropagation();if(a&&!e.repeat){e.preventDefault();if(!view||k==='escape'||active&&!s.end&&s.t<1560&&['l','b','q','p','m'].includes(k))doIt(':'+a)}}
 },true)
 const atlasEl=z.ui.querySelector('.atlas')
 new MutationObserver(()=>{if(atlas&&atlasEl.hidden){atlas=false;$('zx').hidden=false;z.draw()}}).observe(atlasEl,{attributes:true,attributeFilter:['hidden']})
 window.addEventListener('pagehide',()=>save());document.addEventListener('visibilitychange',()=>{save();z.clear();z.draw()})
 if(location.search.includes('grove=1')||window.ZXgrove)exhibit();else panel('intro')
}catch(e){$('paper').textContent='长沙府未能载入 · '+e.message;console.error(e)}
}
