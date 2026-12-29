const farmKeys='palm axe pick rod bowl porridge greens eggs soup tea box wok ball yam kettle dine'.split(' ')
const farmStyle=document.createElement('style')
farmStyle.textContent=`
#zx{--cell:clamp(34px,min(7.7vw,8.5vh),62px)}
#zx #belt{bottom:9px;gap:3px;background:#1a302be8;padding:4px;border:1px solid #d5ae70;border-radius:9px;box-shadow:0 3px 11px #160c0170}
#zx #belt button{width:var(--cell);height:var(--cell);padding:3px;position:relative;background:linear-gradient(145deg,#eee1bc,#bda074);border-radius:5px;border:1px solid #6f5637;box-shadow:inset 0 0 5px #78501b80}
#zx #belt .gold{background:#ffdf92;outline:2px solid #ffdb7c;transform:translateY(-4px);box-shadow:0 0 10px #ffd47988}
#zx #belt .locked{filter:grayscale(.85);opacity:.54}
#zx #belt small{position:absolute;top:-2px;left:-1px;font:bold 11px Georgia;color:#ffefc3;padding:1px 3px;background:#302219c9;border-radius:4px}
#zx #belt button:hover{border-color:white}
#zx i.sprite{background-image:url("${chestArt}");background-size:500% 500%;display:inline-block;width:100%;height:100%;pointer-events:none;vertical-align:middle;filter:drop-shadow(0 1px 1px #301c0e80)}
#zx i.sprite.farm{background-image:url("${farmArt}");background-size:400% 400%}
#zx #action{bottom:calc(var(--cell) + 27px);touch-action:none;font-size:14px;padding:6px 16px}
#zx #note{bottom:calc(var(--cell) + 67px);pointer-events:none;font-size:14px;width:max-content}
#zx #quest{max-width:min(25vw,calc(48vw - 4.3 * var(--cell) - 25px))}
#zx #swing{position:absolute;right:18px;bottom:15px;width:62px;height:62px;border-radius:50%;border:2px solid #edcd88;background:#20463eeb;padding:9px;touch-action:none;user-select:none;-webkit-touch-callout:none}
#zx #swing:active,#zx #action:active{background:#995338}
#zx:has(#veil:not([hidden])) :is(#belt,#swing),#zx:has(#cinema:not([hidden])) :is(#action,#belt,#swing){display:none}
#land .cs-life .actions [data-cmd=blade],#land .cs-life .actions [data-cmd=cut]{display:none!important}
#land .cs-life .actions{bottom:90px}
@media(max-width:980px){#zx #quest{bottom:auto;left:8px;top:148px;max-width:29vw;font-size:12px;padding:5px 8px}#zx #quest b{font-size:14px}}
@media(max-height:570px),(max-width:820px){#zx #quest{top:100px}}
@media(max-height:500px){#zx #quest{top:100px}#zx #swing{width:52px;height:52px;right:10px;bottom:8px}#land .cs-life .actions{bottom:67px}#zx #action{font-size:12px;padding:4px 11px;min-height:28px}#zx #note{bottom:calc(var(--cell) + 61px);font-size:12px;padding:5px 10px}}
@media(max-width:600px){#zx #swing{bottom:calc(var(--cell) + 26px);right:6px;width:46px;height:46px}#zx #action{max-width:66vw;white-space:normal}#land .cs-life .actions{bottom:calc(var(--cell) + 78px)}}
`
farmStyle.textContent+=`
@media(max-width:520px){
 #zx .menu{max-width:44vw}
 #zx .hud{min-width:0;width:46vw;font-size:11px}
 #zx #quest{top:116px;max-width:44vw}
}
#zx:has(#veil:not([hidden])) #note{max-width:38vw;left:22%;bottom:7%}
@media(max-width:680px){#zx:has(#veil:not([hidden])) #note{max-width:88vw;left:50%;bottom:3%}}
`
app.append(farmStyle)
function sprite(k,cls=''){
 const f=farmKeys.includes(k),i=(f?farmKeys:chestKeys).indexOf(k),n=f?4:5
 return '<i aria-hidden="true" class="sprite '+cls+(f?' farm':'')+'" style="background-position:'+i%n*100/(n-1)+'% '+Math.floor(i/n)*100/(n-1)+'%"></i>'
}
let beltCache='',hold169,armed169
function renderBelt(){
 let sig=s.hand+s.belt+JSON.stringify(s.tool)
 if(sig===beltCache)return
 beltCache=sig
 $('belt').innerHTML=s.belt.map((k,i)=>'<button data-op=":equip '+k+'" aria-pressed="'+(s.hand===k)+'" title="'+W.hands[k].join(' · ')+'" class="'+(s.hand===k?'gold':W.owned(s,k)?'':'locked')+'">'+sprite(k)+'<small>'+(i+1)+'</small></button>').join('')
 $('swing').innerHTML=sprite(s.hand)
}
function select169(k,moving){
 stop169()
 if(!W.owned(s,k))return note('东屯渡集可买'+W.hands[k][0]+' · '+W.tools[k][1]+' 文')
 if(moving){
  let i=s.belt.indexOf(k),j=(i+7)%8
  ;[s.belt[i],s.belt[j]]=[s.belt[j],s.belt[i]]
 }else{s.hand=k;armed169=null;close();if(!direct169())note(W.hands[k].join(' · '))}
 refresh();z.draw()
 if(moving)panel(view,true)
}
const aim169=()=>W.targets(s,me().yaw)
function hint169(a){
 if(!a){
  const k=at()
  if(k==='field'&&!s.plants.some(Boolean))return '三亩已清理'
  if(W.nodes[k]&&!W.left(s,k)&&!(k==='wood'&&Object.keys(s.used).some(i=>i.startsWith('trunk')&&s.used[i]>s.day)))return '此处已采完'
  return W.hands[s.hand].join(' · ')+'　靠近目标'
 }
 if(!a.ready)return '今日已打水'
 if(!a.match&&!W.owned(s,a.tool))return '东屯渡集 · '+W.hands[a.tool][0]+' '+W.tools[a.tool][1]+' 文'
 if(!a.match)return '切换 '+(s.belt.indexOf(a.tool)+1)+' '+W.hands[a.tool][0]+' · '+a.label
 return W.hands[s.hand][0]+' · '+a.label
}
function free169(){return active&&!showing&&!atlas&&!inside&&!view&&!busy&&!me().ride&&!trip&&!s.end&&!document.hidden}
function swing169(repeat=false){
 if(!free169())return
 let a=aim169(),id=({field:'clear',well:'water',trunk:'log',twig:'wood'})[a?.id]||a?.id
 if(!a?.match||!a.ready){
  stop169();if(repeat)return
  note(hint169(a));id=({knife:'wood',axe:'wood',pick:'rock',saw:'log',hoe:'clear',rod:'fish'})[s.hand]||'wild'
  a=null
 }
 let result
 if(a){
  const token=[s.day,s.power,a.id,a.j,s.hand].join('/')
  try{result=W.act(s,'strike',me().yaw,1,armed169?.token===token&&performance.now()<armed169.until)}
  catch(e){
   stop169()
   if(!s.over&&e.message.startsWith('精力不够')){
    armed169={token,until:performance.now()+4000}
    return note('精力不足 · 再按一次透支，明早 −10')
   }
   return note(e.message)
  }
  armed169=null;me().yaw=Math.atan2(a.p[0]-s.pos[0],a.p[1]-s.pos[1])
 }
 const len=!a?320:({wood:870,rock:640,fish:1450,log:890})[id]||460
 z.clear();me().moving=false
 busy=z.stroke={hand:true,id,t:performance.now(),len,a}
 setTimeout(()=>{
  let hit=busy;busy=z.stroke=null
  if(result){s=result[0];sync();refresh();note(result[1]);if(s.t>=1560){stop169();panel('late')}}
  if(hold169&&hit.a)swing169(true)
 },len)
 z.draw()
}
function stop169(){clearTimeout(hold169?.timer);hold169=null}
function bind169(){
 function start(e){
  if(e.button||!free169()||hold169||e.currentTarget===$('action')&&!direct169())return
  const scene=e.currentTarget===z.render.domElement
  if(!scene){e.preventDefault();e.currentTarget.setPointerCapture(e.pointerId)}
  hold169={id:e.pointerId,x:e.clientX,y:e.clientY,scene}
  if(scene)hold169.timer=setTimeout(()=>{if(hold169){hold169.started=true;swing169()}},245)
  else swing169()
 }
 for(let el of [z.render.domElement,$('swing'),$('action')])el.addEventListener('pointerdown',start)
 window.addEventListener('pointermove',e=>{
  if(hold169?.scene&&e.pointerId===hold169.id&&Math.hypot(e.clientX-hold169.x,e.clientY-hold169.y)>7)stop169()
 },true)
 window.addEventListener('pointerup',e=>{
  if(hold169?.id!==e.pointerId)return
  const tap=hold169.scene&&!hold169.started
  stop169();if(tap)swing169()
 },true)
 window.addEventListener('pointercancel',stop169)
 window.addEventListener('blur',stop169)
 document.addEventListener('visibilitychange',stop169)
}
function direct169(){
 if(trip||me().ride)return false
 if(near('home')&&(!s.met||station()&&station()[1]!=='well'))return false
 let m=at()
 return !!aim169()||near(m)&&(W.nodes[m]||m==='field')
}
