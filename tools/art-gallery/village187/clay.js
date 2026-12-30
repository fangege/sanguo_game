// Shared, static house meshes. The game keeps its own lots, residents and doors.
let clayAsset187,clayPending187
async function loadClay187(){
 if(clayAsset187)return
 if(!clayPending187)clayPending187=(async()=>{
  const inline=document.getElementById('clay187')
  let bytes
  if(inline){
   const raw=atob(inline.textContent),buf=new Uint8Array(raw.length)
   for(let i=0;i<raw.length;i++)buf[i]=raw.charCodeAt(i)
   bytes=buf.buffer
  }else{
   const ac=new AbortController(),timer=setTimeout(()=>ac.abort(),15000)
   try{
    const res=await fetch('/models/CS-VIL-07-v187.glb',{signal:ac.signal})
    if(!res.ok)throw Error('CS-VIL-07 '+res.status)
    bytes=await res.arrayBuffer()
   }finally{clearTimeout(timer)}
  }
  const scene=(await new b3().parseAsync(bytes,'')).scene
  const parts=['Near187','Middle187','Clay187'].map(name=>scene.getObjectByName(name))
  if(!parts.every(m=>m?.isMesh&&m.geometry.index&&m.material.map))throw Error('incomplete CS-VIL-07')
  for(const m of parts){
   m.material.map.anisotropy=4
   if(m.material.normalMap)m.material.normalMap.anisotropy=4
  }
  clayAsset187=parts
 })().catch(e=>{console.warn('竹篱土屋载入失败，使用原村舍',e);clayPending187=null})
 return clayPending187
}
function selectClay187(houses){
 const areas=new Map,chosen=new Set
 for(const row of houses){
  const [id,,,,,,,area]=row
  if(id<302||id>305)continue
  if(!areas.has(area))areas.set(area,[])
  areas.get(area).push(row)
 }
 for(const rows of areas.values()){
  // Preserve fishing houses. Replace all former earthen tile houses first.
  const ranked=rows.filter(([id])=>id!==305).sort((a,b)=>{
   const rank=([id,x,z])=>id===303?-1:Math.abs(Math.sin(x*17+z*7))+(id===304?.23:0)
   return rank(a)-rank(b)
  })
  const quota=Math.max(Math.round(rows.length*.75),ranked.filter(([id])=>id===303).length)
  for(const r of ranked.slice(0,quota))chosen.add(r)
 }
 return chosen
}
function farClay187(){
 const p=[],c=[],ix=[]
 function face(a,b,d,e,hex){
  const n=p.length/3,q=new F1(hex)
  for(const v of [a,b,d,e]){p.push(...v);c.push(q.r,q.g,q.b)}
  ix.push(n,n+1,n+2,n,n+2,n+3)
 }
 function box(x,X,y,Y,z,Z,col){
  face([x,y,Z],[X,y,Z],[X,Y,Z],[x,Y,Z],col)
  face([X,y,z],[x,y,z],[x,Y,z],[X,Y,z],col)
  face([X,y,Z],[X,y,z],[X,Y,z],[X,Y,Z],col)
  face([x,y,z],[x,y,Z],[x,Y,Z],[x,Y,z],col)
 }
 box(-4,4,0,2.96,-2,2,0xa57b49)
 box(-.85,.85,0,2.39,2,2.08,0x513625)
 for(let x of [-2.25,2.34])box(x-.54,x+.54,.92,2.15,2,2.04,0x38291e)
 for(let f of [-1,1]){
  face([-4.52,4.19,0],[4.52,4.19,0],[4.52,2.85,f*2.72],[-4.52,2.85,f*2.72],0x504945)
  face([4*f,2.93,-2],[4*f,2.93,2],[4*f,4.15,0],[4*f,4.15,0],0x997045)
 }
 box(-5.9,-4,.03,1.88,1.1,3.45,0x61452c)
 face([-6.17,2.77,1],[-3.23,2.77,1],[-3.23,1.93,3.73],[-6.17,1.93,3.73],0x866338)
 const g=new l5()
 g.setAttribute('position',new W1(p,3));g.setAttribute('color',new W1(c,3));g.setIndex(ix);g.computeVertexNormals()
 return new e5(g,new S5({vertexColors:true,side:g5}))
}
function clayLots187(group){
 const lots=[],root=new a5
 root.name='CS-VIL-07 · 竹篱土屋'
 function add(matrix,source){
  if(!clayAsset187)return false
  const x=matrix.elements[12]/k2+576,z=matrix.elements[14]/L2+540
  const m=matrix.clone().multiply(new t5().makeTranslation(0,.012,.032)).scale(new u1(.088,.236,.148))
  lots.push({x,z,m,source,level:-1})
  return true
 }
 function finish(){
  if(!lots.length)return
  const bins=[...clayAsset187,farClay187()].map((part,i)=>{
   const inst=new i2(part.geometry,part.material,lots.length)
   inst.name='CS-VIL-07-'+['近','中','墙','远'][i];inst.castShadow=i!==3;inst.receiveShadow=true
   inst.count=0;root.add(inst);return inst
  })
  let last
  function update(pos){
   if(pos&&last&&Math.hypot(pos[0]-last[0],pos[1]-last[1])<.65)return
   last=pos?pos.slice():null
   const close=[]
   for(const p of lots){
    p.dist=pos?Math.hypot(pos[0]-p.x,pos[1]-p.z):90
    p.next=p.dist<(p.level===1||p.level===2?24:21)?1:p.dist<171?3:0
    if(p.dist<(p.level===2?7.4:6.6))close.push(p)
   }
   close.sort((a,b)=>a.dist-b.dist).slice(0,4).forEach(p=>p.next=2)
   if(!lots.some(p=>p.next!==p.level))return
   bins.forEach(b=>b.count=0)
   function set(k,m){const b=bins[k];b.setMatrixAt(b.count++,m)}
   for(const p of lots){
    p.level=p.next
    if(p.level===3)set(3,p.m)
    else if(p.level){set(p.level===2?0:1,p.m);set(2,p.m)}
   }
   for(const b of bins){b.visible=b.count>0;b.instanceMatrix.needsUpdate=true;b.boundingSphere=null;b.boundingBox=null}
  }
  update(null);group.add(root)
  return {update,lots,bins}
 }
 return {add,finish}
}
