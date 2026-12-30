  const h=z.stroke,a=h?.a,u=a?W.phase(h):0,hit=u>=.48
  shrubs.forEach((g,j)=>g.visible=!W.spent(s,'brush',j)&&!(a?.id==='brush'&&a.j===j&&hit))
  fields.forEach((row,j)=>row.forEach((g,i)=>{
   const dig=a?.id==='field'&&a.j===j&&i===s.plants[j]-1&&hit
   g.visible=i<s.plants[j]&&!dig
   const soil=furrows[j][i]
   soil.visible=!g.visible
   soil.scale.y=.082*(dig?W.ease(u,.48,.65):1)
   const wet=s.watered[j]===s.day
   const spread=wet?1:a?.id==='water'&&a.j===j?W.ease(u,.32+i*.085,.58+i*.085):0
   damp[j][i].visible=spread>0
   damp[j][i].scale.z=T.scaleZ*spread
  }))
  props.forEach(({g,id,j,branch,timber})=>{
   const doing=a?.id===id&&a.j===j,p=W.point(id,j,s)
   g.visible=!W.spent(s,id,j)
   if(W.forage(id)){
    g.visible=g.visible&&W.dist(s.pos,p)<25
    if(g.visible){
     const pull=doing?W.ease(u,.48,.76):0
     g.position.copy(v(...p,pull*.23))
     g.scale.set(T.scaleX,.082,T.scaleZ).multiplyScalar(.59*(1-pull))
     g.visible=pull<1
    }
   }
   if(id==='rock'){
    const crack=doing?W.ease(u,.48,.76):0
    g.rotation.z=.14*Math.sin(crack*12)
    g.scale.set(T.scaleX,.082,T.scaleZ).multiplyScalar(1-crack)
    g.visible=g.visible&&crack<1
   }
   if(id==='log'&&doing&&hit)g.visible=false
   if(!branch)return
   const fall=doing?Math.max(0,(u-.48)/.52):0
   const yaw=z.sim.s.yaw
   if(doing||g.quaternion.w!==1)g.quaternion.setFromAxisAngle(g.position.clone().set(Math.cos(yaw),0,-Math.sin(yaw)),1.47*fall*fall+.045*Math.sin(fall*14)*(1-fall))
   branch.visible=g.visible&&!W.spent(s,'twig',j)&&!fall
   timber.visible=W.spent(s,'trunk',j)&&!(a?.id==='trunk'&&a.j===j&&hit)
  })
