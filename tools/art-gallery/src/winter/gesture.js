// V1.59.3  Apply additive poses after the locomotion rig has been sampled.
export function gesture(T,z,W,env){
 const root=z.hero, bone=k=>root.getObjectByName(k),{batch,grid,poly,round,lay,flush}=env
 const chips=batch(poly,28,false),smoke=batch(round,18,false,.16),gear={}
 function piece(parent,g,x,y,d,w,h,l,color){
  if(!parent)return
  let m=new T.Mesh(g,new T.mat({color}));m.position.set(x,y,d);m.scale.set(w,h,l);parent.add(m);return m
 }
 for(let id of ['wood','rock','fish','log','clear','eat']){
  let g=gear[id]=new T.Group();bone('Palm1')?.add(g);g.visible=false
  if(id==='eat'){piece(g,round,0,0,.085,.19,.10,.19,0xe6d5af);continue}
  piece(g,env.box,0,0,.25,.037,.04,id==='fish'?2.25:.78,0x975a2c)
  if(id==='fish')piece(g,env.box,0,-.4,1.37,.004,.8,.004,0xe2d3ad)
  else piece(g,env.box,0,-.045,.57,.061,id==='rock'?.36:.245,id==='log'?.48:.135,0x7d8788)
 }
 const load=new T.Group();bone('Pack')?.add(load)
 for(let i=0;i<5;i++)piece(load,new T.cylinder(.051,.057,.85,7),0,-.31+i*.104,-.24,.94,1,.94,i%2?0x905632:0x704527).rotation.z=1.52+i*.03
 let time=0,active
 function pose(s,dt,ani){
  time+=dt
  let id=ani?.id,u=ani?Math.min(1,(performance.now()-ani.t)/ani.len):0,w=Math.sin(Math.PI*u),swing=Math.sin(u*6.28*2-.9)
  if(active!==id){for(let k in gear)gear[k].visible=k===id;active=id}
  load.children.forEach((o,i)=>o.visible=i<W.count(s.bag,'wood')+W.count(s.bag,'log'))
  load.visible=!id&&s.pos[0]>0
  const bend=(key,x,y=0,r=0)=>{let a=bone(key);if(a)a.rotation.set(x*w,y*w,r*w)}
  if(id){
   let sit=id==='eat',dig=['wood','rock','clear','wild','log'].includes(id)
   bend('Chest',dig?.52-swing*.24:sit?.22:id==='sleep'?.94:-.11,.18*swing)
   bend('Head',sit?.22+.13*swing:dig?.04:-.29)
   for(let side of [1,-1]){
    bend('Arm'+side,sit?-1.03-.23*swing:dig?-1.41-swing*.9:id==='fruit'?-2.45+.32*swing:id==='fish'?-1.05-.51*swing:-.53,.1*side,.22*side)
    bend('Forearm'+side,sit?-1.36-.31*swing:dig?-.53:-.41,side*.22)
    if(sit||dig){bend('Thigh'+side,sit?-1.15:-.49);bend('Calf'+side,sit?1.2:.98)}
   }
  }
  const p=s.pos,inside=Math.abs(p[0]-923)<2.04&&Math.abs(p[1]-584.95)<.94
  if(z.feast||inside){
   const target=z.feast?grid(922.24,586.55,.39):grid(...p,.24)
   z.camera.position.copy(z.feast?grid(922.67,588.29,1.25):grid(p[0],p[1]+.68,2.56))
   z.camera.lookAt(target);root.visible=true
   if(z.feast){root.position.copy(grid(921.79,586.72,-.12));root.rotation.y=1.86}
  }
  smoke.count=chips.count=0
  if(W.dist(s.pos,[923,587])<18&&(s.ready>s.t||s.t>1010||z.feast)){
   for(let i=0;i<15;i++){let a=(i/15+time*.41)%1
    lay(smoke,grid(924.62+.43*a+.12*Math.sin(a*6+time),584.62,1.63+a*1.7),.16+a*.4,.21+a*.41,.18+a*.26,0xe3e0d6)
   }
  }
  if(id&&id!=='sleep'&&id!=='eat'&&u>.26){
   let angle=z.sim.s.yaw
   for(let i=0;i<24;i++){
    let r=(i/24+u*2)%1,c=({wood:0xd49f63,log:0xd49f63,rock:0xb6b6ac,fruit:0xe89d47,fish:0xa0dfed})[id]||0x9baf62
    lay(chips,grid(p[0]+.32*Math.sin(angle)+Math.sin(i*7)*r*.44,p[1]+.32*Math.cos(angle)+Math.cos(i*7)*r*.44,.07+Math.sin(r*3.14)*.5),.042,.027,.05,c,r*8,i)
   }
  }
  flush(smoke);flush(chips)
 }
 return pose
}
