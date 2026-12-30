 // Keep the same seed, sample order and 24-unit visibility. Warm the
 // next 7 units without adding the mesh to the visible set early.
 const riceCache176=new Map()
 let riceQueue176=[],riceLive176=new Set(),riceCold176=true
 function* rows176(key,j,k){
  const data=batch(),random=T3(417+key)
  let n=0
  for(const [kind,p,x0,x1,z0,z1] of seedTiles.get(key)){
   for(let Z=Math.max(z0,k*14);Z<Math.min(z1,14*k+14);Z+=.336){
    for(let X=Math.max(j*14+.034,x0+.093);X<Math.min(14*j+13.94,x1);X+=.367){
     const b=Z-((X-x0)*.14%.336),a=X+random()*.045
     if(inside166(a,b,p)&&random()>=.045)tuft(a,b,at(a,b)+.038,kind===2?.151:.217,kind,key,data,random)
     if(++n%32===0)yield
    }
   }
  }
  if(!data.p.length)return null
  yield
  const m=mesh(data,'稻行',grainMat)
  m.geometry.boundingSphere.radius+=.043
  m.visible=riceLive176.has(key)
  return m
 }
 function riceWork176(sync=false){
  if(!riceQueue176.length)return
  const until=performance.now()+1.1
  for(let slices=0;riceQueue176.length;slices++){
   const task=riceQueue176[0]
   if(sync&&!riceLive176.has(task.key))return
   const step=task.run.next()
   if(step.done){
    riceQueue176.shift()
    riceCache176.set(task.key,step.value)
    // Retain a short return path. Never evict a visible patch.
    while(riceCache176.size>30){
     let evicted=false
     for(const [id,obj] of riceCache176)if(!riceLive176.has(id)&&id!==task.key){
      if(obj){fill.remove(obj);obj.geometry.dispose()}
      riceCache176.delete(id);evicted=true;break
     }
     if(!evicted)break
    }
   }
   if(!sync&&(step.done||slices>=7||performance.now()>=until))return
  }
 }
 function ricePlan176(x,z){
  const active=new Set(),todo=[],prior=new Map(riceQueue176.map(t=>[t.key,t]))
  for(let j=Math.floor((x-32)/14);j<=Math.floor((x+32)/14);j++)for(let k=Math.floor((z-32)/14);k<=Math.floor((z+32)/14);k++){
   const key=j*1024+k,d=Math.hypot(x-j*14-7,z-k*14-7)
   if(!seedTiles.has(key)||d>31)continue
   if(d<=24)active.add(key)
   if(riceCache176.has(key)){
    const obj=riceCache176.get(key)
    riceCache176.delete(key);riceCache176.set(key,obj)
   }else todo.push({key,d,run:prior.get(key)?.run||rows176(key,j,k)})
  }
  riceLive176=active
  riceQueue176=todo.sort((a,b)=>a.d-b.d)
  for(const [id,obj] of riceCache176)if(obj)obj.visible=active.has(id)
  if(riceCold176||Math.hypot(x-px,z-pz)>14)riceWork176(true)
  riceCold176=false
 }
