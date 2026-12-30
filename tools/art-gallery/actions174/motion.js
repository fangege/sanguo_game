 const drops=batch(round,42,false,.83),frame=new T.obj
 const tips={axe:[0,-.266,.72],knife:[0,-.04,.63],pick:[0,-.297,.629],hoe:[0,-.34,.99]}
 const {ease}=W
 // A short weight shift, a single contact, then a distinct follow through.
 function labour(s,ani,u,held){
  const a=ani.a,k=a.id,tree=k==='wood',mine=k==='rock',dig=k==='field',cut=k==='brush'
  const pour=k==='water',pick=!(tree||mine||dig||cut||pour)
  const inStep=ease(u,0,.32),outStep=ease(u,.72,1),weight=inStep-outStep
  const strike=ease(u,.285,.48),wind=inStep*(1-strike),follow=strike-outStep
  const pull=ease(u,.53,.79)*(1-outStep),scoop=ease(u,.15,.49)-ease(u,.57,.95)
  const crouch=pick?1.91*scoop:pour?.59*weight:.42*wind+(dig?1.04:mine?.73:.66)*follow
  const bow=pick?1.16*scoop:pour?.48*weight:(dig?.76:cut?.87:mine?.46:.34)*follow-.15*wind
  const turn=pick?-.28*scoop:pour?-.34*weight:(tree||cut?1:.36)*(.91*wind-.63*follow-.33*pull)
  const stride=Math.min(1,Math.max(0,W.dist(s.pos,a.p)-.38)*1.5)
  const gait=Math.sin(Math.PI*(inStep-outStep)*2)*stride
  const set=(name,x,y=0,r=0)=>bone(name)?.rotation.set(x,y,r)
  set('Spine',bow*.49,turn*.42)
  set('Chest',bow*.51,turn*.58,(pick?.14*scoop:-.09*wind))
  set('Neck',-.25*bow,-turn*.28)
  set('Head',.18*weight-.19*bow,-turn*.47)
  const flex=crouch*.5
  bone('Hip').position.y=.846-.74*(1-Math.cos(flex))-.046*Math.sin(flex)
  for(const side of [-1,1]){
   const split=side*(.16*weight+.46*gait)
   const step=.58*Math.max(0,gait*side)
   set('Thigh'+side,-flex+split-step,.09*side,.106*weight*side)
   set('Hem'+side,-flex*.8+split,.07*side,.14*weight*side)
   set('Calf'+side,crouch+1.55*step)
   set('Foot'+side,-flex-split-.3*step,.055*side)
  }
  // Arm elevation is relative to the torso. Counterbalance with the free arm.
  const lift=pick?.32*scoop:pour?1.13*weight:
   (mine?2.72:dig?2.12:cut?1.24:1.83)*wind+
   (mine?1.37:dig?.89:cut?.51:1.15)*follow-(dig?.47:.15)*pull
  set('Arm1',-lift-bow,0,(tree||cut?.84:.28)*wind+.11*follow+.06)
  set('Forearm1',-.15-(pick?0:.61*wind)-(pour?.27*weight:.18*follow)-.65*pull*(pick?1:0))
  set('Arm-1',pick?.48*scoop:pour?-.59*weight:tree||cut?.49*follow-.68*wind:-.68*lift-bow,-.06,-.17-.47*weight)
  set('Forearm-1',-.25-.47*weight)
  root.updateMatrixWorld(true)
  const obj=gear[held],palm=bone('Palm1')
  const here=root.position.clone(),goal=grid(...a.p),unit=root.scale.y
  const aim=(pitch,yaw,roll)=>{
   frame.rotation.set(pitch,yaw,roll,'YXZ')
   const q=palm.getWorldQuaternion(root.quaternion.clone()).invert().multiply(root.quaternion).multiply(frame.quaternion)
   obj.quaternion.slerp(q,weight)
  }
  const forward=here.clone().set(0,0,1).applyQuaternion(root.quaternion)
  const stand=pour?.91:pick?.236:dig?.6:mine?.64:.5
  const planted=goal.clone().addScaledVector(forward,-stand*.082)
  planted.y=here.y
  root.position.lerp(planted,weight)
  root.updateMatrixWorld(true)
  if(pour){
   const tilt=ease(u,.13,.36)-ease(u,.72,.95)
   aim(1.84*tilt,-.21*weight+.35*Math.sin((u-.55)*5),.09*tilt)
   return
  }
  // Solve the head angle from the palm height at contact. Anchor in XZ only.
  const tip=tips[held],height=tree?.32:mine?.409:dig?.102:cut?.167:.12
  goal.y+=height*.082
  if(tip){
   const y=obj.getWorldPosition(here.clone()).y
   const pitch=Math.asin(Math.max(-.96,Math.min(.96,(y-goal.y)/(Math.hypot(tip[1],tip[2])*unit))))+Math.atan2(tip[1],tip[2])
   aim((mine?-1.29:dig?-1.12:-.48)*wind+pitch*follow+.28*pull,
     (tree||cut?1.43:.24)*wind-.11*follow-(tree||cut?.95:.14)*pull,tree||cut?-.7*wind:0)
  }
  const touch=tip?obj.localToWorld(here.clone().set(...tip)):palm.getWorldPosition(here.clone())
  const lock=ease(u,.32,.48)-ease(u,.54,.8)
  const shift=goal.sub(touch);shift.y=0
  root.position.addScaledVector(shift,lock)
  root.updateMatrixWorld(true)
 }
