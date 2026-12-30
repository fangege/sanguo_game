 // Reuse the local NPC rig. Only the mask and the sabre are new geometry.
 let robber,fill,sceneKey,spot
 function createRobber(){
  robber=folk.person({i:21,job:'强盗',id:'拦路强盗'})
  const {bones}=robber.pose(0,0,0,false)
  robber.root.scale.setScalar(.037)
  group.add(robber.root)
  function add(parent,shape,x,y,d,w,h,l,color){
   let m=new T.Mesh(shape,new T.mat({color}))
   parent.add(m);m.position.set(x,y,d);m.scale.set(w,h,l)
   return m
  }
  const mask=0x47201e
  add(bones.Head,geo[2],0,.111,.053,.333,.133,.264,mask)
  add(bones.Chest,geo[2],0,.353,.022,.391,.116,.306,0x842d1b)
  const sword=new T.Group()
  bones.Palm1.add(sword)
  sword.rotation.set(-.52,.52,0)
  const blade=(x,y,d,w,h,l,color)=>add(sword,geo[0],x,y,d,w,h,l,color)
  blade(0,0,0,.052,.057,.34,0x533320)
  blade(0,0,.15,.13,.19,.03,0xd3a455)
  blade(0,.016,.46,.028,.097,.62,0x7f979e)
  blade(0,-.035,.46,.03,.023,.62,0xece5c9)
  blade(0,.025,.81,.028,.086,.11,0xd5dccc).rotation.x=-.28
  fill=new z.three.point(0xffb565,.008,.36,2)
  group.add(fill)
 }
 function stage(s,kind){
  if(robber){robber.root.visible=kind==='bandit';fill.visible=!!kind}
  if(!kind){sceneKey=null;return}
  if(!robber)createRobber()
  const hostile=kind==='bandit',a=s.pos,tag=kind+a
  if(tag!==sceneKey){
   sceneKey=tag
   spot=[923.7,586.86]
   if(hostile){
    const h=v(...a).y
    let best=Infinity
    for(let i=0;i<12;i++){
     const t=z.sim.s.bearing+i*Math.PI/6,x=a[0]-.96*Math.sin(t),d=a[1]-.96*Math.cos(t)
     const y=f.floor(x,d)
     if(y==null||f.afloat(x,d))continue
     const cost=Math.abs(y-h)+.00045*Math.min(i,12-i)
     if(cost<best){spot=[x,d];best=cost}
    }
    if(best===Infinity)spot=[a[0],a[1]-.65]
   }
  }
  const other=hostile?robber:mom
  other.root.visible=true
  other.root.position.copy(v(...spot))
  other.root.rotation.y=Math.atan2(a[0]-spot[0],a[1]-spot[1])
  if(hostile){
   const bones=robber.pose(0,clock,clock,false).bones
   bones.Arm1.rotation.set(-.38,0,.38)
   bones.Forearm1.rotation.x=-.55
   bones['Arm-1'].rotation.set(-.83,0,-.29)
   bones['Forearm-1'].rotation.x=-.47
   const h=z.clash?Math.min(1,(performance.now()-z.clash)/860):0
   if(h){
    bones.Arm1.rotation.x-=1.85*Math.sin(Math.PI*Math.min(1,h*1.52))
    bones.Chest.rotation.y=.61*Math.sin(6*h)
    bones.Chest.rotation.x=.41*Math.sin(h*3.14)
   }
  }else mom.pose(0,clock,clock,false)
  const face=other.root.position.clone()
  face.y+=hostile?.052:.042
  const toward=other.root.rotation.y+.66
  fill.position.copy(face)
  fill.position.x+=.075*Math.sin(toward);fill.position.z+=.075*Math.cos(toward)
  fill.position.y+=.025
  fill.intensity=hostile?.009:.003
  const target=face.clone()
  target.y-=z.camera.aspect<1?.036:.03
  z.portrait=()=>{
   z.hero.rotation.y=other.root.rotation.y+Math.PI
   const cam=z.camera,r=(cam.aspect<1?.124:.147)
   cam.position.copy(face)
   cam.position.x+=r*Math.sin(toward);cam.position.z+=r*Math.cos(toward);cam.position.y+=.017
   cam.lookAt(target);z.hero.visible=true
  }
 }
 z.stageNight=(state,kind)=>{if(!kind)z.portrait=null;stage(state,kind)}
