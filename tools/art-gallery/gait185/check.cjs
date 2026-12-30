const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8').split('</script><script>')[1].split('</script>')[0]
new Function(code)
global.window={};global.document={createElement:()=>({style:{}})};global.location={search:'',hash:''}
const {ot,z6,u1,stride185}=new Function(code.slice(code.indexOf('function Im('),code.indexOf('var Dw='))+';const k2=.08182,L2=.08312;return {ot,z6,u1,stride185}')()
assert(code.includes('stride185(w,G,A,e,dt185,T.visible||window.__ice.skipStride())'))
const rig=ot(),old=ot(),ctrl=z6(),s={follow:-1,player:[0,0]},rate=.08312/.03
let slope=0
const floor={floor:(x,z)=>z*.08312*slope}
const pt=(actor,side,x,y,z)=>actor.bones['Foot'+side].localToWorld(new u1(x,y,z)).divideScalar(.03)
function step(v,dt,yaw=0,skip=false){
 const p=rig.root.position
 s.moving=v>0
 p.z+=Math.cos(yaw)*v*dt*.08312;p.x+=Math.sin(yaw)*v*dt*.08182
 p.y=p.z*slope
 s.player=[p.x/.08182,p.z/.08312,p.y]
 rig.root.rotation.y=yaw
 ctrl.advance(dt,!!v,v>4)
 stride185(rig,s,ctrl.a,floor,dt,skip)
 old.root.position.copy(p);old.root.rotation.y=yaw
 old.pose(ctrl.a.phase,s.moving,ctrl.a.clock,ctrl.a)
 for(let w of [rig,old])w.root.updateMatrixWorld(true)
}
if(require.main!==module){module.exports={rig,old,step,pt,u1};return}
function trial(v,hz,grade=0,curve=0){
 let locks=0,max=0,before=0,samples=0,lo=2,hi=0,under=0,err=0
 slope=grade;rig.stride=null;rig.root.position.set(0,0,0)
 step(0,1/hz)
 const prev={}
 for(let i=0;i<hz*4;i++){
  let dt=1/hz
  step(v,dt,i*curve/hz)
  const g=rig.stride
  lo=Math.min(lo,rig.bones.Hip.position.y);hi=Math.max(hi,rig.bones.Hip.position.y)
  for(const leg of g.legs){
   const id=leg.side
   const prevFoot=prev[id]
   const z=leg.last.roll>0?.188:-.064
   const at=pt(rig,id,0,-.1,z)
   const actual=pt(rig,id,0,0,0).sub(rig.root.position.clone().divideScalar(.03)).applyQuaternion(rig.root.quaternion.clone().invert())
   err=Math.max(err,actual.distanceTo(leg.goal))
   under=Math.min(under,at.y-at.z*grade)
   if(leg.lock&&prevFoot?.lock===leg.lock){
    locks++
    const then=z>0?prevFoot.toe:prevFoot.heel
    max=Math.max(max,at.distanceTo(then))
   }
   const past=pt(old,id,0,-.1,.06)
   if(i>hz&&prevFoot&&past.y<.045&&prevFoot.past.y<.045&&!grade&&!curve){
     before+=Math.abs(past.z-prevFoot.past.z);samples++
   }
   prev[id]={lock:leg.lock,heel:pt(rig,id,0,-.1,-.064),toe:pt(rig,id,0,-.1,.188),past}
  }
 }
 console.log({v,hz,grade,curve,locks,drift:+max.toFixed(6),before:+(before/(samples||1)).toFixed(4),lo:+lo.toFixed(3),hi:+hi.toFixed(3),under:+under.toFixed(4),err:+err.toFixed(4)})
 assert(locks>0&&max<.001&&lo>.54&&hi<.86&&err<.005)
}
for(const hz of [30,60,120])for(const v of [1.27,2.9,3.26,6.5])trial(v,hz)
for(const grade of [-.2,.2])trial(6.5,60,grade)
trial(6.5,60,0,1.2)
const cycle=rig.stride.cycle
for(let i=0;i<30;i++)step(0,1/60)
assert.equal(rig.stride.cycle,cycle)
assert(!rig.stride.legs.some(l=>l.lock))
assert(Math.abs(pt(rig,1,0,-.1,0).y)<.012)
for(let i=0;i<50;i++)step(i%2?3:6.5,1/60,i>25?Math.PI:0)
const at=rig.stride.cycle
step(0,0,Math.PI)
assert.equal(rig.stride.cycle,at)
rig.root.position.z+=1;step(0,1/60)
assert.equal(rig.stride.cycle,0)
step(0,1/60,0,true);assert(!rig.stride)
ctrl.start('jump');step(6.5,1/60);assert(!rig.stride)
console.log('PASS stops, turning, redraw, teleport, interaction and jump')
// Use the shipped movement integrator against a bounded synthetic floor.
const from=(head,tail)=>{const i=code.indexOf(head);assert(i>=0);const j=code.indexOf(tail,i);assert(j>i);return code.slice(i,j)}
const move=new Function('C',from('function w(Y,o1,f1,h1){let z=Math.max(1,Math.ceil(Math.hypot(o1,f1)/.042))','let b=new Map,S=new Map')+';return w')((x,z)=>z<1?0:undefined)
const sim={player:[0,0,0],follow:-1,bearing:0,phase:0,t:600}
const walk=new Function('r','n','i','K6','V5','q1',from('function p(_,C,w,b){if(r.follow>=0||r.ride)return','function x(_,C=!1){if(r.ride')+';return p')(sim,{move},{at:()=>null},()=>false,[],(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]))
ctrl.reset()
rig.stride=null
let wall
for(let j=0;j<65;j++){
 walk(1/60,0,1,true)
 rig.root.position.set(.08182*sim.player[0],0,.08312*sim.player[1])
 rig.root.rotation.y=sim.yaw
 ctrl.advance(1/60,sim.moving,true)
 stride185(rig,sim,ctrl.a,floor,1/60)
 if(j===11)wall=rig.stride.cycle
 if(j>11)assert.equal(rig.stride.cycle,wall)
}
assert(wall>0&&sim.player[1]>.95&&sim.player[1]<1&&!sim.moving&&!rig.stride.legs.some(leg=>leg.lock))
console.log('PASS wall, blocked input and idle')
