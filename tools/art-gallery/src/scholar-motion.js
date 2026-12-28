import {MathUtils as M} from 'three'
const {sin,cos,PI,max,min}=Math,step=M.smoothstep,blend=M.lerp
export const clips=[
 {name:'待机',duration:4},{name:'行走',duration:.88},{name:'奔跑',duration:.59},
 {name:'跳跃',duration:.88},{name:'持刀',duration:4},{name:'挥砍',duration:.83}
]
export function sampleScholar(actor,i,f){
 const walk=i===1||i===2
 actor.pose(f*PI*2,walk,4*f,{run:i===2,jump:i===3?f:0,draw:+(i>=4),cut:i===5?f:0})
}
// Independent of the town calendar and save slots. A held key never replays an impulse.
export function actions(){
 const a={jump:0,cut:0,armed:false,draw:0,run:false,phase:0,clock:0,move:0,pace:0}
 function reset(){
  Object.assign(a,{jump:0,cut:0,armed:false,draw:0,run:false,move:0,pace:0})
 }
 function start(k){
  if(a.jump||a.cut)return
  if(k==='jump')a.jump=.001
  if(k==='blade')a.armed=!a.armed
  if(k==='cut'){a.armed=true;a.cut=.001}
 }
 function advance(dt,walk,run){
  a.clock+=dt
  for(const [key,i] of [['jump',3],['cut',5]]){
   if(a[key])a[key]+=dt/clips[i].duration
   if(a[key]>=1)a[key]=0
  }
  a.move=M.damp(a.move,+walk,23,dt);a.pace=M.damp(a.pace,+(walk&&run),13,dt)
  if(!walk&&a.move<.01)a.move=0
  a.run=walk&&run
  a.phase+=dt*2*PI*blend(1/clips[1].duration,1/clips[2].duration,a.pace)*a.move
  a.draw=M.clamp(a.draw+dt*(a.armed?6:-5),0,1)
  return a
 }
 return {a,reset,start,advance,get busy(){return !!(a.jump||a.cut||a.draw!==+a.armed||a.move)}}
}
export const actionKey=k=>({' ':'jump',j:'cut',k:'blade'})[k]
export function animateScholar(b,phase,walk,t,{run=false,pace=+run,move=+walk,jump=0,draw=0,cut=0}){
 const breath=sin(t*PI*.5),gait=sin(phase),roll=cos(phase)
 const flight=M.clamp((jump-.145)/.685,0,1),air=4*flight*(1-flight)
 const load=step(jump,0,.12)-step(jump,.12,.225)+.85*(step(jump,.75,.86)-step(jump,.86,1))
 const wind=step(cut,0,.31)-step(cut,.31,.56)
 const slash=step(cut,.31,.59)-step(cut,.63,1)
 const swing=wind+slash,hold=step(draw,0,1),walkMix=move*(1-air)
 const lift=pace*walkMix,twist=.155*gait*walkMix-.61*wind+.72*slash
 const bow=.03+.013*breath+.205*lift+.32*load+.11*air+.23*slash
 b.Root.position.y=.56*air
 b.Hip.rotation.y=-.095*gait*walkMix-.12*wind+.14*slash
 b.Spine.rotation.set(bow*.51,twist*.42,.026*roll*walkMix)
 b.Chest.rotation.set(bow*.49,twist*.58,-.06*wind+.04*slash)
 b.Neck.rotation.set(-bow*.38,-twist*.24,0)
 b.Head.rotation.set(-bow*.38+.018*breath,-twist*.47+.087*breath*(1-move),.017*breath)
 b.Pack.rotation.set(-.024*breath+.046*walkMix*sin(phase*2-.45),-.032*gait*walkMix,0)
 b.Sash.rotation.set(-.12-.33*air-.22*lift-.13*walkMix*cos(phase*2),0,.077*breath+.16*walkMix*roll-.32*slash)
 b.Knot.rotation.x=.021*breath+.052*walkMix*roll
 let clearance=Infinity
 for(const s of [-1,1]){
  const front=s*gait*walkMix,back=max(0,s*roll)**2*walkMix
  const flex=.09+(.7+.59*pace)*back+.994*load+(.95+.22*s)*air+.17*swing
  const hip=-(.41+.22*pace)*front-flex*.47-air*(.26-.49*s)+.12*s*swing
  const toe=back*(.32+.34*pace)+air*.32
  b['Thigh'+s].rotation.set(hip,.042*s,s*(.025+swing*.087))
  b['Calf'+s].rotation.x=flex
  b['Foot'+s].rotation.set(toe-hip-flex,.042*s,0)
  b['Toe'+s].rotation.x=-toe*.42
  // Cancel the supporting leg's change of length at heel strike.
  clearance=min(clearance,.74-.381*cos(hip)-.359*cos(hip+flex)-.023*(sin(hip)-sin(hip+flex))-.164*sin(toe))
  b['Hem'+s].rotation.set(hip*.92-.043*back,s*.045,s*(.03+.086*swing))
  b['Tie'+s].rotation.set(.08+.05*breath+.27*move+.16*lift+.16*air+.12*s*front,0,s*.094*roll*walkMix-.35*slash)
  const armed=s===-1?hold:0
  b['Clavicle'+s].rotation.set(0,.046*front,s*(.028*breath+.15*air+.12*wind*armed))
  let arm=(.33+.36*pace)*front+.21*lift-.046-air*.68
  let fore=-.16-.79*lift-.09*front-.035*breath-.43*air
  let spread=s*(.11+.51*air+.055*move)
  if(s<0){
   arm=blend(arm,-.22+.16*front-1.6*wind-.66*slash,armed)
   fore=blend(fore,-.68-.26*wind+.5*slash,armed)
   spread=blend(spread,-.26-.47*wind+.2*slash,armed)
  }else{
   arm+=.52*slash-.67*wind;fore-=.35*hold;spread+=.42*slash
  }
  b['Arm'+s].rotation.set(arm,armed*(-.19-.26*wind+.36*slash),spread,'YXZ')
  b['Forearm'+s].rotation.x=fore
  b['Palm'+s].rotation.set(armed*(-.41-.98*wind+1.12*slash-arm-fore-bow),armed*(.16+.42*slash),-.08*front,'YXZ')
  b['Fingers'+s].rotation.z=-s*(.12*armed+.045*move)
 }
 b.Hip.position.set(.022*walkMix*roll,.846-clearance+.058*lift*roll*roll,0)
 b.Blade.scale.setScalar(max(.0001,hold))
 b.Tassel.rotation.set(.38*hold+.21*lift+.84*wind-.56*slash,0,.18*breath+.39*slash)
}
