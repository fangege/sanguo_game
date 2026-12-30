 // Shared geometry per variety and phase. Only upload changes to nearby beds.
 const fieldPool=new Map(),fieldItem=new T.obj(),fieldMat=new T.mat({vertexColors:true,side:2})
 const frame189=new T.Group()
 group.add(frame189)
 function plotMesh(k){
  let m=fieldPool.get(k)
  if(m)return m
  const pos=[],colors=[],shape=new l5()
  let low=Infinity
  for(const [a,b,c,col] of goods184.model(k)){
   const color=new F1(col)
   for(const p of [a,b,c]){low=Math.min(low,p[1]);pos.push(...p);colors.push(color.r,color.g,color.b)}
  }
  shape.setAttribute('position',new W1(pos,3));shape.setAttribute('color',new W1(colors,3))
  shape.computeVertexNormals();shape.translate(0,-low,0)
  m=new T.inst(shape,fieldMat,36);m.frustumCulled=false;m.userData.noDye=true;m.count=0
  m.name='田作 · '+k;frame189.add(m);fieldPool.set(k,m)
  return m
 }
 const beds189=new T.inst(geo[0],mat,36*6)
 beds189.frustumCulled=false;beds189.count=0;beds189.userData.noDye=true;frame189.add(beds189)
 function box189(x,d,h,w,t,l,col,turn=0){
  fieldItem.position.copy(v(x,d,h));fieldItem.rotation.set(0,turn,0);fieldItem.scale.set(T.scaleX*w,.082*t,T.scaleZ*l)
  fieldItem.updateMatrix();beds189.setColorAt(beds189.count,new T.color(col));beds189.setMatrixAt(beds189.count++,fieldItem.matrix)
 }
 const marker189=batch(928,590,(box)=>{
  for(let side of [-1,1])for(let dir of [-1,1]){
   box(.182*side,0,.25*dir,.103,.017,.022,0xffe28d)
   box(.222*side,0,.202*dir,.021,.017,.11,0xffe28d)
  }
 },true)
 let plotSignature=''
 function showFarm189(s,a,u){
  marker189.visible=!!(a?.farm&&a.id!=='fill189')
  if(marker189.visible)marker189.position.copy(v(...a.p,.16))
  frame189.visible=W.dist(s.pos,[930.7,590.56])<76
  if(!frame189.visible)return
  const sig=s.day+'|'+s.farm.map(b=>b.wild+(b.soil?'s':'')+(b.fert||'')+(b.crop||'')+(b.crop?W.stage189(b):'')+(W.wet189(s,b)?'w':'')).join('/')
  if(sig===plotSignature)return
  plotSignature=sig
  beds189.count=0
  for(const m of fieldPool.values())m.count=0
  s.farm.forEach((b,j)=>{
   const [x,d]=place189(j),wet=W.wet189(s,b),c=crops189[b.crop]
   const earth=!b.soil?0x99834a:wet?0x4d2f24:0x956036
   box189(x,d,.067,.432,.067,.572,earth)
   for(let a=-1;a<=1;a++){
    if(!b.soil)break
    box189(x,d+a*.184,.101,.428,.051+(.5+.5*S189(j+a))*.019,.159,wet?0x553526:0xaa7042,S189(j+a)*.038)
   }
   if(wet&&b.soil)box189(x,d,.118,.41,.007,.026,0x829a8c,.023)
   if(b.fert)box189(x+.142,d+.17,.143,.046,.042,.048,0xe3c383)
   const key=c?'plot_'+c.k+'_'+W.stage189(b):({tree:'sapling189',weed:'weeds189',stone:'rock'})[b.wild]
   if(!key)return
   const m=plotMesh(key),size=c?.form==='vine'?.46:b.wild==='tree'?.78:.422
   fieldItem.position.copy(v(x,d,b.soil?.127:.093));fieldItem.scale.setScalar(.082*size)
   fieldItem.rotation.set(0,S189(j)*.54,0);fieldItem.updateMatrix();m.setMatrixAt(m.count++,fieldItem.matrix)
  })
  beds189.instanceMatrix.needsUpdate=beds189.instanceColor.needsUpdate=true
  for(const m of fieldPool.values()){
   m.visible=!!m.count
   if(m.count)m.instanceMatrix.needsUpdate=true
  }
 }
 function S189(j){return Math.sin(j*57.319)}
 // Follow the in-game clock. Passing time via travel advances the same chores.
 function round189(s){
  if(!s.met||s.t<365||s.t>=407||W.skyDay(s.day)===2)return
  const plan=s.help189.concat(s.route189||[]).slice(0,3)
  if(!plan.length)return
  const t=s.t+Math.min(.99,fieldClock189())
  const stops=[[365,923.7,586.86],[368,921.65,587.65],[370,921.65,587.65],[373,923,589.59]]
  for(const [i,j] of plan.entries()){
   const [x,d]=place189(j)
   stops.push([379+i*5,x,d+.36],[381.4+i*5,x,d+.36])
  }
  const end=381+5*(plan.length-1)
  stops.push([end+9,923,589.59],[end+12,923.7,586.86])
  if(t>=end+12)return
  for(let i=1;i<stops.length;i++){
   const [b,x,d]=stops[i],[a,X,D]=stops[i-1]
   if(t>b)continue
   const y=(t-a)/(b-a)
   return {p:[X+(x-X)*y,D+(d-D)*y],pour:b>377&&x===X&&d===D,tilt:Math.sin(y*Math.PI),fetch:t<370}
  }
 }
 let bucket189,spray189
 function carry189(person,duty,clock){
  if(!bucket189){
   bucket189=new T.Group()
   const bones=person.pose(0,0,0,false).bones
   bones.Palm1.add(bucket189)
   function piece(index,x,y,d,w,h,l,color){
    const m=new T.Mesh(geo[index],new T.mat({color}))
    m.position.set(x,y,d);m.scale.set(w,h,l);bucket189.add(m)
   }
   piece(1,0,-.28,0,.382,.336,.382,0x8c5127)
   piece(1,0,-.106,0,.346,.02,.346,0x51c2cb)
   for(const dir of [-1,1]){
    piece(0,.163*dir,-.073,0,.023,.18,.022,0x443829)
    piece(1,0,-.28+.121*dir,0,.39,.033,.39,0x47382b)
   }
   piece(0,0,.01,0,.35,.033,.034,0xd49f5c)
   spray189=new T.inst(geo[2],new T.basic({color:0x88daf8}),12)
   spray189.frustumCulled=false;group.add(spray189)
  }
  bucket189.visible=!!duty;spray189.visible=!!duty?.pour
  if(!duty)return
  bucket189.rotation.x=duty.pour?duty.tilt*1.52:.08
  if(duty.pour){
   person.root.rotation.y=Math.PI
   bucket189.updateWorldMatrix(true,false)
   const start=bucket189.localToWorld(fieldItem.position.clone().set(0,-.121,.19))
   const end=v(duty.p[0],duty.p[1]-.36,.139)
   for(let n=0;n<12;n++){
    const q=(clock*2.2+n/12)%1
    fieldItem.position.copy(start).lerp(end,q)
    fieldItem.position.y+=.028*q*(1-q);fieldItem.position.x+=.004*Math.sin(n)*q
    fieldItem.scale.setScalar(.0026);fieldItem.updateMatrix();spray189.setMatrixAt(n,fieldItem.matrix)
   }
   spray189.instanceMatrix.needsUpdate=true
  }
 }
