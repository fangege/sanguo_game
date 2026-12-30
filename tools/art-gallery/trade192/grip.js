 const steel192=new T.mat({vertexColors:true,side:2})
 let held192=''
 function grip192(s){
  const code=JSON.stringify(s.using192)+!!seed189[s.palm]
  if(held192===code)return
  held192=code
  for(const slot of [...s.belt,'seedbag']){
   const key=slot==='seedbag'&&!seed189[s.palm]?'':W.chosen(s,slot),group=gear[slot==='seedbag'?'pouch189':slot]
   for(const child of [...group.children]){
    if(child.userData.fitted192)group.remove(child)
    else child.visible=!key
   }
   if(!key)continue
   const mesh=goodsMesh192(T,key,steel192)
   if(slot!=='pail'&&slot!=='seedbag')mesh.rotation.set(Math.PI/2,0,-Math.PI/2,'ZXY')
   mesh.userData.fitted192=true;group.add(mesh)
  }
 }
