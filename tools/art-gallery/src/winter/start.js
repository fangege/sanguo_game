import {Winter} from './winter-core.js'
import {makeYard} from './yard.js'
const skin="body{overflow:hidden;background:#1f3633}#land{position:fixed;inset:0;touch-action:none}#land canvas{display:block}\n#land .cs-life>:is(.bar,.task,.direction,.hint,.book,.compass,.toast),#land .actions [data-cmd=act]{display:none!important}\n#land .cs-life .actions{right:22px;bottom:22px}\n#land .cs-life .actions button{background:#1b342bc9;border:1px solid #fff3;border-radius:20px;min-height:32px;color:#fff4d8}\n#land .cs-life .actions button:last-of-type{display:none}\n#zx{font:15px/1.6 \"Noto Sans CJK SC\",system-ui,sans-serif;position:fixed;inset:0;pointer-events:none;color:#fcf4da;z-index:12;--ink:#193f37;--gold:#ffda8c;--brush:\"Noto Serif CJK SC\",\"Songti SC\",serif}\n#zx [hidden]{display:none!important}#zx *{box-sizing:border-box}\n#zx button{pointer-events:auto;font:inherit;line-height:1.45;cursor:pointer;border:none;background:#20463e;color:#fff4d9;border-radius:5px;padding:8px 14px;min-height:36px}\n#zx button:hover,#zx button:focus-visible{background:#995338;color:white}\n#zx button.gold{background:#b24c2d;color:white}#zx .gold:hover{background:#8c4027}\n#zx .hud,#zx .menu,#zx #action,#zx #quest,#zx #note{position:absolute;background:linear-gradient(110deg,#142c2afa,#183c34e8);border:1px solid #edd7a46b;box-shadow:0 6px 24px #17231d26;border-radius:9px}\n#zx .hud{left:22px;top:21px;padding:11px 16px;min-width:212px;font-size:14px;pointer-events:auto}#zx .hud b{font:700 19px var(--brush);color:#ffe8b1}\n#zx .hud div,#zx .line{display:flex;align-items:center;justify-content:space-between;gap:12px}\n#zx .hud div+div{margin-top:5px}\n#zx .track{height:6px;border-radius:6px;background:#ffffff30;overflow:hidden;width:96px}#zx .track i{display:block;height:100%;background:#a4d49b}\n#zx .menu{right:22px;top:21px;display:flex;overflow:hidden;padding:4px}#zx .menu button{background:transparent;padding:6px 13px}#zx .menu button:hover{background:#fff2}\n#zx #action{left:50%;bottom:8%;transform:translateX(-50%);padding:10px 24px;color:#fff3cb;font-weight:600;white-space:nowrap;letter-spacing:1px;border-radius:30px}\n#zx #action:hover{background:#8c4027}\n#zx #quest{bottom:22px;left:22px;text-align:left;font-size:14px;padding:10px 16px;max-width:31vw}\n#zx #quest b{display:block;color:var(--gold);font:700 18px var(--brush);margin-bottom:3px}\n#zx #note{left:50%;top:19%;transform:translateX(-50%);padding:9px 18px;text-align:center;z-index:70;max-width:min(490px,90vw);border-color:#e3c484}\n#zx #veil{pointer-events:auto;position:absolute;inset:0;display:flex;align-items:center;justify-content:flex-end;padding:3vw;background:linear-gradient(90deg,transparent 25%,#122b2845)}\n#zx #paper{width:min(450px,96vw);max-height:92vh;overflow:auto;background:linear-gradient(117deg,#fff9e9,#efe6ce);color:#273f35;border:1px solid #ead2aa;box-shadow:0 12px 64px #16252250;border-radius:12px;padding:19px 24px 23px;scrollbar-width:thin}\n#zx #paper .line{border-bottom:1px solid #b5a88680;margin:0 0 12px;padding-bottom:10px}\n#zx #paper .line span{font-size:12px;letter-spacing:2px;color:#9e4b2d}#zx .line h2{margin:0;font:700 25px/1.45 var(--brush)}\n#zx #paper .close{background:none;color:#705d45;font-size:24px;padding:0 8px}#zx p{margin:9px 0 13px}\n#zx .row{display:flex;flex-wrap:wrap;gap:6px;margin:9px 0}\n#zx #paper .soft{background:#e2dac2;color:#23483f}#zx #paper .soft:hover{background:#d6caab}\n#zx .entry{display:flex;align-items:center;justify-content:space-between;gap:5px;padding:8px 0;border-bottom:1px solid #b6a57b55}\n#zx .entry span:first-child{flex:1}\n#zx small{font-size:.84em;color:#716449;display:block}\n#zx .entry button{padding:5px 10px;font-size:14px}\n#zx .entry .soft{padding:4px 8px}\n#zx blockquote{margin:12px 0;padding:13px 15px;background:#e8dfc7;border-left:3px solid #a9502d;font:600 16px/1.7 var(--brush)}\n#zx h3{margin:18px 0 6px;font:700 17px var(--brush);color:#924026}\n#zx #veil.begin{justify-content:flex-start;background:linear-gradient(90deg,#0d241fed,transparent 61%);padding-left:6%}\n#zx .begin #paper{background:transparent;box-shadow:none;border:0;color:#fffae9;max-width:380px;text-shadow:0 2px 6px #0e201f88}\n#zx .begin #paper .line{border:0}#zx .begin .line h2{font-size:clamp(34px,4vw,60px);letter-spacing:.13em}#zx .begin #paper .line span,#zx .begin small{color:#f4d396}\n#zx .begin p{font:600 17px/1.96 var(--brush);margin-bottom:25px}#zx .begin button{padding:11px 22px}\n#zx .begin .gold{color:#213b34;background:#f8df9f;font-weight:bold}\n#zx .pin{position:fixed;transform:translate(-50%,-100%);background:#193731d9;padding:3px 9px;border-radius:3px;color:#fff2c6;font-size:12px;letter-spacing:1px;white-space:nowrap;border-bottom:2px solid #e8b458}\n#zx .pin:after{content:\"\";position:absolute;top:100%;left:50%;border:5px solid transparent;border-top-color:#e8b458}\n#zx:has(#veil:not([hidden])) :is(#quest,#action,.menu,.pin){display:none}\nbody:has(#veil:not([hidden])) .cs-life .actions,body:has(#veil:not([hidden])) .pad{visibility:hidden}\n#zx:has(.begin:not([hidden])) .hud{display:none}\n@media(max-height:570px),(max-width:820px){#zx{font-size:13px}#zx .menu{top:8px;right:9px;padding:0}#zx .menu button{font-size:12px;padding:4px 8px}#zx .hud{left:9px;top:8px;padding:5px 10px;min-width:160px;font-size:12px}#zx .hud b{font-size:15px}#zx .hud div+div{margin-top:1px}#zx #paper{padding:12px 15px;max-height:96vh;width:min(410px,95vw)}#zx #quest{bottom:auto;left:9px;top:87px;background:#14372bb0;padding:6px 9px;font-size:12px}#zx #quest b{font-size:13px}#zx #action{bottom:9px;padding:8px 13px}#zx #veil{padding:2vw}#zx .begin p{margin:6px 0;font-size:15px}#zx button{min-height:32px}#land .cs-life .actions{right:8px;bottom:54px;max-width:170px}#zx .pin{font-size:11px}#zx #note{top:23%}}\n@media(max-width:540px){#zx .menu{max-width:44vw;flex-wrap:wrap;justify-content:flex-end}#zx .menu button{font-size:12px}#zx #quest{max-width:46vw}#zx #action{bottom:32%}}\n#zx .hud,#zx .begin p{color:#fff7e2;font-family:\"Noto Sans CJK SC\",system-ui,sans-serif}\n#zx .begin p{font-family:var(--brush)}\n#land .cs-life .local-map{left:auto;top:88px;right:22px;pointer-events:none}\n#land .cs-life .direction{display:none!important}\n#zx .begin button{border:1px solid #f3db9744}\n#zx .begin .row button:first-child{margin-left:0}\n#zx #note{top:auto;bottom:19%;box-shadow:0 2px 6px #0004}\n#zx:has(#veil:not([hidden])) #note{bottom:9%;left:30%}\nbody:has(#veil:not([hidden])) .local-map{visibility:hidden}\n#land canvas:not(.local-map){touch-action:none}\n#land>canvas{filter:saturate(.79) contrast(1.03)}\n@media(max-width:820px),(max-height:570px){#land .cs-life .local-map{top:58px;right:12px;width:78px;height:78px}#zx:has(#veil:not([hidden])) #note{left:50%;bottom:4%;width:max-content;max-width:90vw}}\n#land .atlas .jump{display:none!important}\n#zx #status{font-family:inherit}\n#land .cs-life canvas.local-map{top:86px!important;right:22px!important;left:auto!important}\n#zx .begin p{color:#fff7e2!important}\n#land .cs-life .pad{touch-action:none}\n#zx .menu{flex-wrap:wrap}\n"
export async function start(T){


const W=Winter(), $=id=>document.getElementById(id), app=$('app'), key='changsha-zhuxi-P1', sky=location.search.includes('zhuxi')
document.title='竹溪归乡 · 冬日归家 | 长沙府 V1.59.0'
app.innerHTML='<style>'+skin+'</style><div id="land"></div><div id="zx"><div id="pins"></div><div class="hud" id="status"></div><div class="menu" id="tools"></div><button id="quest" data-op=":book"></button><button id="action" data-op=":use"></button><section id="veil"><div id="paper">竹溪归乡　·　正在铺开长沙山水…</div></section><div id="note" hidden></div></div>'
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
 let [x,d]=s.pos,h=z.f.floor(x,d)
 if(h==null||z.f.afloat(x,d))outer:for(let j=1;j<=16;j++)for(let r=0;r<24;r++){
  let a=x+j*.18*Math.sin(r*.262),c=d+j*.18*Math.cos(r*.262),y=z.f.floor(a,c)
  if(y!=null&&!z.f.afloat(a,c)){x=a;d=c;h=y;break outer}
 }
 s.pos=[x,d]
 Object.assign(me(),{player:[x,d,h??z.f.base(x,d)],path:null,ride:null,follow:-1,yaw:Math.PI,bearing:0,pitch:.32,zoom:near('home')?.325:.364,moving:false})
 z.act.reset();sync();z.paint()
}
function sync(){let p=me();p.t=s.t%1440;p.day=s.day;p.paused=false;z.sim.update();draw?.(s,.04);z.draw()}
function progress(){let n=W.qlist.findIndex((a,i)=>!s.goals?.[i]);return n<0?['待春来','守好米缸与柴垛，冬廿八夜读家书']:W.qlist[n]}
function hud(){
 let m=at(),[goal,step]=progress(),prompt=near(m)?name(m):'沿路问询',power=W.energy(s),str=date()+W.time(s.t)+m+prompt+s.cash+goal+power+W.slots(s.bag)+s.ate+W.rice(s)+W.wood(s)
 if(str===lastUI)return;lastUI=str
 $('status').innerHTML='<div><b>'+date()+'</b>'+W.time(s.t)+'</div><div><span style="color:#ffdc94">'+money()+'</span><span>布包 '+W.slots(s.bag)+' / '+s.cap+'</span></div><div><span>精力 '+power+'</span><span class="track"><i style="width:'+power+'%"></i></span></div><div>米 '+W.rice(s)+'　柴 '+W.wood(s)+'<span>'+(s.ate?'已用饭':s.me?.place==='饭盒'?'饭在盒里':s.me?s.ready>s.t?'正在焖饭':'饭在锅里':'未吃饭')+'</span></div>'
 $('quest').innerHTML='<b>'+goal+'</b>'+step
 $('action').textContent='E　'+prompt
}
function refresh(){lastUI='';hud();save()}
function pins(){let p=me().player
 for(let el of $('pins').children){
  let id=el.dataset.id,[x,d]=W.xy(id),dist=W.dist(p,[x,d]);if(dist>22||dist<.95){el.hidden=true;continue}
  let point=T.vec([x,d,(z.f.floor(x,d)??z.f.base(x,d))+.079]).project(z.camera)
  el.hidden=point.z>1||point.z<0||Math.abs(point.x)>.92||Math.abs(point.y)>.82
  if(!el.hidden){el.style.left=((point.x+1)*50)+'%';el.style.top=((1-point.y)*50)+'%'}
 }
}
function startGame(x,resume){
 s=x;s.locker??=[];active=true;land();refresh()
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
 row(hot('西厢家仓',':bag'),b('查看米缸','jar'),b('家事',':family'),soft('邻里求助',':aid'))+
 (s.goals?.[2]?tip('东屯渡集往西行两小时 · 柴每捆 '+W.price(s,'wood')+' 文'+(s.goals?.[4]?'　明日石料 '+W.price(s,'rock')+' 文、冬果 '+W.price(s,'fruit')+' 文':'')):'')+row(b('出门赶路',':map'),soft('陪娘坐坐 · 20分','talk'))+sleepUI(0))
}
function shop(){
 let city=near('city')
 show(city?'太平街 · 商铺':'东屯渡 · 米行','开市 08:00 — 18:00　布包 '+W.slots(s.bag)+' / '+s.cap+
 row(hot('卖山货','bulk'),b('逐件卖',':sell'),soft('保留家用 '+(s.lock?'开':'关'),'lock'))+
 head('备口粮 · 可直接买两人份')+tip('白饭每日 12 文，加菜每日 18 文。柴另备。')+
 ['rice','veg'].map(k=>line(k==='rice'?'只买米':'米和菜',...[2,4,6].map(n=>b(n+' 天','basket '+k+' '+n)))).join('')+
 head('春耕准备')+Object.entries(W.tools).map(([k,[t,c]])=>line(t+' · '+c+' 文',s.tool[k]?'已添置':b('置办','gear '+k))).join('')+
 line('菜种 · 8 文',b('3 份','buy seed 3'),b('12 份','buy seed 12'))+
 (city?line('布庄 · 布包 '+s.cap+' 格',s.tailor?b('取包','claim'):s.cap<32?b('扩包 '+({10:180,16:520,24:1100})[s.cap]+' 文','tailor'):'已满级'):'')+
 row(b('买散货',':buy'),b('一碗饭 · 12文','meal'),city?b('客栈',':inn')+soft('货栈',':locker'):b('去沈家','go manor'),soft('回老宅','go home')))
}
function mapUI(){
 let ids=['home','wood','rock','fruit','town','manor','inn','road','city','field','fish','wild','log']
 let entries=ids.map(k=>{let [dt,de]=W.trip(s,k),price=(s.pos[0]<826)!==(W.xy(k)[0]<826)?' · 船票4文':''
 return line(name(k)+tip(near(k)?'你在这里':dt+'分 · 耗力 '+de+price),near(k)?b('查看',':use'):b(W.time(s.t+dt)+' 抵达','go '+k))})
 show('竹溪行路',row(b('长沙府全图　M',':atlas'),soft('时间安排',':wait'))+tip('沿途快行会消耗时间与精力，点抵达时刻启程。也可在地图中自己走。')+(s.deed?row(soft('西田 · 看旧契四至',':old')):'')+entries.join(''))
}
function panel(id,keep=false){
 let sc=$('paper').scrollTop
 view=id
 switch(id){
 case 'intro':{
  let x=read()
  show('竹溪归乡','<p>第三回落榜那年冬天，父亲走了。<br>走到老院门口，娘还在等我吃饭。</p>'+
 row(x?hot(x.end?'查看家书':'继续 · 冬月'+(14+x.day)+'日',':resume'):'',b(x?'重新开始':'推开院门',x?':restart':':new',x?'':'gold'))+
 row(b('艰难开局',x?':hardcheck':':hard'),b('导入存档',':import'))+tip('WASD 行走　E 互动　B 布包　M 地图')+tip('手机横屏可用摇杆，点「行路」可直接赶集。'),'长沙府　／　冬日归家　　V1.59.0',false);break}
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
 case 'road':show('新桥 · 路口',say('东埠往西，沈家辰时挂工牌。长活要在午前到，晚了还能抄单。')+row(b('去田庄','go manor'),b('卖山货','go town'),soft('回家','go home')));break
 case 'manor':show('沈家田庄',tip('东家出料 · 每日一工 · 08 时开工，长活 11 时前、抄单 16 时前接')+
 (s.job>=0?say('今天的工已经结清了。'):W.tasks.map(([t,m,e,w],i)=>{
  if(i>=5&&i!==5+Math.floor((s.day-1)/5)%3)return ''
  let reason=i>0&&i<4&&s.done[i]?'已交工':i===1&&!s.stone?'先卖石':i===2&&!(s.day>=7||s.done[1]<s.day)?'补墙次日或第七日':i===3&&!(s.done[2]&&s.day>=s.done[2]+4)?'核账后隔三日':''
  return line(t+tip(m+' 分 · 耗力 '+e+' · '+w+' 文'),reason||b('领活',':job'+i))
 }).join(''))+row(b('查旧契','deed'),soft('去米行','go town'),soft('回家','go home'))+(s.choice?say(s.choice===1?'周婶补齐了工钱，答应来年帮忙。':'掌柜许诺提早捎来收粮信。'):''))
 break
 case 'old':show('旧契四至',say('东到沈家西院，西到东屯渡集，北依田埂，南临埠路。')+tip('旧田在集与田庄之间，今冬仍归沈家。')+row(b('到田庄','go manor'),soft('返回',':map')));break
 case 'field':show('冻土 · 三亩荒田',tip('开春后才能翻土。每处清草耗时 15 分、精力 4。')+s.plants.map((n,i)=>line(['东畦','南畦','北畦'][i]+' · 剩 '+n+' 处',n?b('除草','clear '+i):'已清理')).join('')+(s.goals?.[7]?head('立春排种')+say('「东畦向阳，先种那边吧。」')+tip('每亩十二格，先选一块。冬天预排不耗菜种。')+s.plants.map((n,i)=>line(['东畦','南畦','北畦'][i]+(s.plan?.[0]===i?' · 已排 '+s.plan[1]+' 格':''),...[3,6,9,12].filter(q=>q<=st('seed')+num('seed')).map(q=>b(q+' 格','plan '+i+' '+q)))).join(''):'')+row(b('行路',':map')));break
 case 'book':show('家书 · 冬日八事',tip('可交错完成。没有硬期限，冬廿八夜结算。')+W.qlist.map(([t,d],i)=>line((s.goals?.[i]?'✓ ':'○ ')+t+tip(d),s.goals?.[i]?'':soft('前往','go '+['home','home','home','wood','town','manor',s.read?'manor':'home','town'][i]))).join('')+row(b('流水账',':log'),soft('行路',':map')));break
 case 'log':show('母子的账本',tip('生命 100　精力 '+W.energy(s)+'　家中余米 '+W.rice(s)+'　余柴 '+W.wood(s))+(s.advice?say(s.advice):'')+s.days.slice().reverse().map(d=>line('冬'+(d.day+14)+'日　'+d.cash+'文'+tip('米 '+d.rice+'　柴 '+d.wood+'　你'+(d.food?'已吃':'挨饿')+'　娘'+(d.mom?'已吃':'挨饿')))).join('')+head('最近动静')+s.log.slice(0,40).map(x=>line(x)).join(''));break
 case 'wait':show('时辰',tip('对话和菜单期间暂停。熬到凌晨两点会大幅损失精力。')+row(...[15,30,60,120].map(n=>b(n+' 分钟','wait - '+n)),s.t<480?b('等到开门','wait - '+(480-s.t)):'',s.t<1320?b('等到夜里','wait - '+(1320-s.t)):'')+row(b('附近事务',':use'),soft('通宵到天亮','sleep none')));break
 case 'late':show('丑时已至',tip('凌晨两点已过。选择就近留宿，或通宵赶工。')+row(near('home')||near('inn')||near('city')?hot('睡足七小时','sleep long'):hot('就近借宿',':shelter'),soft('通宵','sleep none')),null,false);break
 case 'system':show('冬日归家 · P1',tip('V1.59.0　／　第一年冬十五至廿八')+say('WASD 移动，拖动画面转向，滚轮调距离。E 互动，F 交谈，M 全图，B 布包，P 暂停。出门前记得吃饭，回家后把米柴存进家仓。')+row(b('手动保存',':save'),b('读取手动档',':manual'),soft('今早重来',':morning'),soft('交易前',':before'),soft('前一局',':previous'))+row(b('导出存档',':export'),b('导入存档',':import'),soft('清晨叮嘱 '+(s.hints?'开':'关'),'hint'))+row(b('时辰',':wait'),b('流水账',':log'),soft('标题画面',':title'),soft(sky?'回艺术馆':'原版漫游',':exit'))+tip('自动存档仅保存在当前浏览器。'));break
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
function use(){
 let id=at()
 if(near(id))return panel(id)
 note(z.sim.act());if(me().ride||me().room){let p=me();if(p.ride){s.t=Math.max(s.t,p.ride.land);z.sim.advance(p.ride.land-p.t);s.pos=me().player.slice(0,2)}sync()}
}
function doIt(code,force=false){
 let [op,k,n]=code.split(' ')
 try{
  if(op.startsWith(':')){
   let action=op.slice(1)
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
  let [next,msg]=W.act(s,op,k,n?Number(n):1,force)
  if(['buy','sell','basket','bulk','gear','tailor','job','sleep','go','extend'].includes(op))save('.before')
  s=next
  if(op==='go'||op==='sleep'){land();if(op==='sleep')save('.morning')}
  else sync()
  refresh()
  if(msg)note(msg)
  if(s.end)return panel('end')
  if(s.t>=1560)return panel('late')
  if(op==='go'||op==='sleep'){close();if(op==='go'&&!s.met)return note('娘在门前喊道：「饭给你盖在锅里，别空着肚子走远了。」');if(op==='go'){note(msg+' · 按 E 互动');if(!near(k))note('路不平，请沿路靠近'+name(k))}return}
  if(op==='job'){z.act.start(k==='0'?'cut':'blade');panel('manor');return}
  if(op==='gather'||op==='clear'){close();z.act.start('cut');return}
  if(op==='eat'&&s.day===1)return panel('home')
  if(op==='jar')return panel('bag')
  panel(view||at(),!['meet','eat'].includes(op))
 }catch(err){
  if(err.message.startsWith('精力不够')&&!s.over){confirmOp=code;return show('再撑一阵？','今天还能透支做一次重活，明早少 10 点精力。'+row(hot('坚持完成',':over'),soft('算了',':close')))}
  note(err.message)
 }
}
function tick(dt){
 let p=me(),a=p.player,old=s.pos,dist=W.dist(a,old)
 if((Math.abs(a[0]-923)<2.13&&Math.abs(a[1]-584.95)<1.02&&Math.abs(a[0]-923)>.31&&a[1]>585.7&&old[1]>=585.7)||W.dist(a,[926,576])<1.38){p.player=[...old,z.f.floor(...old)];p.moving=false;dist=0}
 else s.pos=a.slice(0,2)
 if(dist<1.4){s.walk+=dist;if(s.walk>16){s.power=Math.max(0,s.power-1);s.walk-=16}}
 clock+=dt;auto+=dt
 if(clock>=1){let minutes=Math.floor(clock);clock-=minutes;[s]=W.act(s,'wait',null,Math.min(minutes,1560-s.t));if(s.t>=1560)panel('late')}
 p.t=s.t%1440;z.sim.update();draw(s,dt);pins();hud()
 if(auto>5){save();auto=0}
}
window.__ice={places:Object.entries(W.spots).map(([id,[name,x,y]])=>({name,p:[x,y],id:-1,type:1})),link(link){z=link},hold(){return !!view||!active||document.hidden},tick}
try{
 scene=T.scene($('land'),{},'SCENE-002');scene.init();scene.reset();await scene.show({id:'SCENE-002'})
 scene.mode(T.mode);draw=makeYard(T,z,W);land();z.render.setPixelRatio(Math.min(1,window.devicePixelRatio))
 $('tools').innerHTML=b('行路',':map')+b('布包',':bag')+b('家书',':book')+b('时辰',':wait')+b('存档',':system')
 $('pins').innerHTML=Object.keys(W.spots).map(id=>'<span class="pin" data-id="'+id+'">'+name(id)+'</span>').join('')
 $('zx').onclick=e=>{let cmd=e.target.closest('button')?.dataset.op;if(cmd)doIt(cmd);else if(e.target===$('veil')&&active)doIt(':close')}
 window.addEventListener('keydown',e=>{
  if(atlas)return
  let k=e.key.toLowerCase(),a=({m:'atlas',p:'system',e:'use',f:'use',b:'bag',l:'map',q:'book',escape:view?'close':'system'})[k]
  if(view||a){if(k==='tab'||(k==='enter'||k===' ')&&e.target.closest?.('#paper button'))return;e.stopImmediatePropagation();if(a&&!e.repeat){e.preventDefault();if(!view||k==='escape'||active&&!s.end&&s.t<1560&&['l','b','q','p','m'].includes(k))doIt(':'+a)}}
 },true)
 const atlasEl=z.ui.querySelector('.atlas')
 new MutationObserver(()=>{if(atlas&&atlasEl.hidden){atlas=false;$('zx').hidden=false;z.draw()}}).observe(atlasEl,{attributes:true,attributeFilter:['hidden']})
 window.addEventListener('pagehide',()=>save());document.addEventListener('visibilitychange',()=>{save();z.clear();z.draw()})
 panel('intro')
}catch(e){$('paper').textContent='长沙府未能载入 · '+e.message;console.error(e)}
}
