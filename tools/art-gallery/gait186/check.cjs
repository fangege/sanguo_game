const fs=require('node:fs'),assert=require('node:assert/strict')
const html=fs.readFileSync(process.argv[2],'utf8')
const code=html.includes('</script><script>')?html.split('</script><script>')[1].split('</script>')[0]:html
new Function(code)
global.window={};global.document={createElement:()=>({style:{}})};global.location={search:'',hash:''}
const slice=(a,b)=>{let i=code.indexOf(a),j=code.indexOf(b,i);assert(i>=0&&j>i);return code.slice(i,j)}
const {G6,u1,folk186,sample186}=new Function(slice('function Im(','var Dw=')+';const k2=.08182,L2=.08312,q1=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);'+slice('function Lp(','function Fp(')+';return {G6,u1,folk186,sample186}')()
const pool=G6(),k=.08312
const people=['母亲','客商','村民','菜农','脚夫','守城兵','书院学子','街坊长者','牧童','渡工','肉贩','强盗']
let locks=0,worst=0,err=0,probes=0,low=1
function run(i,hz,grade,lod){
 const job=people[i],actor=pool.person({i,job}),root=actor.root
 root.scale.setScalar(i===8?.019:i<5?.03:.027)
 const ground={floor:(x,z)=>{probes++;return z*k*grade}}
 const dt=1/hz,prev={},sidept=(skin,leg,z)=>skin.bones['Foot'+leg.side].localToWorld(new u1(0,-.105,z)).divideScalar(root.scale.x)
 let z=0,x=0,skin,checks=0
 for(let j=0;j<hz*3;j++){
   const v=j<hz?1.05:j<2*hz?1.9:.8
   const yaw=grade===0?Math.sin(j*dt*2)*.52:0
   z+=v*dt*Math.cos(yaw);x+=v*dt*Math.sin(yaw)
   root.position.set(.08182*x,z*k*grade,z*k);root.rotation.y=yaw
   skin=folk186(actor,lod,j*dt,true,'赶路',dt,ground,[x,z])
   root.updateMatrixWorld(true)
   for(const leg of actor.motion186.stride.legs){
     const side=leg.side,old=prev[side],toe=sidept(skin,leg,.194),heel=sidept(skin,leg,-.078)
     if(!leg.goal)continue
     const actual=skin.mesh.worldToLocal(skin.bones['Foot'+side].localToWorld(new u1()))
     err=Math.max(err,actual.distanceTo(leg.goal))
     low=Math.min(low,skin.bones.Hip.position.y)
     if(leg.lock&&old?.lock===leg.lock){
       const d=leg.last.roll>0?old.toe.distanceTo(toe):old.heel.distanceTo(heel)
       worst=Math.max(worst,d);checks++;locks++
     }
     prev[side]={lock:leg.lock,toe,heel}
   }
 }
 assert(checks>0)
 const cycle=actor.motion186.stride.cycle
 folk186(actor,lod,3,true,'赶路',0,ground,[x,z])
 assert.equal(actor.motion186.stride.cycle,cycle)
 for(let t=0;t<hz/2;t++)folk186(actor,lod,3+t*dt,false,'',dt,ground,[x,z])
 assert(!actor.motion186)
 const now=probes
 for(let t=0;t<16;t++){
  root.position.z+=.001
  folk186(actor,2,4+t*dt,true,'赶路',dt,ground,[x,z])
 }
 assert(probes===now&&actor.motion186.cycle>0)
 for(const l of [1,0,1,2,0]){root.position.z+=.001;folk186(actor,l,5,true,'赶路',dt,ground,[x,z])}
 root.position.z+=1
 folk186(actor,0,6,true,'赶路',dt,ground,[x,z])
 assert.equal(actor.motion186.stride.cycle,0)
 const cook=folk186(actor,0,6,false,'烹饪',dt,ground,[x,z])
 assert(!actor.motion186&&cook.bones.Hip.rotation.z===0)
 const boat=folk186(actor,0,7,true,'撑篙',dt,ground,[x,z],true)
 assert(!actor.motion186&&boat.bones.Calf1.rotation.x===0)
}
for(const hz of [30,60,120])for(let i=0;i<people.length;i++)for(const grade of [-.16,0,.16])run(i,hz,grade,i%2)
console.log({people:people.length,locks,worst,err,low,probes})
assert(worst<.001&&err<.001&&low>.53)
const npc={home:[0,0],events:[{begin:601,end:608,activity:'上工',at:t=>({p:[0,t-601],walk:true})},{begin:608,end:650,activity:'采摘',at:t=>({p:[0,7]})}]}
for(let j=0;j<60;j++)assert(Math.abs(sample186(npc,601,{sub186:j/60}).p[1]-j/60)<1e-7)
assert.equal(sample186(npc,608,{sub186:.51}).activity,'采摘')
assert.equal(sample186(npc,600,{sub186:.99}).inside,true)
npc.events[0].at=t=>({p:[0,t-601],walk:true,boat:0})
assert.equal(sample186(npc,601,{sub186:.5}).p[1],0)
assert(code.includes('z.sim.update(false,clock)')&&code.includes('sample186(c,l,u)'))
console.log('PASS resident gait, LOD, slopes, stop, boat, work, warp and route samples')
