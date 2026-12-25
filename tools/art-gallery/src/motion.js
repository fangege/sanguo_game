import {ref,onUnmounted} from 'vue'

// Each panel has its own mixer. Linked panels follow one normalized clock,
// even when a spear thrust and a cavalry charge have different durations.
export function useMotion(panes,views){
 const linked=ref(false)
 let frame=0,previous=0,frames=0,since=0
 const open=()=>panes.filter(p=>p.ready&&p.motion)
 const group=p=>linked.value?open():[p]
 function paint(p){
  const m=p.motion
  views.get(p.id)?.sample(m.clip,m.progress)
 }
 function wake(){
  if(!frame&&open().some(p=>p.motion.playing))frame=requestAnimationFrame(tick)
 }
 function tick(now){
  frame=0
  const dt=previous&&!document.hidden?(now-previous)/1000:0
  previous=now
  const players=open().filter(p=>p.motion.playing)
  if(!players.length){previous=0;return}
  if(!since)since=now
  frames++
  const fps=now-since>=750?Math.round(1000*frames/(now-since)):null
  if(fps!=null){frames=0;since=now}
  for(const p of players){
   const m=p.motion,clock=linked.value?players[0].motion:m
   if(m!==clock){m.progress=clock.progress;m.playing=clock.playing}
   else{
    m.progress+=dt*m.speed/m.clips[m.clip].duration
    if(m.progress>=1){
     if(m.loop)m.progress%=1
     else{m.progress=1;m.playing=false}
    }
   }
   if(fps!=null)m.fps=fps
   paint(p)
  }
  wake()
  if(!frame)previous=0
 }
 function control(p,key,value){
  if(!p.motion)return
  const a=p.motion
  if(key==='sync'){
   linked.value=!linked.value
   if(!linked.value)return
  }
  const index=key==='clip'?Number(value):a.clip
  const clipName=a.clips[index].name
  const play=key==='play'?!a.playing:key==='seek'?false:key==='clip'?true:a.playing
  const progress=key==='seek'?Number(value)/1000:key==='clip'||(key==='play'&&a.progress>=1)?0:a.progress
  for(const q of group(p)){
   const m=q.motion
   if(key==='clip'||key==='sync'){
    const other=m.clips.findIndex(c=>c.name===clipName)
    if(other>=0)m.clip=other
    else if(index<5&&index<m.clips.length)m.clip=index
   }
   m.speed=key==='rate'?Number(value):a.speed
   m.loop=key==='loop'?value:a.loop
   m.playing=play;m.progress=progress;m.fps=null
   paint(q)
  }
  previous=0;since=0;frames=0;wake()
 }
 function attach(p,v,saved){
  const clips=v.clips()
  if(!clips.length){p.motion=null;linked.value=false;return}
  p.motion={clip:0,progress:0,speed:1,loop:true,playing:true,...saved,clips,fps:null}
  const partner=open().find(q=>q!==p)
  if(linked.value&&partner){
   linked.value=false;control(partner,'sync')
  }else{paint(p);wake()}
 }
 function detach(p){
  p.motion=null
  if(!open().length)linked.value=false
 }
 function visibility(){previous=0;frames=0;since=0}
 document.addEventListener('visibilitychange',visibility)
 onUnmounted(()=>{cancelAnimationFrame(frame);document.removeEventListener('visibilitychange',visibility)})
 return {linked,control,attach,detach}
}
