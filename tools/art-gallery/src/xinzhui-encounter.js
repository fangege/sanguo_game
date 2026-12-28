import * as T from 'three'
import {apparition} from './xinzhui.js'

const lines=[
 '我叫辛追。你从长沙来？快告诉我，湘江起雾的时候，江上还有人唱船歌么？',
 '当年一听见船歌，我就知道船靠岸了。瞧，案上那对耳杯，我还替归人留着。',
 '一只归我，另一只归他。我等了太久，连他临行时说的那句话，都快记不清了。',
 '你回去时，替我到湘江边站一会儿。若听见船歌，便当我也听见了。'
]
const css=`
.mwd .xz-talk,.mwd .xz-dialog{display:none}
.mwd.walking.xz-near:not(.xz-open) .xz-talk{display:flex;position:absolute;bottom:70px;right:14px;gap:9px;background:#123438ed;color:#d9fff0;box-shadow:0 0 14px #80e4df33;border:1px solid #9ad7be}
.mwd .xz-talk:before{content:"◆";font-size:11px;color:#a2ffe5}
.mwd.xz-open .md-tip,.mwd.xz-open .md-inspect,.mwd.xz-open .md-pad{display:none!important}
.mwd.xz-open .xz-dialog{position:absolute;display:block;top:50%;right:4%;transform:translateY(-50%);width:min(44%,450px);max-height:94%;overflow:auto;padding:clamp(14px,2.2cqw,30px);background:linear-gradient(120deg,#102c2df7,#112122f7);border:1px solid #b7d7ae88;box-shadow:0 12px 50px #100c0b75,inset 0 0 0 4px #8acfb00b;color:#f2efd8;border-radius:6px}
.mwd .xz-dialog b{font:600 clamp(20px,3cqw,29px) serif;letter-spacing:.15em;color:#c5f7df}
.mwd .xz-dialog small{margin-left:12px;color:#b8c6b4}
.mwd .xz-dialog p{margin:12px 0 15px;border-top:1px solid #c0c9a940;padding-top:12px;line-height:1.8;font:clamp(15px,1.7cqw,18px)/1.8 serif;min-height:6em}
.mwd .xz-dialog button{color:#d9f6e9;background:#29514c;border:1px solid #74978b;padding:6px 12px;font:inherit}
.mwd .xz-dialog .xz-leave{border-color:transparent;background:none;color:#dbcaa6}
.mwd .xz-dialog button:hover{background:#40655b}
@container(max-width:700px){.mwd .xz-dialog p{font:14px/1.6 serif;margin:6px 0 8px;padding-top:6px;min-height:0}.mwd .xz-dialog button{font-size:12px;padding:4px 7px}.mwd.walking.xz-near:not(.xz-open) .xz-talk{right:6px;bottom:53px}}
@container(max-aspect-ratio:1/1){.mwd.xz-open .xz-dialog{width:92%;top:auto;bottom:3%;transform:none;max-height:45%}}
`
export function encounter(root,scene,redraw,stop,outerLid){
 const lid=new T.Box3().setFromObject(outerLid)
 const spirit=apparition(lid)
 scene.add(spirit.root);spirit.show(0)
 const area=root.querySelector('.md-stage')
 const panel=document.createElement('div')
 panel.innerHTML='<style>'+css+'</style><button class="xz-talk">F　与辛追交谈</button><div class="xz-dialog" role="dialog" aria-label="与辛追交谈"><b>辛追</b><small>灯下幽魂 · 虚构剧情</small><p aria-live="polite"></p><button class="xz-next"></button><button class="xz-leave">告辞</button></div>'
 area.append(panel)
 const ui=q=>panel.querySelector(q),next=ui('.xz-next'),leave=ui('.xz-leave')
 const closeup=new T.PerspectiveCamera(40,1,.05,90)
 closeup.position.copy(spirit.root.position).add(new T.Vector3(-.1,1.49,-1.39))
 closeup.lookAt(spirit.root.position.clone().add(new T.Vector3(0,1.39,0)))
 let line=-1,near=false,amount=0
 function change(i){
  if(i>=lines.length||i<0)i=-1
  if(i===line)return
  stop();line=i
  root.classList.toggle('xz-open',line>=0)
  if(line>=0){
   ui('p').textContent=lines[line]
   next.textContent=['江上还有歌声','那对杯子给谁用？','您可有心愿？','我记下了'][line]
   leave.style.display=line===lines.length-1?'none':''
   next.focus({preventScroll:true})
  }else area.querySelector('canvas').focus({preventScroll:true})
  redraw()
 }
 const open=()=>{if(near)change(0)}
 ui('.xz-talk').onclick=open
 next.onclick=()=>change(line+1);leave.onclick=()=>change(-1)
 function update(pos,dt){
  // The coffin is inaccessible. Measure from its nearest edge to the surrounding walkway.
  const dx=Math.max(lid.min.x-pos.x,0,pos.x-lid.max.x)
  const dz=Math.max(lid.min.z-pos.z,0,pos.z-lid.max.z)
  const visible=Math.hypot(dx,dz)<3.45
  if(near!==visible){near=visible;root.classList.toggle('xz-near',near)}
  const desired=line>=0?1:T.MathUtils.smoothstep(pos.z,-7.85,-5.25)
  amount=dt?T.MathUtils.lerp(amount,desired,1-Math.exp(-dt*6)):desired
  if(line>=0)amount=1
  if(Math.abs(desired-amount)>.01)redraw()
  else amount=desired
  spirit.show(amount)
  return line>=0?closeup:null
 }
 function size(w,h){
  closeup.clearViewOffset()
  const tall=w<=h
  closeup.fov=tall?55:42
  closeup.setViewOffset(w,h,tall?0:w*.225,tall?h*.178:0,w,h)
 }
 function reset(){
  change(-1);near=false;amount=0;spirit.show(0);root.classList.remove('xz-near')
 }
 return {position:spirit.root.position,update,size,reset,open,close(){if(line<0)return false;change(-1);return true},
  get talking(){return line>=0},
  press(e,k){
   if(line<0&&(!near||k!=='f'))return false
   e.preventDefault()
   if(!e.repeat&&['f','enter',' '].includes(k)){
    if(line<0)open()
    else if(e.target===leave&&k!=='f')change(-1)
    else change(line+1)
   }
   return true
  },
  dispose(){spirit.dispose();scene.remove(spirit.root);panel.remove()}}
}
