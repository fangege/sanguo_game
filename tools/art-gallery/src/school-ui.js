import * as T from 'three'
import {schoolRun,stamp,stops} from './ferry.js'
export const schoolStage=25
const scenes=[[350,'出门'],[363,'城门'],[380,'文津'],[394,'东渡船'],[401,'换乘'],[409,'西渡船'],[429,'古道'],[450,'书院'],[950,'下学'],[994,'返渡'],[1001,'过洲'],[1009,'归舟'],[1038,'回城'],[1070,'到家']]
export function schoolUI(el,district,ctl,camera,redraw,shadow,resume){
 const run=schoolRun(district)
 const panel=document.createElement('section')
 panel.className='school-panel'
 panel.style.cssText='position:absolute;z-index:5;bottom:clamp(54px,12%,86px);left:50%;transform:translateX(-50%);width:min(94%,478px);border:1px solid #ffffff48;border-radius:12px;padding:8px 11px;background:#103b35ed;color:#fff4d7;font:13px/1.35 system-ui,sans-serif;cursor:auto;box-shadow:0 3px 14px #13241d44;box-sizing:border-box;pointer-events:auto'
 panel.innerHTML='<div style="display:flex;align-items:center;gap:6px"><b style="font:600 13px system-ui;color:#ffeecc;letter-spacing:1px">书生一日</b><time style="color:#ffdc91;font-weight:bold"></time><span style="flex:1;font-size:12px"></span><button>全程</button><button>暂停</button></div><div style="display:flex;gap:8px;align-items:center;margin-top:3px"><input aria-label="书生时刻" type="range" min="350" max="1070" step=".1" style="min-width:0;width:90px;flex:1;margin:0;accent-color:#e4b760"><select aria-label="行程节点">'+scenes.map(([m,s])=>'<option value="'+m+'">'+stamp(m)+' '+s+'</option>').join('')+'</select></div>'
 for(const e of panel.querySelectorAll('button,select'))e.style.cssText='background:#ffffff1a;color:#fff7de;border:1px solid #ffffff49;border-radius:6px;font:12px system-ui;cursor:pointer;padding:4px 7px;min-height:25px;white-space:nowrap'
 for(const opt of panel.querySelectorAll('option'))opt.style.background='#164b40'
 const [overview,toggle]=panel.querySelectorAll('button'),seek=panel.querySelector('input'),select=panel.querySelector('select')
 const time=panel.querySelector('time'),activity=panel.querySelector('span')
 const tags=run.labels.map(([name,pos])=>{
  const label=document.createElement('div')
  label.textContent=name;label.style.cssText='position:absolute;font:600 12px system-ui;transform:translate(-50%,-100%);background:#143932ed;color:#ffe7ab;white-space:nowrap;padding:4px 7px;pointer-events:none;border-radius:6px'
  label.hidden=true;el.append(label);return {label,pos}
 })
 el.append(panel)
 let t=350,all=false,hold=false,lastShadow=null
 const prior=new T.Vector3()
 function center(fresh=false){
  const at=run.update(t,all)
  const focus=all?new T.Vector3(-5.43,.25,6.1):at.p.clone().add(new T.Vector3(0,.026,0))
  const d=camera.position.clone().sub(ctl.target)
  if(all){
   const f=Math.tan(camera.fov*Math.PI/360)
   const range=Math.max(3.2,5.65/camera.aspect)/f
   d.set(0,.967,.254).multiplyScalar(range)
  }else{
   const ramp=T.MathUtils.smoothstep
   const school=ramp(t,440,450)*(1-ramp(t,950,960))
   const wish=new T.Vector3(.157,.194,.294).lerp(new T.Vector3(1,.68,.39),school)
   focus.x-=.155*school;focus.y+=.023*school
   for(const start of [390,405,990,1005])focus.x+=.057*ramp(t,start-1,start+2)*(1-ramp(t,start+6,start+9))
   // Keep the lens on the same side of the rampart as the traveller.
   if(t<362.75||t>1038.35)wish.set(.251,.146,.018)
   else if(t<373||t>1025){
    const outside=ramp(t,364,373)*(1-ramp(t,1025,1036))
    wish.lerpVectors(new T.Vector3(-.498,.112,.021),wish.clone(),outside)
   }
   wish.multiplyScalar(camera.aspect<1?1.27:1)
   if(fresh)d.copy(wish)
   else d.add(wish).sub(prior)
   prior.copy(wish)
  }
  ctl.target.copy(focus);camera.position.copy(focus).add(d)
  if(fresh||!lastShadow||lastShadow.distanceTo(focus)>.64){
   lastShadow=focus.clone();shadow(focus,all?9:1.55)
  }
  ctl.update()
  time.textContent=stamp(t);activity.textContent=at.activity
  seek.value=t;select.value=scenes.filter(([m])=>m<=t).at(-1)[0]
  overview.textContent=all?'跟随':'全程'
  toggle.textContent=t>=1070?'重播':hold?'继续':'暂停'
 }
 function jump(n){hold=true;t=T.MathUtils.clamp(n,350,1070);center(true);redraw()}
 seek.oninput=()=>jump(+seek.value);select.onchange=()=>jump(+select.value)
 overview.onclick=()=>{all=!all;center(true);redraw()}
 toggle.onclick=()=>{if(t>=1070){t=350;hold=false}else hold=!hold;if(!hold)resume();center();redraw()}
 function active(enable,state){
  panel.hidden=!enable;run.root.visible=enable
  for(const {label} of tags)label.hidden=true
  if(!enable)return
  t=state?.t??350;hold=state?.hold??false;all=state?.all??false;center(true)
 }
 function advance(dt){
  if(panel.hidden||hold)return
  const next=stops.find(([m])=>m>t)?.[0]??1070
  const rate=t>=450&&t<950?48:t>=1042?8:t>=388&&t<416||t>=986&&t<1016?.94:1.56
  t=Math.min(next,t+dt*rate)
  if(t>=1070)hold=true
  center()
 }
 function annotate(){
  if(panel.hidden)return
  let right=-100
  for(const {label,pos} of tags.slice().reverse()){
   const p=pos.clone().project(camera),x=(p.x+1)*el.clientWidth/2
   label.hidden=!all||p.z< -1||p.z>1||x<25||x>el.clientWidth-25||x-right<64
   if(label.hidden)continue
   right=x;label.style.left=x+'px';label.style.top=((1-p.y)*el.clientHeight/2-9)+'px'
  }
 }
 active(false)
 return {active,advance,annotate,held:()=>!panel.hidden&&hold,
  pause(value){if(!panel.hidden){hold=value;center()}},refit(){if(!panel.hidden&&all)center()},snapshot:()=>({t,hold,all}),
  destroy(){run.dispose();panel.remove();for(const {label} of tags)label.remove()}}
}
