 for(let id of ['knife','axe','pick','saw','hoe','pail','rod','eat']){
  let g=gear[id]=new T.Group();bone('Palm1')?.add(g);g.visible=false
  const part=(x,y,d,w,h,l,color)=>piece(g,env.box,x,y,d,w,h,l,color)
  const steel=0x657277,edge=0xd5d9c2,brass=0xc39850
  if(id==='eat'){piece(g,round,0,0,.085,.19,.10,.19,0xe6d5af);continue}
  if(id==='pail'){
   piece(g,new T.cylinder(.17,.145,.29,10),0,-.31,0,1,1,1,0x96603b)
   for(let y of [-.22,-.4])piece(g,new T.cylinder(.174,.174,.033,10),0,y,0,1,1,1,steel)
   for(let d of [-.14,.14])part(0,-.095,d,.02,.21,.023,brass)
   part(0,0,0,.025,.028,.31,brass);continue
  }
  let len=id==='rod'?2.17:['knife','saw'].includes(id)?.29:id==='hoe'?1.24:.96
  part(0,0,len*.5-.16,.052,.054,len,0x9e6637)
  part(0,0,-.13,.061,.064,.045,brass)
  if(id==='rod')part(0,-.5,2,.006,1,.006,0xe9d9a8)
  if(id==='axe'){
   part(0,-.03,.72,.112,.28,.145,steel)
   part(0,-.19,.72,.077,.14,.233,steel)
   part(0,-.266,.72,.046,.048,.246,edge)
  }
  if(id==='pick')for(let sign of [-1,1])for(let n=0;n<4;n++)
   part(0,sign*(.045+n*.084),.71-.009*n*n,.093-.015*n,.11,.105-.021*n,n===3?edge:steel).rotation.x=-sign*n*.18
  if(id==='hoe'){part(0,-.16,.995,.195,.345,.051,steel);part(0,-.34,.99,.204,.047,.048,edge)}
  if(id==='knife'||id==='saw'){
   const saw=id==='saw'
   part(0,0,.136,.07,.155,.04,brass)
   part(0,0,saw?.48:.39,.036,.13,saw?.66:.48,steel)
   if(saw)for(let i=0;i<10;i++)part(0,-.07,.2+i*.064,.029,.047,.042,edge).rotation.x=.74
   else{part(0,-.067,.39,.027,.02,.49,edge);part(0,-.04,.63,.039,.18,.065,edge).rotation.x=.32}
  }
 }
