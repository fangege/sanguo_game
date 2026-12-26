import {valleyViewer} from '../../src/valley.js'
const el=id=>document.getElementById(id)
async function start(){
 const cam={},v=valleyViewer(el('land'),cam,'SCENE-002')
 v.init()
 v.reset()
 await v.show({id:'SCENE-002'})
 function toggle(group,action){
  const buttons=[...el(group).children]
  const set=i=>buttons.forEach((b,j)=>b.setAttribute('aria-pressed',i===j))
  buttons.forEach((b,i)=>b.onclick=()=>{set(i);action(i)})
  set(0);return set
 }
 toggle('sky',v.weather)
 const era=toggle('period',i=>{if(el('visit').value!=='0'){el('visit').value='0';pose(0);v.mode(0)}v.period(i)})
 const pose=toggle('poses',i=>{el('visit').value='0';v.mode(i)})
 el('visit').onchange=()=>{const i=+el('visit').value;pose(i);if(i)era(0);v.mode(i)}
 el('iso').onclick=()=>{v.contour();el('iso').setAttribute('aria-pressed',cam.isolines)}
 el('play').onclick=()=>{v.pause();el('play').textContent=cam.paused?'播放':'暂停'}
 el('rotate').onclick=()=>el('rotate').setAttribute('aria-pressed',v.spin())
 el('reset').onclick=()=>{if(el('rotate').getAttribute('aria-pressed')==='true')el('rotate').click();v.look(0)}
 addEventListener('keydown',e=>{if(e.key.toLowerCase()==='h')document.body.classList.toggle('hidden')})
 document.body.classList.add('ready')
}
start().catch(e=>{el('status').textContent='场景加载失败，请用支持 WebGL 2 的新版浏览器打开。';console.error(e)})
