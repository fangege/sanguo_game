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
  set(0)
 }
 toggle('sky',v.weather)
 toggle('period',v.period)
 toggle('poses',v.mode)
 el('iso').onclick=()=>{v.contour();el('iso').setAttribute('aria-pressed',cam.isolines)}
 el('play').onclick=()=>{v.pause();el('play').textContent=cam.paused?'播放':'暂停'}
 el('rotate').onclick=()=>el('rotate').setAttribute('aria-pressed',v.spin())
 el('reset').onclick=()=>{if(el('rotate').getAttribute('aria-pressed')==='true')el('rotate').click();v.look(0)}
 addEventListener('keydown',e=>{if(e.key.toLowerCase()==='h')document.body.classList.toggle('hidden')})
 document.body.classList.add('ready')
}
start().catch(e=>{el('status').textContent='场景加载失败，请用支持 WebGL 2 的新版浏览器打开。';console.error(e)})
