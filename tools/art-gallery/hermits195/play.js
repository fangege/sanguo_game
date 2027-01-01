let room195=null
const names195=(q,j)=>[q.who,q.hut,q.cave][j]
function nearby195(){
 if(!active||showing||me().ride||trip)return null
 for(const [i,q] of W.tales195.entries())for(let j=0;j<3;j++)
  if(W.site195(s,i,j))return {i,j,q,title:names195(q,j)}
}
function seek195(i,j){
 const q=W.tales195[i],p=q.sites[j]
 if(W.site195(s,i,j))return enter195(i,j)
 if(W.dist(s.pos,p)>62)return note('先到'+name(q.base)+'附近，再循迹前往。')
 const path=routes.plan(s,'wild',p)
 if(!path||W.dist(path.at(1).p,p)>.72)return note('山路受阻，请靠近'+name(q.base)+'再试。')
 cancelWalk();trip=me().path=path;path.hidden195=names195(q,j);me().travel=0;goalKey='';close()
 note('前往'+path.hidden195+' · 按 E 停步')
}
function journal195(){
 const list=W.tales195.map((q,i)=>{
  const h=W.state195(s,i),j=h.seal||!h.met&&!h.paper?0:h.paper?2:1,far=W.dist(s.pos,q.sites[j])>62
  const label=h.paid?'已归还'+q.keepsake:h.seal?'送还'+q.keepsake:h.paper?'寻访'+q.cave:h.met?'调查'+q.hut:'拜访'+q.who
  return head(q.name+'　·　'+q.area)+tip(h.paid?q.ending:h.paper?q.phrase:h.met?q.request:'从'+name(q.base)+'出发，寻访山野隐士。')+
   line(label+tip((h.paid?'已习得 · ':'酬谢 60 文 · ')+q.reward),far?soft('先到'+name(q.base),':walk-'+q.base):hot(h.paid?'再访':W.site195(s,i,j)?'互动':'循迹',':trail195 '+i+' '+j))+
   (far?'':row(...[0,1,2].filter(t=>t!==j&&(t!==2||h.paper)).map(t=>soft(names195(q,t),':trail195 '+i+' '+t))))
 }).join('')
 show('山中故人　'+W.tales195.filter((_,i)=>W.done195(s,i)).length+' / 3',row(soft('山野寻珍',':hunt194'),soft('行路',':map'))+list)
}
function enter195(i,j){
 const q=W.tales195[i],h=W.state195(s,i)
 if(room195||!W.site195(s,i,j)||me().ride)return
 stop169();cancelWalk();goalKey=''
 if(nightGate())return
 if(!j){
  view='elder195'
  show(q.who,say(h.paid?q.ending:h.seal?'你竟寻回了'+q.keepsake+'！可否交给我看看？':h.paper?'旧记上写的正是开锁次序。去'+q.cave+'找找吧。':q.request)+
   tip(q.name+' · '+(h.paid?'已得酬谢':'酬谢 60 文')+' · '+q.reward)+row(h.paid?'':!h.met||h.seal?hot(h.seal?'交还'+q.keepsake:'应下此事',':vow195 '+i):'',h.met&&!h.seal?b('循迹前往',':trail195 '+i+' '+(h.paper?2:1)):'',soft('山中故人',':tales195')))
  return
 }
 const a=space195(i,j),layer=document.createElement('section'),keys=new Set()
 let puzzle=false,input='',frame=0,last=0,txt='',prev='',until=0
 const style='<style>#inner195{position:fixed;inset:0;z-index:2000;color:#ffefcf;touch-action:none;user-select:none;pointer-events:auto;font:15px/1.6 system-ui;background:radial-gradient(ellipse at center,transparent 54%,#050b12b8)}#inner195 header,#inner195 footer{position:absolute;left:3%;right:3%;display:flex;align-items:center;justify-content:space-between;gap:12px}#inner195 header{top:3%}#inner195 footer{bottom:4%;align-items:flex-end}#inner195 b{font:600 clamp(17px,2.4vw,25px) serif;letter-spacing:.13em;text-shadow:0 2px 6px black}#inner195 small{display:block;color:#ffdb97;text-shadow:1px 2px 4px #000}#inner195 button{cursor:pointer;touch-action:none;background:#142e2cec;color:#ffefc9;border:1px solid #bd995f;border-radius:6px;min-height:42px;padding:8px 14px;font:inherit}#inner195 button:active{background:#86562b}#inner195 .pad195{display:grid;grid-template-columns:repeat(3,43px);gap:3px}#inner195 .msg195{position:absolute;left:50%;bottom:4%;transform:translateX(-50%);width:min(43%,480px);padding:9px 13px;background:#102121de;border-top:1px solid #b89a56;text-align:center;border-radius:5px}#lock195{position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);padding:22px;border:2px solid #bf9c5e;border-radius:9px;background:#0d2525f5;text-align:center;width:min(78vw,395px)}#lock195 button{margin:4px}#lock195 strong{display:block;font:24px serif;letter-spacing:.3em;color:#ffdf92;margin:16px auto}#inner195 button[data-k=use]{background:#e2bf7e;color:#292012;font-weight:600}@media(max-height:500px){#inner195{font-size:13px}#inner195 .msg195{width:37%}}</style>'
 const btn=(k,v)=>'<button data-k="'+k+'">'+v+'</button>'
 layer.id='inner195';layer.innerHTML=style+'<header><div><b>'+names195(q,j)+'</b><small>'+q.name+'　/　'+q.area+'</small></div>'+btn('out','离开　Esc')+'</header><footer><div class="pad195"><span></span>'+btn('w','↑')+'<span></span>'+btn('a','←')+btn('s','↓')+btn('d','→')+'</div><div class="msg195"></div>'+btn('use','E 互动')+'</footer><div id="lock195" hidden></div>'
 const lock=layer.querySelector('#lock195'),msg=layer.querySelector('.msg195'),action=layer.querySelector('[data-k=use]')
 const real=z.render.render,oldUI=z.ui.style.visibility
 function leave(){
  if(!room195)return
  room195=null;cancelAnimationFrame(frame);z.render.render=real
  layer.remove();a.dispose();z.ui.style.visibility=oldUI;$('zx').hidden=false
  view='';z.clear();land();refresh();nightGate()
 }
 function tell(v){txt=v;until=performance.now()+5300;msg.textContent=v}
 function dial(hint='依照旧记，按顺序触碰三个图案。'){
  puzzle=true;keys.clear();lock.hidden=false
  lock.innerHTML='<b>三纹石锁</b><p>'+q.phrase+'</p><strong>'+input.padEnd(3,'◇')+'</strong><small>'+hint+'</small>'+['松','月','泉'].map(c=>btn(c,c)).join('')+btn('cancel','放下')
 }
 function act(k){
  if(k==='out')return leave()
  if(puzzle&&k==='cancel'){input='';puzzle=false;lock.hidden=true;return}
  const p=a.focus()
  if(!p)return tell('靠近发光的物件，按 E 查看。')
  if(puzzle){
   if(!['松','泉','月'].includes(k))return
   input+=k
   if(input.length<3)return dial()
  }else if(k!=='use')return
  if(p.kind==='leave')return leave()
  if(W.state195(s,i)[p.kind])return tell(p.kind==='paper'?q.phrase:'此处已经查看过了。')
  if(p.kind==='seal'&&W.state195(s,i).paper&&!puzzle)return dial()
  try{
   const [next,m]=W.act(s,'find195',i+'/'+p.kind+'/'+input)
   s=next;save();tell(m);input='';puzzle=false;lock.hidden=true
  }catch(e){input='';if(puzzle)dial(e.message);else tell(e.message)}
 }
 function loop(t){
  if(!room195)return
  const dt=Math.max(0,Math.min(.055,(t-last)*.001));last=t
  const x=+keys.has('d')-keys.has('a'),d=+keys.has('s')-keys.has('w'),speed=dt*3.1/(Math.hypot(x,d)||1)
  const moved=!puzzle&&a.step(x*speed,d*speed)
  a.paint(t*.001,!!moved)
  const p=a.focus(),v=p?'E　'+p.name:'E　查看'
  if(v!==prev){action.textContent=v;prev=v}
  const hint=t<until?txt:'WASD 移动 · 走近亮光按 E'
  if(msg.textContent!==hint)msg.textContent=hint
  frame=requestAnimationFrame(loop)
 }
 layer.onpointerdown=e=>{
  const btn=e.target.closest('button'),k=btn?.dataset.k
  if(!puzzle&&k&&k.length===1&&'wasd'.includes(k)){
   btn.setPointerCapture(e.pointerId);keys.add(k)
  }
 }
 layer.onpointerup=layer.onpointercancel=layer.onlostpointercapture=e=>keys.delete(e.target.dataset.k)
 layer.onclick=e=>{const k=e.target.closest('button')?.dataset.k;if(k)act(k)}
 function key(e){
  const k=e.key.toLowerCase(),down=e.type==='keydown'
  if(!down){keys.delete(k);return}
  if(e.repeat)return
  if(k==='escape')return act(puzzle?'cancel':'out')
  if(k==='e'||k==='f')return act('use')
  if(puzzle&&['1','2','3'].includes(k))return act(['松','月','泉'][+k-1])
  if(!puzzle&&'wasd'.includes(k))keys.add(k)
 }
 room195={a,keys,key,act,leave}
 view='room195';z.clear();save();$('veil').hidden=true;$('zx').hidden=true;z.ui.style.visibility='hidden'
 document.body.append(layer)
 z.render.render=function(world,camera){if(world===a.scene)return real.call(this,world,camera)}
 try{loop(performance.now())}catch(e){leave();throw e}
}
for(const type of ['keydown','keyup'])window.addEventListener(type,e=>{
 if(!room195)return
 e.preventDefault();e.stopImmediatePropagation();room195.key(e)
},true)
window.addEventListener('blur',()=>room195?.keys.clear())
